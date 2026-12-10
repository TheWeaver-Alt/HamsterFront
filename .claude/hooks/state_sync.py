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
"""

import json
import os
import sys
from pathlib import Path

KIT_HOOK = "state_sync 2.0.0"

SKIP_PARTS = {"node_modules", ".venv", "__pycache__", "dist", "build", ".git", ".pytest_cache"}
SKIP_NAMES = {"settings.local.json"}
# Antigravity ends a normal turn with "model_stop" (its docs) or "NO_TOOL_CALL"; any other reason
# (an error, the step limit, a cancel) stops without asking.
AGY_NORMAL_STOPS = {"model_stop", "no_tool_call"}
AGY_KEYS = ("executionNum", "terminationReason", "continuationActive")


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
    newest = 0.0
    for folder in manifest.get("source_dirs") or ["src", ".claude"]:
        base = root / str(folder)
        if not base.is_dir():
            continue
        for current, dirs, files in os.walk(base):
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
        if str(data.get("terminationReason") or "model_stop").lower() not in AGY_NORMAL_STOPS:
            return allow(True)
        if agy_continuing(data):
            return allow(True)
    elif data.get("stop_hook_active"):
        return 0

    try:
        reason = stale_state(Path(__file__).resolve().parents[2])
    except Exception:  # the hook never fails a turn
        reason = ""
    if reason:
        print(json.dumps({"decision": "continue" if is_agy else "block", "reason": reason}))
        return 0
    return allow(is_agy)


if __name__ == "__main__":
    sys.exit(main())
