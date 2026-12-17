"""PreToolUse guard (project-kit).

Agents never read credentials or the project's private paths, browser and shell tools never open
the ports the project lists as never_open, and no agent changes the files that guard the project:
its hooks, its settings, .claude/project-kit.json, .agents/hooks.json or .git/hooks/. Works in
both Claude Code (.claude/settings.json: exit code 2 and the reason on stderr) and Antigravity
(.agents/hooks.json: a JSON decision on stdout). Only paths, commands and tool arguments are
inspected, never the content an agent writes, so docs may name these files freely.

It fails closed (2.0.0). A call it can't read, a manifest it can't read, or an error of its own
blocks the call and says why; nothing here lets a call through by accident. The project's own
lists live in .claude/project-kit.json ("private" and "never_open"); the defaults below always
apply. 2.1.0 reads Antigravity's run_workflow (its script, the script's path and its folder) the
way it reads a shell command, and lets its two progress notes (update_focus, update_steps) pass. This file is the same in every project: `kit.py check` compares it with the kit's copy and
`kit.py upgrade` renews it.
"""

import base64
import binascii
import json
import re
import sys
from pathlib import Path

KIT_HOOK = "guard_private 2.1.0"

SECRET = re.compile(
    r"client_secret[^/\\\s'\"]*\.json"
    r"|(?<![\w.-])credentials\.json"
    r"|(?<![\w.-])token\.json"
    r"|(?<![\w.-])oauth\.json"
    r"|(?<![\w.-])\.env(?!\.example)\b"
    r"|cookies?\.txt"
    r"|(?<![\w.-])id_(?:rsa|ed25519|ecdsa)\b"
    r"|\.(?:pem|p12|pfx)\b"
    r"|backup-passphrase",
    re.IGNORECASE,
)

# The owner's real archive (ExoCortex) is never opened from any project.
DEFAULT_NEVER_OPEN = (8765,)

# Which tool_input keys hold paths, per tool. Grep's `pattern` and grep_search's `Query` are search queries, not paths.
PATH_KEYS = {
    "Read": ("file_path",),
    "Edit": ("file_path",),
    "MultiEdit": ("file_path",),
    "Write": ("file_path",),
    "NotebookEdit": ("notebook_path",),
    "Glob": ("pattern", "path"),
    "Grep": ("path", "glob"),
}
WRITE_TOOLS = {"Edit", "MultiEdit", "Write", "NotebookEdit"}
SHELL_TOOLS = {"Bash", "PowerShell"}
# What is read from any other tool the settings' matcher sends here.
OTHER_KEYS = ("file_path", "notebook_path", "path", "url", "command", "cwd")

AGY_PATH_KEYS = {
    "read_file": ("Path", "AbsolutePath", "TargetFile", "file_path"),
    "view_file": ("Path", "AbsolutePath", "TargetFile", "file_path"),
    "view_file_outline": ("Path", "AbsolutePath", "TargetFile", "file_path"),
    "view_code_item": ("Path", "AbsolutePath", "File", "TargetFile", "file_path"),
    "edit_file": ("Path", "TargetFile", "file_path"),
    "replace_file_content": ("Path", "TargetFile", "file_path"),
    "multi_replace_file_content": ("Path", "TargetFile", "file_path"),
    "write_file": ("Path", "TargetFile", "file_path"),
    "write_to_file": ("Path", "TargetFile", "file_path"),
    "list_dir": ("DirectoryPath", "Path", "path"),
    "find_by_name": ("SearchDirectory", "Pattern", "DirectoryPath", "Path", "pattern", "path"),
    "grep_search": ("SearchPath", "DirectoryPath", "Path", "Includes", "path", "glob"),
}
AGY_WRITE_TOOLS = {"edit_file", "replace_file_content", "multi_replace_file_content", "write_file", "write_to_file"}
AGY_SHELL_TOOLS = {"run_command", "bash", "powershell"}
AGY_SHELL_KEYS = ("CommandLine", "Command", "command", "Cwd", "cwd")
# run_workflow (2.1.0) runs a script, given inline or by path, so it is read like a shell command:
# every string in its arguments (Script, ScriptPath, Cwd), whatever key holds it.
AGY_WORKFLOW_TOOLS = {"run_workflow"}
# Antigravity's own tools that reach no file, shell or port. Since 2.0.0 invoke_subagent and
# send_message are not among them: a delegated prompt is checked like any other call.
AGY_INTERNAL_TOOLS = {
    "ask_question",
    "manage_task",
    "schedule",
    "define_subagent",
    "manage_subagents",
    "list_plugin_accounts",
    "search_marketplace",
    # 2.1.0: the agent's own progress notes, which reach no file, shell or port.
    "update_focus",
    "update_steps",
}

