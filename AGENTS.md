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

## How work runs

- **Two ways in.** Through Wright: the owner signs off a contract in `.handover/`, and Wright starts a worker session for it on its own task branch, `wright/YYYY-MM-DD-<slug>`, which runs it with `project-kit:take-contract` and is archived once done. Or hands-on: the owner opens a session here and drives it, with no contract.
- **Hands allowed here:** `claude`. A worker runs its own contract only, and starts no other session.
- **Tier 0, without asking:** the task branch or worktree, an install that only syncs the unchanged lockfile (`npm ci`, `uv sync --locked`), the checks, `kit.py check` and `kit.py upgrade`, and local commits on the task branch once the checks pass. Hands-on, commit only when the owner asks.
- **Tier 1, signed off first:** new or changed dependencies and pins, ADRs, storage or trust shapes, a new project and its repository: in a contract, its *Scope* names them; hands-on, ask the owner.
- **Tier 2, the owner's alone and never delegated:** merges into `main`, pushes, anything public or outward-facing, `~/.claude/` and global installs, real data, credentials, `never_open` ports, and the files that guard this project (`.claude/hooks/`, `.claude/settings*.json`, `.claude/project-kit.json`, `.agents/hooks.json`, `.git/hooks/`), which the guard keeps every agent from editing and only the owner or `kit.py upgrade` changes.
- **One status file:** `docs/PROJECT-STATE.md`. A worker records its run there and in its contract's *Result*; Wright reads both, and the git log.

## Project rules

- **No image or audio files in the repo.** Pixel art is painted in code (`scripts/art/`, `PixelArt`), sound and music are synthesized (`Sfx`, `Music`), and the font is built in code ([ADR-0001](docs/adr/0001-godot-4-and-procedural-assets.md)). Adding a file-based asset needs a new ADR first. The one exception is the title screen's song, `assets/music/syncopated-riff.mp3` ([ADR-0004](docs/adr/0004-menu-song-is-a-recorded-file.md)).
- **Every on-screen string has a Lithuanian twin.** The game is played in English or Lithuanian ([ADR-0005](docs/adr/0005-lithuanian-and-the-language-switch.md)). Text drawn through `PixelArt.draw_text` is translated by `Lang.t()` from a table keyed by the English (`scripts/core/lang/LangLt*.gd`). A new on-screen string needs an entry there; `tools/SmokeTest.tscn --lang` (part of `bash tools/check.sh`) fails when the code has a string with none. Keep a string whole (build it with `%`, not by joining fragments) so it can be translated.
- **Godot 4.3+.** `project.godot` declares 4.3, and the owner's local editor is 4.7.2. Don't use API newer than 4.3 without an ADR. Commit the `.uid` files that newer editors write next to scripts.
- **The check is the bot playtest.** `bash tools/check.sh` imports the project, runs `tools/SmokeTest.tscn` and fails on any `ERROR:` line. Waves and cards are random, so one green run doesn't prove an intermittent bug is gone. When a new system should be exercised, give the bots a way to use it and a counter in the summary, as jetpack hops have.
- **Dev-only scenes live in `tools/`.** All three export presets exclude `tools/*`, `docs/*`, `screenshots/*` and `builds/*`.

## Code map

[README.md](README.md#project-layout) owns the folder layout and [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) the system map: autoloads, scenes, arena systems, Learning Mode, stats and cards, damage interfaces, dev tools.
