# Project state

**Stage:** playable start to finish (twenty waves and a final boss), four mechs, English and Lithuanian · **Last updated:** 2026-12-10 · **Next:** the owner reads the Lithuanian and plays the whole game (siege tank, the Gouda, the new numbers).

<!-- project-kit 1.6.0. This file owns status. /handoff rewrites Now and adds a session-log entry at the top. -->

## Now

- **The game now ends.** A run is twenty waves (`GameManager.final_wave`; it was ten until the owner moved it on 2026-11-07). Wave 20 brings the **Great Horned Gouda** (`GoudaBrain`, `GoudaArt`, kind `gouda`, 2600 base HP): it summons Clan-Squeakers, lobs mold flasks that leave gas clouds, and charges along a red lane; if it crashes into a wall it is dizzy and takes 1.4x. Three phases by health. Killing it sets phase `victory`, the clan scatters, and the victory screen (`GameOverScreen.open(true)`) offers PLAY AGAIN, KEEP PLAYING (endless waves, `GameManager.endless`) and TITLE. The HUD shows `WAVE n/20`, FINAL WAVE, and a boss bar with notches at the phase thresholds.
- **Owner's feedback of 2026-11-05, done:** the jetpack recharges for 4 s (`MechPlayer.HOP_COOLDOWN`, with a fizz bar under the feet); upgrading towers or the Silo never asks a Learning Mode puzzle (only the vending machine's cards do; `MainArena._solve_gate` is gone); upgraded towers look different (a ground ring, a flapping pennant, silver or gold pips and twinkles at levels 2 and 3); the tank's alt is **Siege Mode** (toggle; digs in, shakes the ground, 40% less damage, shells reach 340 px and hit 55, slower fire; ADR-0003 amended); the tank (260 HP) and the robot (175 HP, stronger shotgun and fist) were buffed; the spider ball and the drone were left alone as the owner described them.
- **Lithuanian** (proposed in [ADR-0005](adr/0005-lithuanian-and-the-language-switch.md)): `Lang` autoload, the nine Lithuanian letters in the pixel font, `Lang.t()` hooked into `PixelArt.draw_text`/`text_width` and the four text-wrapping functions, a language switch on the title screen (L, pad X, or click the chip), the choice kept in `user://settings.cfg`, and a `--lang` check. The Lithuanian table (`scripts/core/lang/LangLt.gd`, 548 entries) was drafted by a helper agent and has **not been read by a Lithuanian speaker**. The title, controls page, HUD, card draft, pause menu, game-over and victory screens were looked at on screenshots in Lithuanian and fit; the maths quiz screen and the Ogre and Gouda fights were not looked at in Lithuanian.

- A full run plays end to end: a join screen (keyboard and mouse, P2 keyboard, gamepads), the ¾-view elevated Backyard with three canyon lanes, plateaus and ramps, build and wave phases, the vending-machine card draft after each wave, and game over when the Silo's structure gives out.
- The Silo is a steel grain silo with a seed-level window ([ADR-0002](adr/0002-silo-hp-and-seed-store.md)). Seeds are the one currency and live in its store, which holds 150 and can be upgraded to 250, 400 and 600 (60, 120 and 200 seeds). A full store stops banking and the rest stays in the cheeks. The HUD shows `seeds/capacity`, and an UPGRADE tag floats above the Silo when a pilot is in reach.
- Cards are pictures: each of the 37 has a big drawing of what it does, a short name and one to three arrows for how strong it is. Cursed cards stack the good picture over the bad one. The old sentences are a small grey line under the hand for a grown-up. The pause menu and the game-over screen list cards as strips of the same pictures (`scripts/core/CardFaces.gd`, `scripts/art/CardArt.gd`).
- Cards cost seeds ([ADR-0002](adr/0002-silo-hp-and-seed-store.md) item 5). At the vending machine each pilot's first card is free. The other two in their hand carry a price in the card's corner (10, 20 or 35 seeds by its arrows; cursed cards 5, 10 or 20) and are bought from the Silo's shared store. The Silo's seed count shows in the corner with a "-20" when you pay, cards out of reach are greyed, and a pilot is done on back (or DONE) or when nothing left is affordable. With Learning Mode on, every card asks one puzzle. The prices are a first pass (`CardDB.PRICE_BY_POWER`).
- Four mechs ([ADR-0003](adr/0003-chassis-roster-and-weight.md)), each pilot picking their own on the title screen (the slot shows its portrait): BRAWLER-01 (robot), WHEELER-X (spider ball), HOWITZER-9 (tank: shells lobbed onto the nearest rat, Stomp) and WHIRLYBIRD-Z (drone: flies over cliffs and towers, seed bombs, Rotor Gust). All have the cheek pouch (bank, cram, spit), wheel heat (sprint, redline, spin-out, vent) and alt attacks, and the Soda-Bottle Jetpack card for hopping cliffs (not offered to the drone). Seed weight is per mech: the tank loses 12% of its speed with full cheeks, the spider ball 25% (and its wheel heats up to 80% faster), the robot 40% and the drone 55% (and it sags lower).
- The full enemy roster (Clan-Squeakers, Jezzails, Plague-Stink Monks, Doom-Roombas, the Rat-Ogre Bruiser), animated, with death animations and burrow crawl-outs.
- Five towers with three upgrade levels, a +15% high-ground range bonus and Sugar Rush overdrive.
- Learning Mode (Counting, Maths to 10, Maths to 20; per player) and KID MODE. About half of each level's puzzles are pictures with almost no words (patterns, odd one out, shapes and shadows, mirror, jigsaw piece, balance scale) and the rest are numbers. A wrong answer is never a penalty: a picture hint starts and the wrong buttons fade.
- The title screen plays a recorded song, `assets/music/syncopated-riff.mp3`, looping ([ADR-0004](adr/0004-menu-song-is-a-recorded-file.md), Proposed). The battle and build-phase music is procedural chiptune (ducking; M toggles it). Also gas, flame and scorch hazards, iris scene transitions, and polished FX, HUD and menus.
- Export presets for Windows, Linux and macOS. Fullscreen by default, F11 toggles, Esc on the title screen quits. The Windows export was rebuilt on 2026-11-05 after the ending, siege mode and Lithuanian work (`builds/windows/HamsterFront.exe`, 115 MB, gitignored); it starts and keeps running for 8 seconds without a script error.
- `bash tools/check.sh` fuzzes the Learning Mode question generators (18,000 questions), then runs the two-bot playtest headless on Godot 4.7.2. It clears 5 waves and carries six regressions: a mortar shell outliving its tower (`--lob-free`), a mech wedged in a new tower (`--stuck`), the Silo store rules and the Learning Mode puzzle gate (`--economy`), the card prices and the vending machine's rules (`--shop`), and the menu song importing, loading and looping (`--music`). A second run plays the tank and the drone (`--mechs`).
- **Project setup:** aligned to project-kit 1.6.0 on 2026-12-07 (was 1.0.0), committed on `main` as `0c32045` (not pushed). `.handover/` (for work orders from Wright, empty) and `.agents/` (the Antigravity bridge to `.claude/`) exist, `AGENTS.md` has a *Coordination* section, and both hooks are the kit's current copies. The Superpowers module was declined. No contract has ever been dispatched here.