# The files that guard a project. No tool call writes, moves or deletes them: the owner changes
# them by hand, or `kit.py upgrade` renews them.
PROTECTED = re.compile(
    r"(?<![\w.-])\.claude[\\/]+(?:hooks(?![\w.-])|settings(?:\.[\w-]+)?\.json|project-kit\.json)"
    r"|(?<![\w.-])\.agents[\\/]+hooks\.json"
    r"|(?<![\w.-])\.git[\\/]+hooks(?![\w.-])",
    re.IGNORECASE,
)
# A shell command may name them from inside their folder, so their own names count there too.
PROTECTED_NAMES = re.compile(r"(?<![\w.-])(?:guard_private\.py|state_sync\.py|project-kit\.json)(?![\w-])", re.IGNORECASE)
# Pointing git at other hooks is the same as changing them.
HOOKS_PATH = re.compile(r"core\.hookspath", re.IGNORECASE)
# Signs that a shell command writes, moves or deletes a file. A command that names a protected
# file and shows any of them is blocked; reading one stays allowed.
REDIRECT_BENIGN = re.compile(r"\d?>&\d|\d?>>?\s*(?:/dev/null|\$null|nul)(?![\w.:-])|[-=]>|>=", re.IGNORECASE)
WRITE_SIGNS = re.compile(
    r"(?<![\w.$-])(?:rm|rmdir|del|erase|rd|mv|move|cp|copy|xcopy|robocopy|ren|rename|tee|touch|truncate|dd|"
    r"install|ln|mklink|chmod|chown|attrib|icacls|takeown|unlink|shred|patch|"
    r"set-content|add-content|out-file|clear-content|remove-item|move-item|copy-item|new-item|rename-item|"
    r"set-item|tee-object|sc|ac|ni|ri|mi|cpi|rni|clc)(?![\w.-])"
    r"|\bsed\b[^|;&\n]*\s-(?:[a-z]*i|-in-place)\b"
    r"|\bperl\b[^|;&\n]*\s-[a-z]*i"
    r"|\bgit\s+(?:checkout|restore|rm|mv|reset|stash|apply|am|clean|update-index|switch)\b"
    r"|write_text|write_bytes|\.write\(|writelines|json\.dump\(|writealltext|writealllines|writeallbytes|"
    r"appendalltext|appendalllines|\]::(?:delete|move|copy|replace|create)|shutil\.|"
    r"os\.(?:remove|unlink|rename|replace|rmdir|removedirs|truncate)|\.unlink\(|\.rename\(|\.rmdir\(|rmtree|"
    r"writefile|appendfile|rmsync|renamesync|copyfilesync|unlinksync|"
    r"open\([^)]*['\"][rbt]*[wax+][rbt+]*['\"]|\.open\(\s*(?:mode\s*=\s*)?['\"][rbt]*[wax+]",
    re.IGNORECASE,
)
# Tools of other kinds whose names say they change files.
WRITE_NAME = re.compile(r"write|edit|replace|delete|remove|move|rename|create|patch|apply", re.IGNORECASE)
# powershell -EncodedCommand <base64 of UTF-16LE>, or any prefix PowerShell takes for it (-e, -ec,
# -enc ...; never -Encoding): read what it runs.
ENCODED_FLAGS = "|".join(sorted({"ec"} | {"encodedcommand"[:n] for n in range(1, 15)}, key=len, reverse=True))
ENCODED = re.compile(
    rf"\b(?:powershell|pwsh)(?:\.exe)?\b[^|;&\n]*?\s[-/](?:{ENCODED_FLAGS})\s+['\"]?([A-Za-z0-9+/=]+)", re.IGNORECASE
)
LOOPBACK = r"(?:localhost|127(?:\.\d{1,3}){3}|0\.0\.0\.0|\[(?:::1?|0:0:0:0:0:0:0:[01])\])"
TUPLE_HOST = r"(?:localhost|127(?:\.\d{1,3}){3}|0\.0\.0\.0|::1?)?"

