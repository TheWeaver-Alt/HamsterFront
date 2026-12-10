# HamsterFront

A 2D top-down action tower defense roguelite for 1–2 players (local co-op), built in **Godot 4.3+** with GDScript.

At the centre of the Backyard sits **The Great Silo**, a corrugated steel grain silo full of premium striped sunflower seeds. The **Under-Scurriers**, a glowing-eyed ratfolk cult, tunnel up from beneath the patio to steal the hoard for **The Great Horned Gouda**. Two hamsters climb into scrap-built mechs to stop them.

Nearly everything you see and hear is generated at runtime: the pixel art is painted in code, the 3x5 pixel font is a bitmap built in code, every 8-bit sound is synthesized, and so is the in-game music. The one exception is the title screen's song, a recorded file (`assets/music/syncopated-riff.mp3`, [ADR-0004](docs/adr/0004-menu-song-is-a-recorded-file.md)). The repo contains no other image or audio files.

## Running it

1. Install [Godot 4.3](https://godotengine.org/download) or newer (standard build, not .NET).
2. Open the editor, choose **Import**, and select this folder's `project.godot`.
3. Press **F5**.

The first import builds Godot's class cache. If you run from the command line without opening the editor first, import once:

```bash
godot --headless --path . --editor --quit
```

```bash
godot --path .
```

## How to play

- The Backyard is a ¾-view garden with height. **Plateaus** with cliff faces separate **three canyon lanes**. Rats crawl out of burrows on the west side and funnel down the lanes to the Silo on the patio courtyard. Later waves open burrows in the courtyard itself. Rats gnaw the Silo's walls, and if its structure gives out the run is over.
- Most tower pads are up on the plateaus, where forks can't reach them but snipers, gas and thrown rats still can. Towers on high ground get **+15% range**. Mechs reach the plateaus by **ramps and stairs**, or with the **Soda-Bottle Jetpack** card: sprint into a cliff (or press jump) to rocket up or down it. The bottle needs 4 seconds to recharge (a little fizz bar under your feet fills up).
- Dead rats drop seeds. Your mech **vacuums them into the pilot's cheek pouch**. The fuller the pouch, the bigger the hamster's head and the slower the mech (up to -40%).
- Spend a full pouch in one of three ways:
  - **Bank** it at the Silo. Banked seeds fill the Silo's store, and the window on its front shows how full it is. Seeds are the currency for everything you build and upgrade. When the store is full, banking stops and the rest stays in your cheeks, so spend seeds or upgrade the Silo.
  - **Cram** it into a tower to start a 10-second **Sugar Rush Overdrive**: double fire rate, +50% damage and a repair.
  - **Spit** it as an emergency shrapnel blast that clears the screen. The seeds are lost.
- **Sprinting** heats the mech's internal exercise wheel. Above 80% it redlines. At 100% the hamster trips and spins out of control for 1.5 seconds. **Vent** steam to dump the heat. Venting also scalds nearby rats.
- **Build towers** on the wooden pads, and **upgrade** them up to level 3.
- **Upgrade the Silo** by standing next to it and pressing build (Y on a gamepad). Each level raises the store's capacity (150, 250, 400, then 600 seeds) and the silo stands taller.
- After each wave, time freezes and a **vending machine** drops from the sky. Each player picks 1 of 3 upgrade cards. Cards are pictures: a big drawing of what the card does, a short name, and one to three arrows for how strong it is, with no percentages to read. Cursed cards show the good thing over the bad thing, each with its own arrows. A small grey line under your hand spells it out for a grown-up.
- **Your first card is free; the others cost seeds.** Once you have taken your free card, the other two in your hand stay on the machine with a price in the corner (10, 20 or 35 seeds: more arrows, dearer). You buy them from the Silo's seeds, which both players share, so it is a choice between a card and a tower. The Silo's seed count shows in the corner and a "-20" floats off it when you pay. Cards you cannot afford are greyed out. Press back (or click DONE) when you have had enough, or the machine moves on when nothing left in your hand is affordable. With Learning Mode on, every card, free or bought, asks one puzzle.

### Learning Mode (for young pilots)

Each player can turn on **Learning Mode** on the title screen (up/down on their slot):

| Level | For | Puzzles |
|---|---|---|
| Counting | ages 4–6 | count objects, which group has more, what number comes next, add within 5 |
| Maths to 10 | age 6 | add and take away within 10 with pictures, missing number, doubles |
| Maths to 20 | ages 7–8 | add and take away within 20, missing addend, counting in 2s and 5s, patterns |

About half the puzzles at every level are pictures with hardly any words: continue a pattern, odd one out, find the same shape or its shadow, biggest and smallest, which size fits the gap, mirror a picture, fit a jigsaw piece, which side of a balance is heavier. With Learning Mode on, that player's **card picks activate by solving a puzzle** (upgrading towers and the Silo never asks one). Time freezes while they think, and there are big numbers, pictures to count and three answer bubbles. A wrong answer only brings a gentle "try again" and a picture hint (counting along, a flashing frame, a guide line), and the wrong bubble fades so the choices shrink. Correct answers earn **math stars** and +5 seeds. Learning Mode is set per player, so a parent and child can play co-op with it on for just one of them.

**KID MODE** (P1 toggles it on the title screen with the vent button) gives a tougher Silo, slower and weaker rats, and more starting seeds.

### Languages

The game is played in **English or Lithuanian** (lietuviškai). Press **L** on the title screen (or **X** on a gamepad, or click the chip at the top right) to switch; the choice is remembered in `user://settings.cfg`, and on a first run the game follows the computer's language. Everything on screen is translated: menus, cards, maths prompts, the characters' lines. The pixel font has the nine Lithuanian letters (Ą Č Ę Ė Į Š Ų Ū Ž). The Lithuanian was drafted by an AI and has not yet been read by a Lithuanian speaker, so expect odd phrases ([ADR-0005](docs/adr/0005-lithuanian-and-the-language-switch.md)).

### Controls

| Action | Keyboard + Mouse (P1) | Keyboard, right side (P2) | Gamepad |
|---|---|---|---|
| Move | WASD | Arrow keys | Left stick / D-pad |
| Aim | Mouse | Auto-aim | Right stick (auto-aim when idle) |
| Fire | Left mouse | `/` or Numpad 0 | RT |
| Alt (Fist / Dash) | Right mouse or V | `.` | LT |
| Jetpack jump (with the card) | Space | `,` | L3 |
| Sprint | Shift | `'` or Numpad Enter | LB |
| Bank / Cram | E | `;` | A |
| Build / Upgrade | F | L | Y |
| Cycle tower | Tab, mouse wheel, 1–5 | K | RB |
| Spit blast | Q | `[` | B |
| Vent steam | R | `]` | X |
| Ready up (skip build timer) | G or Enter | `\` | Back / Select |
| Pause | Esc / P | Esc | Start |

On the title screen, every device presses its confirm button (E / Enter / A) to join. P1 presses confirm again to start. Each pilot picks their own mech with left/right on their slot, and the slot shows a picture of it.

## The cast

**Mechs**
- **BRAWLER-01, "The Tin-Can Titan"**: an espresso machine held together with duct tape. Fires a short-range Sawdust Shotgun. Its alt attack is a hydraulic Cardboard-Tube Fist punch.
- **WHEELER-X, "The Turbo Ball"**: a glass hamster ball on spider legs. Fires dual piercing Toothpick Railguns. Sprinting leaves burning rubber trails, and its alt attack is a Burnout Dash.
- **HOWITZER-9, "The Biscuit Tin"**: a gold biscuit-tin tank on treads. Its shell is lobbed onto the nearest rat in your aim, and its alt attack is **Siege Mode**, a toggle: the tank digs in (about a second, nothing fires and it cannot walk), the ground shakes and stuns everything beside it, and from then on it takes 40% less damage and its shells reach much farther (340 against 200), hit about twice as hard and splash wider, but come slower. A reticle shows where the next shell will fall. Press alt again to pack up and roll. It carries the most seeds (90 in the cheeks) and is barely slowed by them, and it is the toughest mech.
- **WHIRLYBIRD-Z, "The Whirly-Gig"**: a hamster in a glass pod under two rotors. It flies, so cliffs and towers do not stop it (and it never needs the jetpack card). It drops seed bombs ahead of itself, and its alt attack is a Rotor Gust that blows rats back. It carries the fewest seeds (30), is slowed the most by them, and sags lower the fuller its cheeks are.

Every mech carries the weight of a full cheek pouch differently: the tank loses 12% of its speed, WHEELER-X 25% (and its wheel heats up to 80% faster), BRAWLER-01 40% and WHIRLYBIRD-Z 55%.

**Under-Scurriers**
- **Clan-Squeakers**: swarm fodder armed with bent forks. They arrive in packs and trip over each other's tails.
- **Warp-Gouda Jezzails**: a two-rat sniper team that shows a long green laser sight before it fires.
- **Plague-Stink Monks**: leave toxic gas clouds that corrode tower armour.
- **Doom-Roombas**: spiked robot vacuums that bounce off walls and run over their own side.
- **Rat-Ogre Bruiser**: a mini-boss that throws Clan-Squeakers at you.
- **The Great Horned Gouda**: the rats' god, a horned wheel of waxed cheese, and the final boss. It comes on the last wave (wave 20) with two Bruisers and a swarm. It calls Clan-Squeakers (and later a sniper and a monk) out of its holes, lobs mold flasks that leave stinking green clouds, and charges in a straight line along a red lane that shows where it will go. If it slams into a wall it is dizzy for a few seconds and takes extra damage. It gets angrier at two thirds and one third of its health. Beating it wins the game.

**Towers**: Sunflower Gatling, Water-Bottle Laser, Cedar-Shaving Mortar, Exercise-Wheel Tesla Coil and Cardboard Decoy Hamster.

**Cards**: Mech Mods, Tower Blueprints & Mutations, Co-op Synergies (*Jumper Cables*, *Blood Brothers*, …) and cursed **Warp-Cheese Corruptions** (*Eat the Forbidden Brie*, …).

## Project layout

```
autoloads/   Lang (languages), PixelArt, Sfx, Music, GameManager, CardDB, JuiceManager, Transition (scene wipe)
assets/      music/ (the title song, the only file asset)
scenes/      TitleScreen, MainArena, MechPlayer, RatEnemy, TowerBase
scripts/     arena/ core/ systems/ mech/ enemies/ towers/ ui/ art/
shaders/     hit_flash.gdshader
tools/       check.sh (the check), SmokeTest (bot-driven automated playtest), MathQuizPreview (Learning Mode puzzles), ArtPreview
docs/        ARCHITECTURE.md
```

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for how the systems fit together.

### Automated playtest

```bash
godot --headless --path . res://tools/SmokeTest.tscn -- --waves=5 --speed=4 --spawn-all
```

This runs two bot pilots through several waves. They build towers, bank and cram seeds, overheat their wheels and draft cards, and the run ends with a printed summary.

### The check

```bash
bash tools/check.sh
```

`tools/check.sh` is the project's check: run it from the repository root before calling a change done. It finds Godot 4 itself (a `godot` or `godot4` on the path, a `Godot_v4*` binary on the path, or the file the `GODOT` environment variable names) and then:

1. imports the project headless;
2. fuzzes the Learning Mode questions (`tools/MathQuizPreview.tscn`, below);
3. runs the bot playtest above: five waves with every regression check switched on, then again as the tank and the drone, against the final boss, and through a whole short game that ends at the Great Horned Gouda.

It fails on any `ERROR:` line and prints `check: PASS` when everything is green. Given arguments (`bash tools/check.sh --waves=3 --speed=4 --spawn-all`), it still imports and fuzzes, then runs the bot playtest once with those options. [Dev tools](docs/ARCHITECTURE.md#dev-tools-tools) in the architecture notes describes the bot playtest and its options.

### Learning Mode question preview

```bash
godot --path . res://tools/MathQuizPreview.tscn
```

`tools/MathQuizPreview.tscn` is the dev tool for Learning Mode's puzzles. It shows the quiz screen with fake pilots across the levels and question types and saves screenshots to `screenshots/quiz_*.png`, tests the question validator and fuzzes it over every type, then runs a button-mashing bot that must finish every type at every level, and quits. It opens a window (not `--headless`) because it takes screenshots. Options after `--`: `--only=odd,mirror` screenshots just those types, `--no-shots` skips the screenshots, `--no-mash` skips the bot. `bash tools/check.sh` runs it headless with `--no-shots --no-mash`, so the check covers only the validator and the fuzz.