## In progress

- The polish pass (`2689be6` to `bf847bc` on `main`). Its first commit is marked "in progress". Whether more is planned is the owner's call.
- **Owner's brief of 2026-11-02** (the kid loves the game). Build order is economy, then chassis, then cards, then the Workshop. Done means each piece is playable and `bash tools/check.sh` passes.
  - Done and merged on 2026-11-05: **visual puzzles** (item 1), **Silo and economy** (item 2, [ADR-0002](adr/0002-silo-hp-and-seed-store.md)) and the fix for a **mech wedged in a freshly built tower**.
  3. **Four mechs** ([ADR-0003](adr/0003-chassis-roster-and-weight.md)): done and checked (2026-11-05). All four are selectable. Still open: locking the tank and the drone behind the Workshop, which needs the Workshop's own ADR.
  4. **Simpler cards**: done as picture-first cards (all 37 redrawn, none cut), and the cards are paid for in seeds (first card free, the rest priced by their arrows; ADR-0002 item 5 done and checked, 2026-11-05).
  5. **Workshop**: Vampire Survivors-style upgrades per mech between runs, saved in a file. The tank and drone unlock here. Needs its own ADR for the save file before any code.
  6. **Two gamepads**: `PlayerInput` and the title screen look like they already support `pad0` and `pad1`. Try it on real hardware.
  7. **Handbook** (an encyclopedia of rats, mechs, towers and cards, picture-first): requested by the owner on 2026-11-05, not started. Most of its data exists (the card pictures, the rat and tower stats, the mech roster). Remembering what a child has discovered needs the save file, so that part waits for the Workshop's ADR.

## Next

0. The owner reads the Lithuanian (README says it is untested by a native speaker), says what sounds wrong, and accepts or changes ADR-0005. Shorter or friendlier wordings go in `scripts/core/lang/LangLt.gd` (keys are the English text; `bash tools/check.sh` keeps the table complete).
1. The handbook (an encyclopedia of rats, mechs, towers and cards), picture-first.
2. Write the Workshop's ADR (the save file) before any Workshop code.
3. A play session by a person (the tank, the drone and the card prices), then tune.

## Known gaps and risks

