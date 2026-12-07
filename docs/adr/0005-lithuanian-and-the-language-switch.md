# ADR-0005: Lithuanian, translated where text is drawn; one settings file

**Status:** Proposed (the owner asked for a Lithuanian version on 2026-11-05; moves to Accepted when the owner has read the translation and agrees to the settings file)
**Date:** 2026-11-05
**Deciders:** owner

## Context

On 2026-11-05 the owner, giving feedback after playing, said "we need version in lithuanian language". The game's text is English, written straight into the code (about 530 on-screen strings: HUD, menus, card names and sentences, tower and mech blurbs, maths prompts, the characters' spoken lines). Three things stand in the way:

- Text is drawn by `PixelArt.draw_text` with a 3x5-pixel font that the code builds itself ([ADR-0001](0001-godot-4-and-procedural-assets.md)). It has capitals only, and none of the nine Lithuanian letters: Ą Č Ę Ė Į Š Ų Ū Ž.
- Strings are mostly built with `%` (`"NEED %d SEEDS" % cost`), and some are joined from fragments, so "look the whole sentence up" does not work at the place the string is made.
- The game keeps nothing between runs: the title screen's settings live in memory. A language chosen on the title screen would be forgotten at the next start.

The translation was drafted by the agent. **The owner, a Lithuanian speaker, has not yet reviewed it.**

## Decision

- **Translate where text is drawn.** `Lang` (an autoload, `autoloads/Lang.gd`) holds the language. `PixelArt.draw_text` and `PixelArt.text_width` pass every string through `Lang.t()`, so call sites keep their English and a string with no translation draws in English instead of breaking. Text the game wraps into lines (barks, card text, tips, the quiz bubble) is translated before it is wrapped.
- **Tables are keyed by the English text** exactly as the code has it: `scripts/core/lang/LangLt*.gd` (`const TABLE`). A key with `%d` or `%s` slots also matches formatted text (`"NEED %d SEEDS"` translates `"NEED 35 SEEDS"`), and `%s` slots are translated in turn. The Lithuanian is upper case, like the font.
- **The font gets the nine letters** as code (`PixelArt.EXTRA_GLYPHS`): carons, a dot and a bar sit above the capital with a clear row between, ogoneks hook out below. Lower case still draws as capitals.
- **The choice is kept in `user://settings.cfg`** (`[game] language = "en" | "lt"`), the first such file. On a first run the game follows the computer's language (`lt` gives Lithuanian). The title screen has a switch: L on the keyboard, X on a pad, or a click on the chip at the top right. The Workshop's save file ([ADR-0003](0003-chassis-roster-and-weight.md), still to be written) may take this setting over.
- **A check keeps it complete.** `tools/SmokeTest.tscn --lang` (part of `bash tools/check.sh`) asserts that the table's placeholders match, every character has a glyph, no translation is itself an English key, patterns translate formatted text, and that every string literal in the scripts that looks like on-screen text has a table entry. A new on-screen string cannot ship without one.

## Options considered

### Option A: translate at the draw call, tables keyed by English (chosen)

| Dimension | Assessment |
|---|---|
| Complexity | Low at the call sites (none change); one autoload and a table |
| Cost | About 530 strings to translate and keep in step |
| Scalability | A third language is another table file |
| Familiarity | Plain GDScript, no new tool |

**Pros:** no call site changes; English stays readable in the code; a missing string degrades to English; the check can find new strings.
**Cons:** the tables are keyed by whole sentences, so changing an English string means changing its key; text assembled by joining fragments needs the fragments translated on their own; a `%s` slot is translated as a whole.

### Option B: wrap every call site in `tr()` and use Godot's translation files

**Pros:** the engine's own mechanism, tooling exists.
**Cons:** about 600 call sites to edit, each a chance to break a format string; the files (`.po` or `.csv`) are file assets that [ADR-0001](0001-godot-4-and-procedural-assets.md) says need an ADR, and they would be imported assets; the pixel font draws through `draw_string`, which does not translate on its own.

### Option C: a separate Lithuanian build

**Pros:** nothing in the English game changes.
**Cons:** two games to keep in step; every change made twice.

### Option D: swap the pixel font for a TrueType font that has the letters

**Pros:** no glyph design.
**Cons:** breaks the art style, needs a font file (a recorded asset and a licence), and the layout is built on 3x5 cells.

## Trade-off analysis

The owner wants the same game in Lithuanian, soon, for a child. A is the only option that leaves the game's code alone and still lets a check prove completeness. Its cost is paid once, in the table, and is visible: Lithuanian text is longer, so boxes sized for English can overflow. That has to be looked at on screen, not tested.

## Consequences

- Easier: a language is a data file; new strings are caught by the check.
- Harder: every change to an English string touches its Lithuanian key too. Text joined from fragments (`"GOT: " + names`) works only when each fragment is a key.
- Layout: Lithuanian runs about 20 to 30 percent longer. The title screen, HUD, card draft, pause menu, game-over and victory screens, and the maths quiz were looked at on screenshots in Lithuanian; text in other places (the controls page, long tips) was checked less closely.
- The `user://settings.cfg` file is new and holds only the language. It is not read from any place but `Lang`.
- Revisit: whether the translation reads naturally to a Lithuanian reader (the owner's call); where the setting file lives once the Workshop's save file exists.

## Action items

1. [x] `Lang` autoload, the glyphs, the hooks in `PixelArt` and the four wrapping functions, the title screen switch.
2. [x] The Lithuanian table, drafted, and the `--lang` check in `tools/check.sh`.
3. [x] Update `AGENTS.md` (new on-screen strings need a table entry), `README.md`, `PRODUCT.md`, `docs/ARCHITECTURE.md`.
4. [ ] Owner: read the Lithuanian and say what sounds wrong; accept this ADR.
5. [ ] Check the controls page and the longest tips in Lithuanian for overflow.
