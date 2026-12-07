# ADR-0004: The menu song is a recorded file; everything else stays generated

**Status:** Proposed (the owner asked for the song on 2026-11-05; moves to Accepted when the owner confirms, and the song's source and licence below are open)
**Date:** 2026-11-05
**Deciders:** owner

## Context

[ADR-0001](0001-godot-4-and-procedural-assets.md) and `AGENTS.md` say the repo holds no audio files: sound effects and music are synthesized in code, and adding a file-based asset needs a new ADR first. On 2026-11-05 the owner asked for a song they had downloaded, `Syncopated Riff.mp3`, to be the title screen's ("menu") song.

What the file is: an MP3, 4.67 MB. Its tags say title "Syncopated Riff", artist "flyhi420", written by Lavf 60.16.100 (an ffmpeg tool). There is no licence or source in the tags. **Where it came from and whether it may be shipped is not known to the agent.** Committing and pushing it publishes it, and every build carries it.

The title screen is the only place the song plays. The in-game music (the battle theme and its calmer build-phase arrangement) is still synthesized.

## Decision

- The song lives in the repo as one file, `assets/music/syncopated-riff.mp3`, and `Music` plays it, looping, on the title screen.
- `Music` loads it through `Music.load_title_song()`. If the file is missing or fails to import, the game falls back to the synthesized title theme, so a bad checkout still has a title tune.
- This is a narrow exception to ADR-0001. Sprites, tiles, the font, sound effects and the battle and build music stay generated. Any further image or audio file needs its own ADR.
- `*.mp3` is marked `binary` in `.gitattributes`.
- `tools/SmokeTest.tscn --music` (part of `bash tools/check.sh`) proves the file imports, loads as an MP3, loops and has a plausible length. `Music` skips audio when headless, so nothing else would notice a broken file.
- Open: the song's source and licence. Record them here once the owner confirms.

## Options considered

### Option A: ship the MP3 as it is (chosen)

| Dimension | Assessment |
|---|---|
| Complexity | Low: one file, a few lines in `Music` |
| Cost | 4.7 MB in git history for good, and 4.7 MB added to each export |
| Scalability | Fine for one song. A recorded song per scene would need a look at repo size |
| Familiarity | Godot imports MP3 natively and loops it with a flag |

**Pros:** it is the song the owner asked for, untouched. No tools needed.
**Cons:** a binary the agents can't review in a diff. A licence to track. MP3 players can leave a short gap at the loop point.

### Option B: re-encode to Ogg Vorbis first

**Pros:** Godot's preferred format for loops, usually with no gap.
**Cons:** needs ffmpeg or similar (a new tool, installed non-globally), and a second lossy encode of a lossy file. Nothing says there is a gap yet, so this is a fix to hold back until someone hears one.

### Option C: transcribe the song into code like the other tracks

**Pros:** keeps ADR-0001 whole: no binary, no licence.
**Cons:** an agent can't transcribe a recording faithfully by ear, so it would not be the owner's song.

## Trade-off analysis

The owner wants their song on the menu. A is the only option that delivers that now, at the price of the one thing ADR-0001 was written to avoid (a binary and a licence). Keeping the exception to a single file, with the fallback and a check on it, stops it growing quietly.

## Consequences

- Easier: the title screen sounds like the owner's chosen song. It starts 0.16 s after the window opens; the synthesized tracks are ready about 0.7 s in, so that is a small gain, not the reason for the change.
- Harder: the repo has a binary, and a licence to track. The song is not diffable.
- Measured 2026-11-05, on the Master bus at five places across the 200-second song, at the same volume setting as the other tracks: average level -27.7 dB below full scale (RMS) against -29.4 dB for the battle track, so about 2 dB louder, with peaks up to -3.5 dB late in the song. No trim was added.
- Revisit: whether the loop point has an audible gap, in which case try Option B; whether the battle and build music should also be recorded, which needs its own ADR.

## Action items

1. [x] Add `assets/music/syncopated-riff.mp3` and `*.mp3 binary` to `.gitattributes`.
2. [x] Play it from `Music` on the title screen, with the synthesized theme as the fallback, and start it without waiting for the synthesis thread.
3. [x] Add `--music` to the smoke test and to the default run of `tools/check.sh`.
4. [x] Update the documents that said "no audio files": `AGENTS.md`, `README.md`, `PRODUCT.md`, `docs/ARCHITECTURE.md`, and a note on ADR-0001.
5. [ ] Owner: confirm the song's source and licence, and accept this ADR.
6. [ ] Owner: listen on the title screen and say if it is too loud or too quiet, or if the loop point clicks.