- The 39 card pictures are first-pass art. A few are abstract (salt, sticky shells, sugar, sneeze) and need a child's eye. They were checked on screenshots of the draft screen (one and two pilots), the pause menu and the game-over screen, not on the title screen. On cursed cards the pictures are drawn small (the card has two rows).
- The tank, the drone and all the new weapon numbers (shell 20 damage, seed bomb 12, stomp, gust) are first-pass and unplayed by a person. The art is first-pass too. The tank and the drone were checked on screenshots in six states each, but nobody has watched the shell arc, the stomp ring or the gust arcs in motion.
- A hovering drone is blocked by walls, props and the Silo but not by cliffs or towers, and nothing stops it ending a hop-free flight over a cliff face; rats can still reach it with melee. Whether that is too strong needs play.
- The before/after mech comparison covers idle, cheeks, downed and walking. Firing and the alt attacks are not in it (random spread and particles), so the bots cover their logic and a person has to look at the rest. The capture and diff scripts were scratch work and are not in the repo.
- The card prices (10/20/35 seeds, cursed 5/10/20) are a first pass and unplayed by a person. Whether a child saves for towers or spends everything on cards, and whether the free card feels free enough, needs play. A full store makes cards cost "nothing" in effect (the seeds would not fit anyway), which may be the right nudge or too generous.
- Paid cards were not played through the real Learning Mode quiz screen by a person: a bot run with `--learning=2` (13 puzzles asked for 6 free picks and 7 purchases) and a stand-in quiz in `--shop` cover the flow.
- The economy numbers (capacity 150/250/400/600, upgrade costs 60/120/200, the wave bonus clamped to the store) are a first pass. No real player has tried them yet, and the bots start with 400 seeds, so the cap barely bites in `tools/check.sh`.
- The new picture puzzles were checked on screenshots for five types (pattern, odd, mirror, scale, piece) at one level. The other types need a look while playing.
- The siege tank, the Gouda fight (a 20-wave run, 2600 base HP times the wave's multiplier x0.75, which is about 16,000 HP at wave 20; its three phases and moves), the buffed numbers for the tank (260 HP) and the robot (175 HP), the 4-second jetpack recharge and the upgraded-tower look were checked by bots and screenshots only; nobody has played them. The bots won the three-wave test game against the Gouda in kid mode in about two minutes of game time, which says little about a child's ten-wave game.
- The Lithuanian table is a machine draft and no Lithuanian speaker has read it. Some wordings were squeezed to fit (HUD labels `MAI`/`KAR`, `FINALAS`, `AMB.`). The controls page and the maths quiz were looked at in Lithuanian less closely than the other screens, and the Gouda and Ogre fights not at all.
- The Gouda is not in the controls page's rat list (adding it would overflow the English page).
- The two merged worktrees (`.claude/worktrees/visual-puzzles-6c3027` and `.claude/worktrees/magical-satoshi-a50127`) and their branches are still on disk.
- A wave bonus that doesn't fit in the store is lost. The float text says "SILO FULL", but a child may still find it unfair. Revisit after play.
- `tools/check.sh`'s import step doesn't parse every script. A script that only loads at runtime (the tower brains, say) is caught only if the smoke run uses it.
- The smoke test is unseeded, so a failure can't be replayed on demand.
- No unit tests: the bot playtest is the only automated check. Picking a test approach for GDScript needs an ADR.
- Smoke runs end with `WARNING: 4 ObjectDB instances were leaked at exit`.
- Only the Windows export has been built (2026-11-05, Godot 4.7.2 release templates). It was started for 7 seconds and left running, but nobody has played the build. Linux and macOS haven't been built.
- The menu song ([ADR-0004](adr/0004-menu-song-is-a-recorded-file.md)): its source and licence are not known to the project (the tags say artist "flyhi420", no licence), so the ADR stays Proposed until the owner confirms. It is a 4.7 MB binary that enters git history for good once committed, and every build carries it. It was measured (about 2 dB louder than the battle track on average) but no person has listened for the loop point.
- Doc drift: the README's project layout lists only `ARCHITECTURE.md` under `docs/` (it also holds `PROJECT-STATE.md` and `adr/`), and the *Project setup* bullet in *Now* still says project-kit 1.6.0, a *Coordination* section and "no contract has ever been dispatched" (the project is on 2.0.1 with *How work runs*, and a contract has been run). The 2026-12-10 docs contract left both alone, as outside its scope.
- `PRODUCT.md`: success criteria are undecided, and the principles are proposed, not confirmed.
- The old branch `claude/vibrant-mayer-30ahpn` (2 commits, history unrelated to `main`) is still on GitHub.

## Decisions

| Date | Decision | By | Recorded in |
|---|---|---|---|
| 2026-11-02 | Godot 4 + GDScript, every asset generated in code (recorded from the code as built) | owner | [ADR-0001](adr/0001-godot-4-and-procedural-assets.md) |
| 2026-11-02 | Silo keeps its HP and gains a seed store with capacity; seeds are the universal currency | owner | [ADR-0002](adr/0002-silo-hp-and-seed-store.md) |
| 2026-11-05 | Mechs are a data roster with a script per chassis. The four mechs' roles and numbers are confirmed (the numbers are a first pass). | owner | [ADR-0003](adr/0003-chassis-roster-and-weight.md) |
| 2026-11-05 | Cards are picture-first and all 37 are redrawn (none cut); no percentages on the card | owner | this file, `PRODUCT.md` principle 4 |
| 2026-11-05 | At the vending machine the first card is free and the rest of the hand costs seeds from the shared Silo store (price by arrows); every card asks a puzzle in Learning Mode. The owner's reply to the options was "You have to do learning thing to get that free card", read as keeping the free card behind its puzzle (to confirm). | owner | [ADR-0002](adr/0002-silo-hp-and-seed-store.md) item 5 |
| 2026-11-07 | The Gouda comes on wave 20, not wave 10 ("we had pretty decent balance, but now Gouda comes too early") | owner | `GameManager.final_wave`, this file |
| 2026-11-05 | The game ends (at wave 10 until 2026-11-07): the Great Horned Gouda is the last wave's boss, beating it wins; the players may keep playing endless waves. Upgrades never ask a Learning Mode puzzle; the jetpack recharges for 4 s; the tank's alt is Siege Mode (ADR-0003 amended). The wave count (10) and the Gouda's numbers are first guesses. | owner | this file, `README.md`, `PRODUCT.md` |
| 2026-11-05 | Lithuanian: text translated where it is drawn, tables keyed by the English, the choice kept in `user://settings.cfg`. Proposed until the owner has read the translation. | owner | [ADR-0005](adr/0005-lithuanian-and-the-language-switch.md) |
| 2026-11-05 | A handbook of rats, mechs, towers and cards is wanted; discovery tracking waits for the save file | owner | this file |
| 2026-11-05 | The title screen's song is the owner's file `Syncopated Riff.mp3`, the one recorded asset in the repo. Proposed until the owner confirms where it came from. | owner | [ADR-0004](adr/0004-menu-song-is-a-recorded-file.md) |
| 2026-11-02 | Robot and octopus from the start; tank and drone unlock in the Workshop (to go into the Workshop's ADR) | owner | this file |
| 2026-11-02 | Build order: economy, chassis, cards, Workshop; visual puzzles in parallel | owner | this file |
| 2026-11-02 | The game is called HamsterFront (was "Defence of Hamsterland: Mech-Pouch Protocol"). The title screen keeps "MECH-POUCH PROTOCOL" as its subtitle. | owner | `project.godot`, `README.md` |
| 2026-12-07 | Aligned to project-kit 1.6.0 (hands `claude` only, `personal: false`; the optional Superpowers module declined) | owner | `.claude/project-kit.json` |
| 2026-11-02 | Aligned to project-kit 1.0.0 | owner | `.claude/project-kit.json` |
| 2026-11-02 | Commit the `.uid` files Godot 4.4+ writes | owner | `AGENTS.md` (Project rules) |
| 2026-11-02 | GitHub's default branch is `main` | owner | GitHub repo settings |

## Session log

### 2026-12-10 · Docs in step with the game

- A worker on Wright's contract `.handover/2026-12-10-doc-drift.md` (signed off 2026-12-10 21:16), on `wright/2026-12-10-doc-drift`, cut from `main` at `6d010d8`. Documentation only: no code, scene, script, tool or `project.godot` changed, so the game plays as it did.
- `README.md`: the project layout names all eight autoloads as `project.godot` lists them (`Transition` was missing), and its `tools/` line names `check.sh`, `SmokeTest`, `MathQuizPreview` and `ArtPreview`. Two new sections, *The check* and *Learning Mode question preview*, say what `bash tools/check.sh` and `tools/MathQuizPreview.tscn` are for and how each is run.
- `docs/ARCHITECTURE.md`: the Autoloads table has rows for `Music` and `Transition` (written from `autoloads/Music.gd` and `autoloads/Transition.gd`), so all eight autoloads have one.
- This file: the doc-drift line in Known gaps counted seven autoloads and said `docs/ARCHITECTURE.md` named neither tool (its *Dev tools* section already did). It now says only what is still out of step: the README's `docs/` line and *Now*'s *Project setup* bullet. *Now*, *In progress*, *Next* and the masthead are untouched, as the contract asks; *Last updated* already read 2026-12-10.
- Checks: `bash tools/check.sh`: `check: PASS`, no `ERROR:` line (`[quiz] fuzz: 18000 questions checked, 0 bad`, `music: ok`, `cards: ok`, `lang: ok (548 translations, 22 patterns tried, 592 strings in the code all translated)`, `economy: ok`, `shop: ok`, `economy gate: ok`, `mechs: ok`, `boss: ok`, `final wave: WON after 134 s`), run twice (the first run's final wave: 112 s), the second time with every edit in place. `kit.py check .`: required 0, recommended 0, OK 37.
- Committed on the task branch; merging it and pushing stay the owner's. Next: unchanged.

### 2026-12-10 · project-kit 2.0.1: the state hook leaves worktrees alone

- The owner's word ("Yes, roll out 2.0.1"), from Augmentation (`C:\agent-toolbox`) with the toolbox's kit, before Wright's worker for *Docs in step with the game* starts. The game's code is untouched.
- Why: Wright's workers run in a worktree under `.claude/worktrees/`, where the Stop hook runs as this checkout's. 2.0.0's hook walked `.claude`, worktrees included, so a worker's fresh worktree made it ask at every stop, and the worker's one-line answer would have reached Wright in place of its report.
- The kit's files (`kit.py upgrade C:/HamsterFront --apply`): `.claude/hooks/state_sync.py` at 2.0.1 (a worktree's files never count as this checkout's source, and a session working inside one is never asked), the four skills' kit marks and the manifest's `kit`.
- Checks: `kit.py check C:/HamsterFront`: required 0, recommended 0, OK 37. Kit files only, so `bash tools/check.sh` was not re-run.
- Committed on `main` at the owner's word; the push is the owner's. Next: unchanged.

### 2026-12-10 · project-kit 2.0.0: *How work runs* in place of *Coordination*

- The owner's word to move HamsterFront to project-kit 2.0.0 (2026-12-09, then 2026-12-10 for the rules). Done from Augmentation (`C:\agent-toolbox`) with the toolbox's kit; the game's code is untouched.
- The kit's files (`kit.py upgrade C:/HamsterFront --apply`, after a clean dry run): both hooks at 2.0.0 (the guard now refuses any edit to the files that guard this project, and fails closed), `.claude/settings.json`'s hook entries through `${CLAUDE_PROJECT_DIR}` and without the SessionStart reminder, the kit mark in `start`, `verify`, `handoff` and `adr`, and the manifest's `kit` at 2.0.0.
- The rules: `AGENTS.md`'s *Coordination* is the kit's 2.0.0 *How work runs*. `CLAUDE.md`'s kit mark and Hooks list follow 2.0.0, in place of the 2026-12-08 entry's 1.6.0 wording (never committed), its Global plugins line names `project-kit:take-contract`, and `.handover/README.md` says the same. Wright's workers can take HamsterFront's contracts from here, and there is no long-lived Coordinator.
- Checks: `kit.py check C:/HamsterFront`: required 0, recommended 0, OK 37 (before: recommended 1, `rules.workflow`); `kit.py upgrade C:/HamsterFront`: 0 files left to write. Documentation and kit files only, so `bash tools/check.sh` was not re-run.
- Committed on `main` at the owner's word (2026-12-10: "can you make the commits?"), together with the 2026-12-08 entry's change, which this one builds on; the push is the owner's.
- Next: unchanged.

### 2026-12-08 · CLAUDE.md's Hooks list brought up to date

- The owner asked for it after the 1.6.0 alignment. `CLAUDE.md`'s Hooks section now follows the kit's 1.6.0 wording: the scripts are wired in `.claude/settings.json` (Claude Code) and `.agents/hooks.json` (Antigravity); `state_sync.py` runs at Stop and, in Claude Code, at SessionStart, and also reminds a session of a dispatched contract with no `taken`, `held` or `refused` line. Nothing else in `CLAUDE.md` changed (its kit mark and Global plugins section still read as before).
- Checks: `python -I /c/agent-toolbox/plugins/project-kit/kit/kit.py check C:/HamsterFront`: required 0, recommended 0, OK 39. Documentation only, so `bash tools/check.sh` was not re-run (it passed on 2026-12-07 on the same code).
- Not committed.
- Next: unchanged.

### 2026-12-07 · Aligned to project-kit 1.6.0

- The owner said "Yes, align" and approved every row of the plan (all rows, `personal: false`, no Superpowers). Nothing was deleted or overwritten; the game's code is untouched.
- Created (the kit never overwrites): `.handover/README.md`, `.agents/skills.json`, `.agents/hooks.json`.
- Edited: `.claude/project-kit.json` (`kit` 1.0.0 to 1.6.0, a `coordination` block with `hands: ["claude"]` and `personal: false`, `aligned` 2026-12-07; every other key as it was); `AGENTS.md` (a *Coordination* section before *Project rules*, nothing else); `.claude/hooks/guard_private.py` (1.0.0 to 1.1.0) and `.claude/hooks/state_sync.py` (1.0.0 to 1.3.0), the kit's copies (the old ones held only the older kit code, no project lines); `.claude/settings.json` (a SessionStart entry running `state_sync.py`; the permissions and the other two hooks as they were); the kit mark in the four skills (`start`, `verify`, `handoff`, `adr`, whose bodies already matched the kit).
- Left as they are: the manifest's `design: DESIGN.md` mapping (no such file; the check does not ask for one). `CLAUDE.md`'s Hooks list was left out of the approved rows and fixed the next day (see the 2026-12-08 entry).
- Checked by hand: the new guard blocks a read of a credentials file (exit 2) and passes a script; for an Antigravity-style call it answers `{"decision": "allow"}` or `deny`; `state_sync.py` is silent at SessionStart and asks for a state update at Stop when `.claude/` changed after this file (which is what the hook just did).
- Checks: `python -I /c/agent-toolbox/plugins/project-kit/kit/kit.py check C:/HamsterFront`: before, required to fix 6, recommended 6, OK 24; after, required 0, recommended 0, OK 39. The project's own check, after every edit: `bash tools/check.sh`: `check: PASS`, no `ERROR:` line (`music: ok (menu song loads and loops, 200 s)`, `cards: ok (37 cards ...)`, `lang: ok (548 translations, 22 patterns tried, 592 strings in the code all translated)`, `economy: ok`, `shop: ok`, `economy gate: ok`, `mechs: ok (... siege mode ...)`, `boss: ok (summon, spit, roll, phases, dizzy, death, victory, keep playing; crashes=1)`, `final wave: WON after 113 s`). The game's code did not change, so this is the same result as before the alignment.
- Committed on `main` as `0c32045` (the owner asked for it), not pushed. `bash tools/check.sh` was run once more on the final tree before the commit: `check: PASS`, no `ERROR:` line, `final wave: WON after 133 s`; `kit.py check`: required 0, recommended 0, OK 39.
- Next: unchanged (the owner reads the Lithuanian and plays a full run).

### 2026-11-07 · The Gouda moves to wave 20

- The owner: the normal waves were well balanced, but the Gouda came too early; it should be around wave 20. `GameManager.final_wave` is now 20 (the HUD reads `WAVE n/20`, the banners and the `FINAL WAVE` label follow it).
- Because a wave-20 multiplier is about 8x, two things were adjusted so the fight scales: the last wave is a lighter swarm than a normal wave of that number (60% of the packs, two Bruisers from wave 20, one at wave 10), and the Gouda's own hits (`_scale`) are capped at x2.2 so a roll cannot one-shot a mech or tower. Its health scales like the Bruiser's (2600 base x the wave's multiplier x0.75, about 16,000 at wave 20). The summon cap (70 rats) and the moves are unchanged.
- Tests: `--boss` now asserts that the final wave is 20 by default, that waves 5, 10 and 15 have no Gouda, and that wave 20 has exactly one with two Bruisers and a real swarm. A phase assertion in `--boss` was flaky (a stunned Gouda does not run its brain): the test now clears the stun; three runs in a row passed. New flag `--start-wave=N`; `bash tools/check.sh --waves=20 --start-wave=20 --final-wave=20 --kid --speed=4` played the real wave 20 with the bots, who have no cards there and lost in seconds (`final wave: the bots LOST at wave 20`), so it proves the engine copes with the wave and says nothing about balance.
- Docs: README, PRODUCT, `docs/ARCHITECTURE.md` (a new "The ending and the final boss" section; the boss was not described there before).
- Checks: the final full `bash tools/check.sh`: `check: PASS` (`lang: ok (548 translations ...)`, `mechs: ok (... siege mode ...)`, `boss: ok (summon, spit, roll, phases, dizzy, death, victory, keep playing; crashes=1)`, `final wave: WON after 123 s`). `python -I /c/agent-toolbox/plugins/project-kit/kit/kit.py check .`: OK 28. The Windows export was rebuilt (`builds/windows/HamsterFront.exe`, newer than every game file).
- Not done: nobody has played a twenty-wave run, so the Gouda's health, the final swarm and the run's length (about 30 to 40 minutes, a guess) are untested by a person.
- Next: the owner plays a full run and says if the Gouda is too tough or too soft at wave 20.

### 2026-11-05 · Owner feedback: the ending, siege tank, upgrades, jetpack, Lithuanian (in progress)

- The owner's feedback after playing: a Lithuanian version; the tank and the robot need buffs (maybe a StarCraft-style turret mode for the tank); the robot's ranged-plus-melee is great; the spider ball's sprint attack seems strong but it is fragile; the drone is good; the jetpack cooldown should be longer; Learning Mode should not trigger on upgrades; upgraded towers need their own look; the game needs an ending with the Great Horned Gouda as the final boss.
- Done and checked: see Now. New code: `scripts/enemies/brains/GoudaBrain.gd`, `scripts/art/GoudaArt.gd`, `autoloads/Lang.gd`, `scripts/core/lang/LangLt.gd` (stub), the `WeaponMount` hooks, `TankWeapon` siege mode, `TankVisual` stabilizers, the tower pennant and ring in `TowerBase`, the victory screen in `GameOverScreen`, `RatCorpses` "gouda" death, `WaveSpawner` final wave.
- Checks so far (not the full run): `bash tools/check.sh --waves=3 --speed=4 --spawn-all --chassis=tank,drone --mechs`: `check: PASS` (`mechs: ok (... siege mode ...)`, `tank siege deploys=4`). `bash tools/check.sh --waves=1 --speed=4 --boss`: `check: PASS`, `boss: ok (summon, spit, roll, phases, dizzy, death, victory, keep playing; crashes=1)`. `bash tools/check.sh --waves=3 --speed=4 --kid --final-wave=3`: `check: PASS`, `final wave: WON after 135 s (... summons 4, spits 5, rolls 3, crashes 3, phase 3)`. `tools/check.sh` now plays those two runs after the tank and drone run. The `--economy` gate check now asserts that upgrades ask no puzzle. The final full `bash tools/check.sh` (after everything in this entry): `check: PASS` (`music: ok`, `cards: ok`, `lang: ok (548 translations, 22 patterns tried, 592 strings in the code all translated)`, `economy: ok`, `shop: ok`, `economy gate: ok (Silo and tower upgrades asked no puzzle with Learning Mode on)`, `mechs: ok (... siege mode ...)`, `tank siege deploys=3`, `boss: ok (summon, spit, roll, phases, dizzy, death, victory, keep playing; crashes=1)`, `final wave: WON after 116 s (wave 3, boss log { "summons": 4, "spits": 3, "rolls": 2, "crashes": 2, "phase": 3 })`). `python -I /c/agent-toolbox/plugins/project-kit/kit/kit.py check .`: OK 28.
- Text that the code joined from fragments is now built whole with `%` slots so `Lang` can translate it: `"BUY %s"`, `"GOT: %s"`, `"A/D OR MOUSE   [E]/CLICK %s"` and `"%s  BUT: %s"` in `CardDraftUI`, `"TRY AGAIN! %s"` in `MathQuiz`, `"+%d WAVE BONUS (SILO FULL)"` in `MainArena`. Each needs a table entry once the Lithuanian lands. This change has not been through a full check yet.
- Looked at on screenshots (short windowed runs, audio off): towers at levels 1 to 3, the tank mobile, digging in and dug in, the Gouda walking, summoning, winding up a roll, dizzy, dying and bursting, the victory screen, and the Lithuanian letters in the font at three sizes.
- Lithuanian finished: a helper agent drafted 532 strings (glossary: žiurkėnas, žiurkė, Didysis Ambaras, sėklos, bokštas, banga, Gauda ...); 15 that start with a placeholder or end in dots were translated by hand. Fragments are now whole `%` strings. The `--lang` check (in the default `tools/check.sh` run, which then plays in Lithuanian with `Lang.track_missing`) found and led to fixes for: a map-prompt split at its key glyph (`[E] BUILD GATLING 30`), typed-out barks re-translated by piece (`PixelArt.draw_text_raw`), the flickering vending sign, glyph-prefixed buttons on the game-over screen, and a controls page that overflowed in Lithuanian (its right column tightens its gaps).
- Not done: nobody has played the siege tank, the Gouda fight or the new numbers; the owner has not read the Lithuanian. Committed on `main` as `a19c852` (not pushed).
- Open: the owner to read the Lithuanian and accept ADR-0005; the Gouda's HP and the final wave's length (10 waves) are first guesses.
- Next: see Next item 0.

### 2026-11-05 · The menu song (ADR-0004)

- The owner asked for `Syncopated Riff.mp3` (from their Downloads folder) as the menu song, and for the build to be updated. The rules say a file-based asset needs an ADR first, so [ADR-0004](adr/0004-menu-song-is-a-recorded-file.md) was written, as Proposed: one narrow exception to ADR-0001 (the song only), with the synthesized title theme as the fallback. [ADR-0001](adr/0001-godot-4-and-procedural-assets.md) gained an "Amended" note, and `AGENTS.md`, `README.md`, `PRODUCT.md` and `docs/ARCHITECTURE.md` no longer say "no audio files" without the exception.
- The file: 4.67 MB, 200 s, ID3 title "Syncopated Riff", artist "flyhi420", written by an ffmpeg tool, no licence or source in the tags. Copied to `assets/music/syncopated-riff.mp3` (`*.mp3 binary` in `.gitattributes`). Its source and licence are not known to the project: **open, for the owner**.
- `Music` (`autoloads/Music.gd`): `Music.load_title_song()` loads it and sets it to loop (the `.import` files are gitignored, so the loop flag is set in code). The "title" track is the song; the synthesized title theme is only made when the song is missing. `Music._process` no longer waits for the synthesis thread for the song (`_ready_flag` is gone): a track that isn't ready yet is waited for, not skipped.
- Checks: `--music` in `tools/SmokeTest.gd` (in the default `tools/check.sh` run) asserts that the song loads as an MP3, loops and is 20 to 600 s long; `Music` skips audio when headless, so nothing else would notice. Mutation test: a song that doesn't loop gave `ERROR: music: the menu song does not loop`, and with the mp3 and its `.import` file removed it gave `ERROR: music: the menu song did not load`; restored. (The first try at the second mutation passed, because the stale `.import` kept the song alive; the check message also printed "ok" next to an error, so it now prints "ok" only when nothing failed.)
- Heard, in two short windowed runs (a window opened and played the song): it was playing 0.16 s after the title screen opened (the synthesized tracks were ready at 0.7 s). Measured on the Master bus at five places across the song, at the game's music volume: average -27.7 dBFS (peaks up to -3.5) against -29.4 dBFS for the battle track, about 2 dB louder. No trim was added. Nobody has listened for the loop point.
- Build: the Windows export was built with `godot --headless --path . --export-release "Windows" builds/windows/HamsterFront.exe` (115 MB; `builds/` is gitignored). The exe holds the song (`syncopated-riff.mp3-<hash>.mp3str` and its import remap) and ran for 7 seconds without exiting. Nobody has played the build.
- Checks: `python -I /c/agent-toolbox/plugins/project-kit/kit/kit.py check .`: OK 28. `bash tools/check.sh`: `check: PASS` (quiz fuzz 18000 questions 0 bad; `music: ok (menu song loads and loops, 200 s)`, `cards: ok`, `economy: ok`, `shop: ok`, `economy gate: ok`, `lob-free` landed, `stuck: cases=154 wedged=0`, `vending machine: cards bought=14 seeds spent=250`; then the tank and drone run with `mechs: ok`, `cards bought=6 seeds spent=125`).
- Committed locally on `main` in `a19c852`, together with the work of 2026-11-05 to 2026-11-07 (the owner said "Commit"). Not pushed: pushing publishes the 4.7 MB song, whose source and licence are still not known (ADR-0004 stays Proposed).
- Open: the song's source and licence (ADR-0004 stays Proposed until then); a listen for loudness and the loop point; Linux and macOS exports not built.
- Next: the handbook, then the Workshop's ADR. A play session by a person first.

### 2026-11-05 · Cards cost seeds (ADR-0002 item 5)

- The owner was asked how seeds should buy mech upgrades (one free card and the rest for seeds, every card for seeds, or a separate shop). Their reply: "You have to do learning thing to get that free card ;)". I read it as keeping the free card behind its Learning Mode puzzle and building the first option, with a puzzle on every card. This is recorded in Decisions as "to confirm".
- Rule: each pilot's first card at the vending machine is free; the rest of their hand costs seeds from the Silo's one shared store. `CardDB.price(card)`: 10, 20 or 35 by the card's arrows (`PRICE_BY_POWER`), cursed cards 5, 10 or 20 (`PRICE_CURSED`). `GameManager.buy_card(price)` pays and counts (`card_purchases`, `card_seeds_spent`).
- `CardDraftUI` (`scripts/ui/CardDraftUI.gd`): a price chip (seed and number) in each card's header once the free card is taken, greyed with a red chip when out of reach; TAKEN and BOUGHT stamps; the Silo's seed count top left with a "-20" floating off it; a DONE button on the name row (key hint, clickable); "NEED 35 SEEDS" in red when refused; the title reads "PICK ONE FREE CARD", then "SPEND SEEDS ON MORE?". The cursor skips cards already taken. A pilot is done on back or DONE, when everything is taken, or when nothing left is affordable (checked every frame, since the partner may spend the seeds). The draft ends when every pilot is done. A pilot's cards fan into their HUD corner at the end.
- Learning Mode: every card asks one puzzle. A bought card is paid when chosen (so the partner cannot spend the same seeds while a puzzle is open) and applied when the puzzle is solved; the quiz line reads "BUY <card>".
- Tests: `--shop` in `tools/SmokeTest.gd` (in the default `tools/check.sh` run) asserts the price table (more arrows cost more, cursed is cheaper, every card priced), `buy_card`, the free first card, a paid second card, a card taken twice, two pilots on one store, a refused card with its message, pilots finishing on their own (and not finishing while something is affordable), and, with a stand-in quiz, one puzzle per card with payment at choosing and application at solving. Mutation test: prices of 0, no charge, no auto-finish and a wrong puzzle line each failed with their own `ERROR: shop:` lines; restored.
- Bots now buy in every draft; the summary prints `vending machine: cards bought=N seeds spent=N`. A 3-wave bot run with `--learning=2` asked 13 puzzles for 6 free picks and 7 purchases and did not hang.
- Looked at on screenshots from four short windowed runs (two pilots, then one: before the free pick, after it, after a purchase and after a refusal). The DONE button first sat under the hand, over the HUD bar, so it moved to the name row.
- Checks: `bash tools/check.sh`: `check: PASS` (quiz fuzz 18000 questions 0 bad; `cards: ok`, `economy: ok`, `shop: ok`, `economy gate: ok`, `lob-free` landed, `stuck: cases=154 wedged=0`, `vending machine: cards bought=13 seeds spent=235`; then the tank and drone run with `mechs: ok`, `cards bought=5 seeds spent=90`).
- Open: the prices are a first pass and no person has played them (see Known gaps); the free card and the prices need a child's eye. Paid cards were not played through the real quiz screen by a person.
- Committed on `main`, pushed to GitHub (3543aca on `origin/main`).
- Next: the handbook, then the Workshop's ADR. A play session by a person first would tell more than another round of tests.

### 2026-11-05 · The tank and the drone (ADR-0003, steps three to five)

- Roster (`scripts/mech/Chassis.gd`): HOWITZER-9 (`tank`: 200 HP, slow, 90 seeds in the cheeks, 12% slowdown when full) and WHIRLYBIRD-Z (`drone`: 90 HP, fast, 30 seeds, 55% slowdown, flies). The spider ball now follows the confirmed table too: 25% slowdown and `heat_weight` 0.8, so its wheel heats up to 80% faster with full cheeks. The tank and drone are marked `workshop` but, with no Workshop yet, all four are selectable.
- Art: `TankArt` (animated treads, a gold biscuit-tin hull with a red lid and a cookie label, a hatch the pilot peeks out of, a turret dome, a barrel with a muzzle brake) and `DroneArt` (a glass pod, a rotor frame, spinning rotor frames, skids). `MechIconArt` composes title-screen portraits of all four from the real parts; each title slot now shows the chosen mech. The first assembled mock-up needed two fixes (pod glass too milky, rotors too faint) and the tank had to grow, because the pilot's head is as wide as the old hull.
- Behavior: the tank's shell lobs onto the best rat in the aim cone (min 36, max 190 px, else 95 px along the aim), and Stomp (radius 46, stun 1.1 s, 3 s cooldown) shakes everything around it. The drone tosses `seed_bomb` shots (a new lob kind) and blows a Rotor Gust (cone, shove 420, stun 0.7 s, 2.2 s cooldown). Hover is a visual lift (`MechVisual.hover_height()`); the drone's collision mask leaves out cliffs and towers, `TowerBase._clear_mechs` skips flyers, and the jetpack card has `not_chassis: ["drone"]`.
- Both weapons' landing code is static and captures only a `WeakRef` and a script constant (the lesson from the mortar bug).
- Bots and tests: `--chassis=a,b` picks the pilots' mechs; `--mechs` asserts the weight order, flight, hover sag, jetpack filter, heat weight, and that stomp, gust, shell and seed bomb each hurt a rat. Mutation test: a tank that carries weight worse than the robot and a drone that does not fly produced 3 `ERROR: mechs:` lines; restored. `tools/check.sh` now plays a second run as the tank and the drone (about 3m45s in total).
- Two bugs on the way: weapon variables derived from the untyped `mech` need explicit types (the project treats an inferred Variant as an error), and a stomp or gust called in the frame a rat spawns misses it, because the arena's spatial index only learns of it a frame later.
- Re-ran the pixel comparison of the original two mechs against the baseline from before the roster work: 0 differing pixels in all 12 images, even with the shared hover hook, shadow change and the new weight rules.
- Checks: `bash tools/check.sh`: `check: PASS` (`cards: ok`, `economy: ok`, `economy gate: ok`, `lob-free` landed, `stuck: cases=154 wedged=0`, then the tank and drone run with `mechs: ok`).
- Committed on `main`, pushed to GitHub (3543aca on `origin/main`).
- Next: cards that build and upgrade the mech.

### 2026-11-05 · Picture-first cards

- The owner: kids do not get "20% more", so cards must be illustration-driven. The card art used to be one small icon per kind (wrench, tower, hearts, cheese), with everything else in the name and wrapped sentences.
- New `CardFaces` (`scripts/core/CardFaces.gd`): per card a short name (13 characters at most), a picture, 1 to 3 arrows, and on cursed cards a bad picture and bad arrows. `CardArt` (`scripts/art/CardArt.gd`) paints the 39 pictures, 16x16 each, from shared parts (hearts, rats, seeds, flames, bolts, hamster faces). They were rendered to a contact sheet headlessly and 8 weak ones redrawn (pierce, chain, brothers, leak, invert, radiator, sneeze, weight_down).
- `CardDraftUI`: the picture is the card (3x, or 4x for one pilot), then the short name, arrows with dim ghosts for the ones not earned, and a pip per copy you can own. Cursed cards stack the good over the bad. The grown-up sentence sits small and grey under the hand (below the prompt when there is one hand). The pause menu and game-over screen show strips of the same pictures with repeat counts.
- `PRODUCT.md` gains principle 4, "pictures before words" (proposed). ADR-0003 is now Accepted: the owner confirmed the tank and drone roles.
- The owner also asked for a handbook (encyclopedia) of rats, mechs, towers and cards. Added to the roadmap as item 7; discovery tracking needs the save file.
- Checks:
  - `tools/SmokeTest.gd --cards` asserts every card has a face, a short name of 13 characters or fewer, a real picture, 1 to 3 arrows, and a bad picture on cursed cards. Mutation test: a 18-character name and a misspelled picture name gave 2 `ERROR: cards:` lines; restored.
  - `bash tools/check.sh`: `check: PASS` (`cards: ok (37 ...)`, quiz fuzz 18000 questions 0 bad, `economy: ok`, `economy gate: ok`, `lob-free` landed, `stuck: cases=154 wedged=0 embedded_frames=0`).
  - Looked at on screenshots from short windowed runs: the real draft screen for two pilots and for one, the pause menu and the game-over screen.
- Committed on `main` together with the mech roster work below, pushed to GitHub.
- Next: the tank and the drone.

### 2026-11-05 · Mechs become a data roster (ADR-0003, step one)

- New `scripts/mech/Chassis.gd`: the roster (name, blurb, base stats, weapon hardpoint, shadow, unlock source) plus `apply()`, which puts a chassis's own scripts on a mech. `GameManager.player_chassis` (one id per pilot) replaces `p1_chassis`.
- `MechVisual` and `WeaponMount` are now shared bases with overridable hooks. BRAWLER-01 and WHEELER-X moved, function by function and verbatim, into `scripts/mech/chassis/{Brawler,Wheeler}{Visual,Weapon}.gd`. No `if chassis ==` is left outside `Chassis.gd`. `MechPlayer`'s hard-coded stats, names, hardpoint offsets, vent position, sprint trail and shadow now come from the roster.
- Title screen: each joined pilot picks their own mech with left and right (before, only a lone pilot could), with the name and blurb read from the roster.
- Proved behavior-preserving: a deterministic capture (fixed frame rate, random and real-time layers hidden, two runs of the baseline identical) of both mechs in 6 states before and after the change gave 0 differing pixels in all 12 images. The bots drove both mechs through 5 waves with no engine errors.
- Caught on the way: `visual` had to be typed `MechVisual` (not `Node2D`) for `visual.vent_offset()` to parse, and the builder script missed one dedent in `BrawlerWeapon.gd`. The check caught both at once.
- ADR-0003 records the roster architecture and proposes the tank (HOWITZER-9: artillery, stomp, barely slowed by weight) and the drone (WHIRLYBIRD-Z: flies over cliffs, seed bombs, rotor gust, slowed most by weight) for the owner to confirm.
- Checks: `bash tools/check.sh`: `check: PASS` (quiz fuzz 18000 questions 0 bad, `economy: ok`, `economy gate: ok`, `lob-free` landed, `stuck: cases=154 wedged=0 embedded_frames=0`).
- Committed on `main` together with the picture cards above, pushed to GitHub.
- Next: the tank and the drone.

### 2026-11-05 · Merged the puzzles and mech-stuck branches

- Merged `claude/magical-satoshi-a50127` (`ecfe698`, mech wedged inside a freshly built tower, with a `--stuck` regression) and `claude/visual-puzzles-6c3027`. The puzzles work had been left uncommitted in its worktree, so it was committed on its branch first (`130ffb8`). The conflicts were additive (`tools/SmokeTest.gd`, `tools/check.sh`, `docs/ARCHITECTURE.md`): both sides' flags and text were kept.
- The puzzles branch adds picture types (pattern, odd, same/shadow, bigger, order, mirror, piece, scale, chain), a validator that recomputes each answer from its picture, picture hints, and a fuzz that `tools/check.sh` runs. Its report mentioned a handover file that does not exist; the diff and the checks were reviewed instead.
- Gap found: the bots never reach a tower-upgrade puzzle in a normal run (the 6 puzzles asked in 3 waves were all card picks), so the `_solve_gate` refactor and the Silo upgrade puzzle were untested with Learning Mode on. Added the `--economy` gate check: with Learning Mode on, upgrading the Silo and a tower must each ask exactly one puzzle, and the tree must be unpaused afterwards.
- Checked on screenshots in a short windowed run of `MathQuizPreview`: pattern, odd one out, mirror, balance scale, jigsaw piece and the wrong-answer hint state.
- Checks:
  - `bash tools/check.sh`: `check: PASS` (quiz validator 0 of 11 corruptions slipped through, fuzz 18000 questions 0 bad, `economy: ok`, `economy gate: ok`, `lob-free` landed, `stuck: cases=154 wedged=0`, `banked_total=260`).
  - Learning Mode on, `--waves=3 --learning=1` and `--learning=3` with `--economy`: `check: PASS`, 6 puzzles asked and solved each time.
  - Mutation test: with `_solve_gate` made to skip the puzzle, the gate check reported 2 `ERROR: economy:` lines ("should ask exactly one puzzle (asked 0, then 0)"); restored.
- Committed on `main`; pushed to GitHub on 2026-11-05.
- Next: make the chassis data-driven, then add the tank and drone.

### 2026-11-05 · Silo and seed economy (ADR-0002)

- `GameManager`: `silo_level`, `silo_capacity`, `store_space()`, `store_fill()`, a capped `add_seeds` that returns how many fit, `silo_upgrade_cost()` and `upgrade_silo()`. A new run starts at level 1 with 150 capacity.
- `MechPlayer`: banking goes through `_bank_seeds`, which moves only what fits; a full store shows "SILO FULL" and leaves the seeds in the cheeks. Prompts near the Silo: bank, upgrade, or "SILO FULL! UPGRADE n".
- `MainArena`: `try_upgrade_silo`, plus `_solve_gate`, the Learning Mode puzzle gate pulled out of `try_upgrade` so towers and the Silo share it. The wave bonus is clamped to the store.
- Art: the bucket is gone. `MiscArt.silo(level)` paints a corrugated steel silo that stands taller at each level (yellow rim at 2, chimney at 3, gold roof with a sunflower weathervane at 4). `Silo.gd` fills its window live, draws rat damage (bites, cracks, a leaking hole) and the UPGRADE tag. The title screen shows the level-1 silo with a filling window. HUD shows `seeds/capacity` with a fill bar, red when full.
- Flavor text: the rats' "Bucket-bucket" barks now say "Silo-silo". `tools/ArtPreview.gd` lists `silo_1` to `silo_4`.
- Docs: README, `docs/ARCHITECTURE.md` (new Economy section), ADR-0002.
- Checked on rendered screenshots, in short windowed runs (headless can't draw): all four levels, half, full and empty window, the damaged silo, the HUD readout in three states, the UPGRADE tag, and the title screen.
- Checks:
  - `tools/SmokeTest.gd --economy` asserts the cap, capped banking, each upgrade and the top-level refusal. Mutation test: with the cap removed it reported 2 `ERROR: economy:` lines (`add_seeds` returned 30 instead of 10), then passed again once restored.
  - `bash tools/check.sh`: `check: PASS` (`economy: ok`, `lob-free` landed, kills=204, silo 1449/1500, `banked_total=290`).
- Found along the way: the pilots spawn 53.8 px from the Silo's center, just outside the 52 px use range, so the UPGRADE tag and prompts appear only once a pilot steps closer. That matches banking and is left as is.
- Committed on `main`; pushed to GitHub on 2026-11-05.
- Next: merge the two side branches (see In progress).

### 2026-11-02 · Renamed to HamsterFront

- The old name is gone from `project.godot` (name and header, so the window title too), `README.md`, `PRODUCT.md`, `AGENTS.md`, `.claude/project-kit.json`, the three export presets (product name, file description, company) and `tools/ArtPreview.gd`. The export paths and bundle id already said HamsterFront.
- Title screen (`scripts/ui/TitleScreen.gd`): the per-letter logo now spells HAMSTERFRONT and the small "DEFENCE OF" line above it is removed. "MECH-POUCH PROTOCOL" stays as the subtitle. Checked on a rendered screenshot: it fits and the shine and drop-in still work.
- Done before any save file exists, because Godot derives the `user://` folder from the project name and the Workshop will write there.
- Checks: `bash tools/check.sh`: `check: PASS` (kills=204, silo 1352/1500). `kit.py check`: 28 OK, 0 to fix.
- Committed on `main`; pushed to GitHub on 2026-11-05.

### 2026-11-02 · Freed-lambda error fixed

- Cause: `MortarBrain._fire` captured the tower node in the shell's landing lambda. When rats destroyed the tower while the shell was in flight, Godot logged `ERROR: Lambda capture at index 3 was freed` on the call (`ShotManager.gd:109`). Play was unaffected, since `_land` already coped with a null owner, but `tools/check.sh` failed on the log line.
- Fix: the lambda captures a `WeakRef` of the tower instead (`scripts/towers/brains/MortarBrain.gd`).
- Regression: `tools/SmokeTest.gd --lob-free` builds a mortar, fires it at a rat and destroys the tower mid-flight. It is in `tools/check.sh`'s default arguments, and `docs/ARCHITECTURE.md` lists the flag.
- Checks:
  - Regression on the unfixed code: `ERROR: Lambda capture at index 3 was freed` at `ShotManager.gd:109`, 2 runs of 2.
  - A first version of the fix failed to parse (`weakref()` returns a Variant, and the project treats that as an error). The check caught it, and the fix was retyped as `WeakRef`.
  - Regression on the fix: clean, 3 runs of 3 (`--waves=1`).
  - `bash tools/check.sh`: `check: PASS` (kills=204, silo 1342/1500, `lob-free: mortar shell landed after its tower was destroyed`).
- Committed on `main`; pushed to GitHub on 2026-11-05.
- Next: Silo and economy per ADR-0002.

### 2026-11-02 · Owner's design brief turned into a roadmap

- The owner's feedback (mech roster, seed economy, Silo, simpler cards, Workshop, visual puzzles, two pads) was checked against the code. The roadmap is under In progress.
- Decided with the owner: HP plus a seed store ([ADR-0002](adr/0002-silo-hp-and-seed-store.md)), tank and drone unlocked in the Workshop, and economy first with the visual puzzles in parallel.
- Findings that shaped the plan: the Silo's pile is its HP today and banked seeds are a separate counter; the chassis names are hard-coded in about 115 places; nothing is saved between runs.
- The `visual-puzzles` session was meant to run in its own worktree but did not start: the owner has to trust the repository in Claude Desktop first. Visual puzzles are still to do.

### 2026-11-02 · Cloned from GitHub and aligned to project-kit 1.0.0

- Cloned `TheWeaver-Alt/HamsterFront` on `main` (`bf847bc`) into `C:\HamsterFront`. GitHub's default branch was `claude/vibrant-mayer-30ahpn` (2 commits, unrelated history). With the owner's OK it is now `main`, and the old branch is kept.
- Aligned to project-kit 1.0.0, with every row approved by the owner. Created `AGENTS.md`, `CLAUDE.md`, `PRODUCT.md` (filled from the README), this file, and `docs/adr/` (index, template, and ADR-0001 recorded from the code as built). Created `.claude/` with the manifest, settings, guard and state hooks, and the `/start`, `/verify`, `/handoff` and `/adr` skills. Appended the secrets block to `.gitignore`. `README.md` and `docs/ARCHITECTURE.md` are untouched. No exceptions.
- Added `tools/check.sh`: import, then the smoke test. It fails on any `ERROR:` line or a missing `[smoke] DONE`, because the smoke test itself always exits 0. Its three failure paths were checked with fake Godot binaries. Added `.gitattributes` (`*.sh text eol=lf`), because `core.autocrlf=true` would otherwise check the script out with CRLF.
- Godot 4.7.2's import wrote 60 `.gd.uid` files. They are kept for git.
- Checks:
  - Baseline smoke, before any change: `[smoke] DONE phase=wave wave=6 max_wave=6 kills=203 silo=1500/1500 … towers=9`, with `ERROR: Lambda capture at index 3 was freed` at `ShotManager.gd:109`, which `tools/check.sh` would fail.
  - `bash tools/check.sh`, twice after the scaffold: `check: PASS` (kills=205, silo 1500/1500; kills=207, silo 1465/1500).
  - `kit.py check`: 3 OK with 8 required and 4 recommended missing before, 28 OK and 0 to fix after.
- Committed as `9b8a1e5`; pushed to GitHub on 2026-11-05.
- Next: fix the freed-lambda error in `ShotManager`.
