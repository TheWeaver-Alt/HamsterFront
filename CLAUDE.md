@AGENTS.md

# Claude Code

<!-- project-kit 2.0.0 -->

Everything above comes from `AGENTS.md`, the rules for every agent. This part is only for
Claude Code. Start sessions in this folder: the hooks and the Playwright origins load from the
folder a session starts in.

## Skills

| Skill | Use |
|---|---|
| `/start` | Session start: reads the state, checks git, gives a brief |
| `/verify` | Runs the checks before a change is called done |
| `/handoff` | Session end: records what changed in `docs/PROJECT-STATE.md` |
| `/adr` | Starts a new decision record in `docs/adr/` |

## Hooks

Dual-protocol scripts in `.claude/hooks/`, wired in `.claude/settings.json` (Claude Code, as
`python "${CLAUDE_PROJECT_DIR}/.claude/hooks/<script>.py"`, so a moved or cloned folder keeps them)
and `.agents/hooks.json` (Antigravity, as `python ../.claude/hooks/<script>.py`, because it runs
hooks from `.agents/`):

- `.claude/hooks/guard_private.py` (PreToolUse) blocks credentials, the private paths in
  `.claude/project-kit.json`, browser or shell access to its `never_open` ports, and any edit to the
  files that guard this project. It fails closed: a call it can't read is blocked.
- `.claude/hooks/state_sync.py` (Stop) asks for `docs/PROJECT-STATE.md` to be updated when source
  changed after it.

`kit.py upgrade` renews both, and their entries, from the kit; nobody edits them by hand.

## Global plugins

- **project-kit:** `project-kit:align-project` checks this repo against the owner's standard, and
  `project-kit:take-contract` runs a contract from `.handover/` in the worker session Wright starts
  for it (see *How work runs* in `AGENTS.md`).
- Design skills and browser tools never run on personal material.
