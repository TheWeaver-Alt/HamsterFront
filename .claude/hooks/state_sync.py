"""Stop hook (project-kit): keep the project state in step with the code.

If any file in the project's source folders changed after the state file, ask once for the state
to be updated (or for a one-line reason it doesn't need it). Works in both Claude Code
(`stop_hook_active`, decision "block") and Antigravity (`continuationActive`, `executionNum` and
`terminationReason`, decision "continue").

2.0.0 dropped the contract reminder and the SessionStart handler: no session waits for a dispatch
any more (Wright starts a worker for each contract), so there is nothing to remind. A SessionStart
call left in older settings gets silence. The state path and source folders come from
.claude/project-kit.json. The hook never fails a turn on its own error. This file is the same in
every project: `kit.py check` compares it with the kit's copy and `kit.py upgrade` renews it.

2.0.1 leaves worktrees alone. A worktree under .claude/worktrees/ (a worker's, or a lane's) is a
checkout of its own, so its files never count as this checkout's source: a fresh one is newer
than any state file. And a session that works in one is never asked. The hook runs there as the
main checkout's (a worker's on CRATE did, 2026-12-10), so its question would be about the wrong
checkout, and the answer would end the worker's turn in place of its report. Its contract and
Wright's review keep its own state in step.

2.1.0 counts .worktrees/ too, where a contract's worktree lives in either IDE, and in Antigravity
waits for the turn to be fully idle: while background tasks still run (`fullyIdle` false) it never
asks, since they may be the ones bringing the state in step.
"""

import json
import os
import sys
from pathlib import Path

KIT_HOOK = "state_sync 2.1.0"

SKIP_PARTS = {"node_modules", ".venv", "__pycache__", "dist", "build", ".git", ".pytest_cache"}
SKIP_NAMES = {"settings.local.json"}
# Where a checkout's worktrees live, each a checkout of its own: Claude Code's and the desktop
# app's, and (2.1.0) the harness-neutral folder a contract's worktree gets.
LANES = ((".claude", "worktrees"), (".worktrees",))
# Antigravity ends a normal turn with "model_stop" (its docs) or "NO_TOOL_CALL"; any other reason
# (an error, the step limit, a cancel) stops without asking.
AGY_NORMAL_STOPS = {"model_stop", "no_tool_call"}
AGY_KEYS = ("executionNum", "terminationReason", "continuationActive", "fullyIdle")


def allow(is_agy: bool) -> int:
    if is_agy:
        print(json.dumps({"decision": "allow"}))
    return 0


def agy_continuing(data: dict) -> bool:
    """True when Antigravity is already continuing a turn, so the hook has asked once already."""
    if "continuationActive" in data:
        return bool(data.get("continuationActive"))
    if "executionNum" not in data:
        return False
    try:
        # 0 and 1 are a turn's first stop; a later one is a continuation. No `or 1`: 0 stays 0.
        return int(data["executionNum"]) > 1
    except (TypeError, ValueError):
        return True  # unreadable: never risk asking in a loop


def lanes_of(root: Path) -> tuple:
    """The folders that hold this checkout's worktrees, as paths to compare."""
    return tuple(os.path.normcase(os.path.abspath(root.joinpath(*lane))) for lane in LANES)


def within(path: str, folder: str) -> bool:
    return path == folder or path.startswith(folder.rstrip(os.sep) + os.sep)


def in_lane(data: dict, root: Path) -> bool:
    """True when the session works inside one of this checkout's worktrees (2.0.1). A cwd it can't
    read counts as not."""
    cwd = data.get("cwd")
    if not isinstance(cwd, str) or not cwd:
        return False
    try:
        here = os.path.normcase(os.path.realpath(cwd))
    except (OSError, ValueError):
        return False
    return any(here != lane and within(here, lane) for lane in lanes_of(root))


def stale_state(root: Path) -> str:
    """The reason to ask, or "" when the state is in step (or there is none to keep)."""
    try:
        manifest = json.loads((root / ".claude" / "project-kit.json").read_text(encoding="utf-8-sig"))
    except (OSError, ValueError):
        manifest = {}
    if not isinstance(manifest, dict):
        manifest = {}
    state_rel = (manifest.get("docs") or {}).get("state", "docs/PROJECT-STATE.md")
    state = root / state_rel
    if not state.exists():
        return ""
    lanes = lanes_of(root)
    newest = 0.0
    for folder in manifest.get("source_dirs") or ["src", ".claude"]:
        base = root / str(folder)
        if not base.is_dir():
            continue
        for current, dirs, files in os.walk(base):
            if any(within(os.path.normcase(os.path.abspath(current)), lane) for lane in lanes):
                dirs[:] = []  # a worktree is a checkout of its own (2.0.1)
                continue
            dirs[:] = [d for d in dirs if d not in SKIP_PARTS]
            for name in files:
                if name not in SKIP_NAMES:
                    try:
                        newest = max(newest, os.stat(os.path.join(current, name)).st_mtime)
                    except OSError:
                        continue
    if newest > state.stat().st_mtime + 1:
        return (
            f"Source changed after {state_rel}. Update it (/handoff: Now, Next and a "
            "session-log entry), or say in one line why it doesn't need it."
        )
    return ""


def main() -> int:
    try:
        data = json.loads(sys.stdin.buffer.read().decode("utf-8-sig"))
    except (ValueError, OSError, AttributeError):
        return 0
    if not isinstance(data, dict):
        return 0
    event = data.get("hook_event_name")
    if event and event != "Stop":
        return 0

    is_agy = any(key in data for key in AGY_KEYS)
    if is_agy:
        if data.get("fullyIdle") is False:
            return allow(True)  # background tasks still run (2.1.0): ask once the turn is really over
        if str(data.get("terminationReason") or "model_stop").lower() not in AGY_NORMAL_STOPS:
            return allow(True)
        if agy_continuing(data):
            return allow(True)
    elif data.get("stop_hook_active"):
        return 0

    try:
        root = Path(__file__).resolve().parents[2]
        reason = "" if in_lane(data, root) else stale_state(root)
    except Exception:  # the hook never fails a turn
        reason = ""
    if reason:
        print(json.dumps({"decision": "continue" if is_agy else "block", "reason": reason}))
        return 0
    return allow(is_agy)


if __name__ == "__main__":
    sys.exit(main())