TAMPER = (
    "That would change what guards this project (.claude/hooks/, .claude/settings*.json, "
    ".claude/project-kit.json, .agents/hooks.json, .git/hooks/ or git's hooksPath), which no agent "
    "does. The owner changes them by hand, or `kit.py upgrade` renews them."
)


class ManifestError(Exception):
    """.claude/project-kit.json exists but can't be used."""


def load_manifest() -> dict:
    """The project's manifest, {} when there is none. Raises ManifestError when it can't be read."""
    path = Path(__file__).resolve().parent.parent / "project-kit.json"
    if not path.exists():
        return {}
    try:
        data = json.loads(path.read_text(encoding="utf-8-sig"))
    except (OSError, ValueError) as exc:
        raise ManifestError(f"it isn't readable JSON ({exc})") from exc
    if not isinstance(data, dict):
        raise ManifestError("it isn't a JSON object")
    return data


def private_patterns(manifest: dict) -> list:
    """(compiled pattern, what it is) for each private entry. Raises ManifestError on a bad one."""
    entries = manifest.get("private") or []
    if not isinstance(entries, list):
        raise ManifestError("its private list isn't a list")
    out = []
    for entry in entries:
        pattern = entry.get("pattern") if isinstance(entry, dict) else entry
        what = (entry.get("what") if isinstance(entry, dict) else None) or "private material"
        if not isinstance(pattern, str) or not pattern:
            raise ManifestError(f"a private entry has no pattern: {entry!r}")
        try:
            out.append((re.compile(pattern, re.IGNORECASE), str(what)))
        except re.error as exc:
            raise ManifestError(f"the private pattern {pattern!r} isn't a regular expression ({exc})") from exc
    return out


def never_open_ports(manifest: dict) -> set:
    """The ports no tool opens: the defaults and the manifest's. Raises ManifestError on a bad entry."""
    entries = manifest.get("never_open") or []
    if not isinstance(entries, list):
        raise ManifestError("its never_open list isn't a list")
    ports = set(DEFAULT_NEVER_OPEN)
    for entry in entries:
        port = entry.get("port") if isinstance(entry, dict) else entry
        if isinstance(port, str) and port.strip().isdigit():
            port = int(port)
        if isinstance(port, bool) or not isinstance(port, int) or not 0 < port < 65536:
            raise ManifestError(f"a never_open entry isn't a port: {entry!r}")
        ports.add(port)
    return ports


def port_pattern(manifest: dict):
    """host:port on a loopback host, -Port/--port <port>, and ("127.0.0.1", <port>) tuples."""
    ports = "(?:" + "|".join(str(p) for p in sorted(never_open_ports(manifest))) + r")(?!\d)"
    return re.compile(
        LOOPBACK + r"(?::|%3a)" + ports
        + r"|(?<![\w-])--?port(?:\s+|\s*[=:]\s*)['\"]?" + ports
        + r"|\(\s*\\?['\"]" + TUPLE_HOST + r"\\?['\"]\s*,\s*" + ports,
        re.IGNORECASE,
    )


def strings(value) -> list:
    """Every string in a tool's arguments, keys and nested values included."""
    if isinstance(value, str):
        return [value]
    if isinstance(value, dict):
        return [s for k, v in value.items() for s in strings(k) + strings(v)]
    if isinstance(value, (list, tuple)):
        return [s for v in value for s in strings(v)]
    return [] if value is None else [str(value)]


def joined(args: dict, keys) -> str:
    return " ".join(s for k in keys for s in strings(args.get(k)))


def decoded(command: str) -> str:
    """The command with what any `powershell -EncodedCommand` in it runs. Raises ValueError if unreadable."""
    extra = []
    for match in ENCODED.finditer(command):
        try:
            extra.append(base64.b64decode(match.group(1), validate=True).decode("utf-16-le"))
        except (binascii.Error, UnicodeDecodeError, ValueError) as exc:
            raise ValueError("an encoded PowerShell command that can't be read") from exc
    return " ".join([command, *extra])


def writes(command: str) -> bool:
    return ">" in REDIRECT_BENIGN.sub(" ", command) or bool(WRITE_SIGNS.search(command))


