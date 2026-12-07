"""Stop and SessionStart hook (project-kit): keep the project state in step with the code, and
remind this project's sessions of a contract nobody has answered.

Stop: if any file in the project's source folders changed after the state file, ask once for the
state to be updated (or for a one-line reason it doesn't need it). If a contract in .handover/ is
`dispatched` with no `taken`, `held` or `refused` line after its Log's latest `dispatched` line,
ask in the same turn for it to be taken (STANDARD.md, 1.3.0). Works in both Claude Code
(`stop_hook_active`, decision "block") and Antigravity (`executionNum` / `terminationReason`,
decision "continue").

SessionStart (Claude Code): the same reminder, as context and never a block. Compaction is where a
dispatch most likely drops out of a session's memory.

The state path and source folders come from .claude/project-kit.json. The reminder reads only the
files in .handover/ named like a contract, their header and Log, each at most 256 KiB, and never
fails a turn on its own error. This file is the same in every project; `kit.py check` compares it
with the kit's copy.
"""

import json
import os
import re
import sys
from pathlib import Path

KIT_HOOK = "state_sync 1.3.0"

SKIP_PARTS = {"node_modules", ".venv", "__pycache__", "dist", "build", ".git", ".pytest_cache"}
SKIP_NAMES = {"settings.local.json"}
# Antigravity ends a normal turn with "model_stop" (its docs) or "NO_TOOL_CALL"; any other reason
# (an error, the step limit, a cancel) stops without asking.
AGY_NORMAL_STOPS = {"model_stop", "no_tool_call"}

# Contracts (STANDARD.md, 1.2.0 and 1.3.0).
CONTRACT_NAME = re.compile(r"^\d{4}-\d{2}-\d{2}-[^\\/]+\.md$")
CONTRACT_MAX_BYTES = 256 * 1024
CONTRACT_MAX_FILES = 500
STATUS_RE = re.compile(r"^(?:-\s+\*\*)?Status:(?:\*\*)?[ \t]*(\S*)")
LOG_LINE_RE = re.compile(r"^-\s+(\S+)\s+·\s+([a-z-]+)(?:\s+·\s.*)?\s*$")
ANSWERS = {"taken", "held", "refused"}
# Word for word the text of Wright's reminder (Wright Forge's ADR-0028), so a Coordinator only
# ever sees one wording. The moment is the Log's latest dispatched moment, as written.
REMINDER = (
    "A contract waits for this project's Coordinator: .handover/{file}, dispatched {moment}. "
    "If you are the Coordinator, take it with project-kit:take-contract, or add a held or refused "
    "line saying why. If you are not, say so in one line."
)
NO_MOMENT = "(its Log has no dispatched line)"


def allow(is_agy: bool) -> int:
    if is_agy:
        print(json.dumps({"decision": "allow"}))
    return 0


def waiting_contracts(root: Path) -> list:
    """One reminder for each contract dispatched with no taken, held or refused line after its
    Log's latest dispatched line. Reads nothing in .handover/ but the files named like a contract."""
    folder = root / ".handover"
    if not folder.is_dir():
        return []
    names = sorted(p for p in folder.iterdir() if p.is_file() and CONTRACT_NAME.match(p.name))
    reminders = []
    for path in names[:CONTRACT_MAX_FILES]:
        try:
            if path.stat().st_size > CONTRACT_MAX_BYTES:
                continue
            text = path.read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        status, section, moves = "", None, []
        for line in text.replace("\r\n", "\n").split("\n"):
            heading = re.match(r"^##\s+(.+?)\s*$", line)
            if heading:
                section = heading.group(1)
            elif section is None:
                match = STATUS_RE.match(line)
                if match:
                    status = match.group(1)
            elif section == "Log":
                match = LOG_LINE_RE.match(line.strip())
                if match:
                    moves.append((match.group(1), match.group(2)))
        if status != "dispatched":
            continue
        latest = max((i for i, (_, word) in enumerate(moves) if word == "dispatched"), default=-1)
        if any(word in ANSWERS for _, word in moves[latest + 1:]):
            continue
        moment = moves[latest][0] if latest >= 0 else NO_MOMENT
        reminders.append(REMINDER.format(file=path.name, moment=moment))
    return reminders


def reminders_for(root: Path) -> list:
    try:
        return waiting_contracts(root)
    except Exception:  # the reminder never fails a turn
        return []


def main() -> int:
    try:
        data = json.load(sys.stdin)
    except ValueError:
        return 0
    if not isinstance(data, dict):
        return 0
    root = Path(__file__).resolve().parents[2]

    if data.get("hook_event_name") == "SessionStart":
        reminders = reminders_for(root)
        if reminders:
            context = {"hookEventName": "SessionStart", "additionalContext": "\n".join(reminders)}
            print(json.dumps({"hookSpecificOutput": context}))
        return 0

    is_agy = "executionNum" in data or "terminationReason" in data
    if is_agy:
        if str(data.get("terminationReason") or "model_stop").lower() not in AGY_NORMAL_STOPS:
            return allow(True)
        try:
            if int(data.get("executionNum", 1) or 1) > 1:
                return allow(True)
        except (TypeError, ValueError):
            return allow(True)
    elif data.get("stop_hook_active"):
        return 0

    reasons = reminders_for(root)

    try:
        manifest = json.loads((root / ".claude" / "project-kit.json").read_text(encoding="utf-8"))
    except (OSError, ValueError):
        manifest = {}
    if not isinstance(manifest, dict):
        manifest = {}
    state_rel = (manifest.get("docs") or {}).get("state", "docs/PROJECT-STATE.md")
    state = root / state_rel
    if state.exists():
        newest = 0.0
        for folder in manifest.get("source_dirs") or ["src", ".claude"]:
            base = root / folder
            if not base.is_dir():
                continue
            for current, dirs, files in os.walk(base):
                dirs[:] = [d for d in dirs if d not in SKIP_PARTS]
                for name in files:
                    if name not in SKIP_NAMES:
                        newest = max(newest, os.stat(os.path.join(current, name)).st_mtime)
        if newest > state.stat().st_mtime + 1:
            reasons.append(
                f"Source changed after {state_rel}. Update it (/handoff: Now, Next and a "
                "session-log entry), or say in one line why it doesn't need it."
            )

    if reasons:
        print(json.dumps({"decision": "continue" if is_agy else "block", "reason": "\n".join(reasons)}))
        return 0
    return allow(is_agy)


if __name__ == "__main__":
    sys.exit(main())
