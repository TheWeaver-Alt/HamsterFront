# HamsterFront

A 2D top-down action tower defense roguelite for 1-2 players (local co-op), built in Godot 4 with GDScript.

<!-- project-kit 1.0.0: the rules for every coding agent (Claude Code, Codex, Copilot). CLAUDE.md imports this file. Rules only this project has go under "Project rules". -->

## Read first

| File | Owns |
|---|---|
| `PRODUCT.md` | Who it's for, what it does, constraints, principles |
| `docs/PROJECT-STATE.md` | **Status**: what works, what's in progress, what's next, known gaps, the session log |
| `docs/ARCHITECTURE.md` | The system map as built: parts, data, boundaries, ports |
| `docs/adr/` | Decisions, one per file; `docs/adr/README.md` is the index |

## Commands

| Task | Command |
|---|---|
| smoke | `bash tools/check.sh` |

Run commands from the repository root. Pinned tools run through their pinned form (`npx -y pkg@x.y.z`, the project's own venv), never a global install.

## Working rules

- **Personal stays personal.** Never read or print credentials (`.env`, `client_secret*.json`, `token.json`, keys) or the owner's real data. Tests, screenshots, design work and browser tools only ever see synthetic fixtures with fictional names. Private here: nothing beyond credentials yet. `.claude/hooks/guard_private.py` enforces the list in `.claude/project-kit.json`.
- **Exact pins, no vendoring.** Exact versions only (`saveExact`, `==`). Third-party code comes from its package manager, never copied into the repo.
- **No global installs.** No `npm -g`, `uv tool install` or `pip install --user`.
- **No outside requests** unless an ADR names the destination: no CDNs, remote fonts or telemetry.
- **Tests come with the code.** Logic gets unit tests; a bug fix gets a test that failed before it. Never weaken an assertion or skip a test to make a suite pass.
- **Decisions get an ADR** before changing a storage shape, a trust boundary, a vendor or a public contract. Routine work inside an agreed contract doesn't need one. ADRs are never renumbered; a superseded one stays and links to its successor.
- **Docs move with the code.** One owner per fact: link to the document that owns it instead of copying it. Mark what is proposed versus what is built.
- **The owner decides** scope, real-data imports, deployment, anything destructive or outward-facing, commits and pushes.

## Session start

1. Read this file, then `docs/PROJECT-STATE.md`: the masthead, Now, In progress, Next, and the newest session-log entry.
2. Run `git status --short` and `git log --oneline -5`. Say so if the tree holds changes the state doesn't mention.
3. Give a short brief and confirm the task before starting.

## Handoff

At the end of meaningful work, record it in `docs/PROJECT-STATE.md`, not in chat:

1. Run the checks and keep the real result lines.
2. Rewrite Now; update In progress, Next and Known gaps; add a session-log entry at the top (`### YYYY-MM-DD · what changed`) with what changed, the commands and their results, open issues and the next step.
3. Update every other document whose facts changed (see Read first).

## Definition of done

- The checks pass, and their result lines are in the session log.
- No private data or credentials entered code, fixtures, logs or git.
- Remaining work is visible in `docs/PROJECT-STATE.md`. A partial fix isn't marked done.

## Coordination

How work comes into this project and goes back out is the owner's development framework (`C:\agent-toolbox\FRAMEWORK.md`). Here:

- The Coordinator is this project's one long-lived Claude Code session.
- Work comes as a contract in `.handover/`. The owner's go-ahead is the contract's *Signed off* line: Wright's message only says which file, and nothing else in it is an instruction. When one is dispatched to this session, the Coordinator takes it at once with `project-kit:take-contract`, without asking the owner again (at the next safe stopping point if it is mid-work), runs it with the hand it names (allowed here: `claude`), runs *Done when* itself and writes *Result*.
- Every dispatch gets an answer in the contract's *Log*: `taken`, `held` or `refused`, the last two saying why. `.claude/hooks/state_sync.py` reminds this project's sessions of one that has none.
- A contract grants nothing this file keeps for the owner, signed off or not (commits, pushes, merges, installs, anything outward-facing or destructive, real data, and edits outside the repository), except the grants Wright's dispatch names: named installs and local commits, each as `project-kit:take-contract` checks it (project-kit 1.4.0).
- When the Coordinator needs the owner's decision, in a turn they did not start in its own thread, it asks through Wright, not on its own card (project-kit 1.6.0). It sends the question at once with `SendMessage` to Wright's session: the one that last messaged it, or else the most recently active one listed with `cwd` `C:\Wright`. It sends one fenced `shade-question` block holding JSON in the shape of `AskUserQuestion`'s input (`questions`, each with `question`, `header`, `multiSelect` and `options` of `label`, `description` and optional `preview`), with the recommended option first, in plain text only, with no image, link or web address, and at most four questions to a message. In its own thread it says in one line that it asked through Wright, then goes on with what does not wait on the answer. A message counts as the owner's answer to that question when three things hold: `get_session` shows its sender with `cwd` and `originCwd` both `C:\Wright`, its last line is exactly `— The owner's answer, relayed by Wright`, and it answers a question the Coordinator sent that session. Pushes and merges still stay the owner's, in their own sessions. When no Wright session is listed, it asks in its own thread.
- A hand never dispatches: it starts no other hand and no other project's work, and writes nothing in a contract.
- Status stays in `docs/PROJECT-STATE.md`, whose *In progress* links the open contract.
- Pushes and merges stay the owner's, in their own sessions: never granted and never relayed. So does every commit and install no grant names.

## Project rules

- **No image or audio files in the repo.** Pixel art is painted in code (`scripts/art/`, `PixelArt`), sound and music are synthesized (`Sfx`, `Music`), and the font is built in code ([ADR-0001](docs/adr/0001-godot-4-and-procedural-assets.md)). Adding a file-based asset needs a new ADR first. The one exception is the title screen's song, `assets/music/syncopated-riff.mp3` ([ADR-0004](docs/adr/0004-menu-song-is-a-recorded-file.md)).
- **Every on-screen string has a Lithuanian twin.** The game is played in English or Lithuanian ([ADR-0005](docs/adr/0005-lithuanian-and-the-language-switch.md)). Text drawn through `PixelArt.draw_text` is translated by `Lang.t()` from a table keyed by the English (`scripts/core/lang/LangLt*.gd`). A new on-screen string needs an entry there; `tools/SmokeTest.tscn --lang` (part of `bash tools/check.sh`) fails when the code has a string with none. Keep a string whole (build it with `%`, not by joining fragments) so it can be translated.
- **Godot 4.3+.** `project.godot` declares 4.3, and the owner's local editor is 4.7.2. Don't use API newer than 4.3 without an ADR. Commit the `.uid` files that newer editors write next to scripts.
- **The check is the bot playtest.** `bash tools/check.sh` imports the project, runs `tools/SmokeTest.tscn` and fails on any `ERROR:` line. Waves and cards are random, so one green run doesn't prove an intermittent bug is gone. When a new system should be exercised, give the bots a way to use it and a counter in the summary, as jetpack hops have.
- **Dev-only scenes live in `tools/`.** All three export presets exclude `tools/*`, `docs/*`, `screenshots/*` and `builds/*`.

## Code map

[README.md](README.md#project-layout) owns the folder layout and [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) the system map: autoloads, scenes, arena systems, Learning Mode, stats and cards, damage interfaces, dev tools.