def touches_guard(command: str) -> bool:
    if HOOKS_PATH.search(command):
        return True
    return bool(PROTECTED.search(command) or PROTECTED_NAMES.search(command)) and writes(command)


def deny(reason: str, is_agy: bool) -> int:
    if is_agy:
        print(json.dumps({"decision": "deny", "reason": reason}))
        return 0
    print(reason, file=sys.stderr)
    return 2


def deny_unread(reason: str) -> int:
    """Input in neither protocol: both protocols' deny, and exit 2."""
    print(json.dumps({"decision": "deny", "reason": reason}))
    print(reason, file=sys.stderr)
    return 2


def allow(is_agy: bool) -> int:
    if is_agy:
        print(json.dumps({"decision": "allow"}))
    return 0


def read_input() -> dict:
    data = json.loads(sys.stdin.buffer.read().decode("utf-8-sig"))
    if not isinstance(data, dict):
        raise ValueError("the hook's input isn't a JSON object")
    return data


def decide(data: dict, is_agy: bool) -> int:
    if is_agy:
        call = data["toolCall"]
        tool, args = call.get("name"), call.get("args")
    else:
        tool, args = data.get("tool_name"), data.get("tool_input")
    if not isinstance(tool, str) or not tool:
        return deny("The guard got a tool call with no tool name, so it blocks it.", is_agy)
    args = {} if args is None else args
    if not isinstance(args, dict):
        return deny(f"The guard can't read the arguments of {tool}, so it blocks it.", is_agy)

    if is_agy and tool in AGY_INTERNAL_TOOLS:
        return allow(is_agy)
    if (is_agy and tool in AGY_SHELL_TOOLS) or (not is_agy and tool in SHELL_TOOLS):
        kind = "shell"
        text = decoded(joined(args, AGY_SHELL_KEYS if is_agy else ("command",)))
    elif is_agy and tool in AGY_WORKFLOW_TOOLS:
        kind, text = "shell", decoded(" ".join(strings(args)))
    elif is_agy and tool in AGY_PATH_KEYS:
        kind = "write" if tool in AGY_WRITE_TOOLS else "path"
        text = joined(args, AGY_PATH_KEYS[tool])
    elif not is_agy and tool in PATH_KEYS:
        kind = "write" if tool in WRITE_TOOLS else "path"
        text = joined(args, PATH_KEYS[tool])
    elif is_agy or tool.startswith("mcp__"):
        kind, text = "other", " ".join(strings(args))
    else:
        kind, text = "other", joined(args, OTHER_KEYS)

    try:
        manifest = load_manifest()
        privates = private_patterns(manifest)
        ports = port_pattern(manifest)
    except ManifestError as exc:
        return deny(
            f"The guard can't use .claude/project-kit.json: {exc}. It blocks every tool call until the "
            "owner fixes that file by hand (no agent edits it).",
            is_agy,
        )

    if kind == "write" and PROTECTED.search(text):
        return deny(TAMPER, is_agy)
    if kind == "shell" and touches_guard(text):
        return deny(TAMPER, is_agy)
    if kind == "other" and WRITE_NAME.search(tool) and PROTECTED.search(text):
        return deny(TAMPER, is_agy)
    if SECRET.search(text):
        return deny("That path holds credentials. Agents never read secrets; ask the owner if a value is needed.", is_agy)
    for pattern, what in privates:
        if pattern.search(text):
            return deny(
                f"That is {what}, which agents never open (.claude/project-kit.json). "
                "Work against the fixtures instead, or ask the owner.",
                is_agy,
            )
    if kind in ("shell", "other") and ports.search(text):
        return deny(
            "That port serves real data and is never opened by agent tools (never_open in "
            ".claude/project-kit.json). Use the fixture or demo ports instead.",
            is_agy,
        )
    return allow(is_agy)


def main() -> int:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8", errors="replace")
    is_agy = None
    try:
        data = read_input()
        is_agy = isinstance(data.get("toolCall"), dict)
        return decide(data, is_agy)
    except Exception as exc:  # fail closed: whatever went wrong, the call is blocked
        reason = f"The guard couldn't check this call ({type(exc).__name__}: {exc}), so it blocks it."
        return deny_unread(reason) if is_agy is None else deny(reason, is_agy)


if __name__ == "__main__":
    try:
        code = main()
    except BaseException:  # never let a call through on the guard's own failure
        code = 2
    sys.exit(code)
