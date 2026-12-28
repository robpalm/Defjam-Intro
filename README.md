# Defjam Intro

**Fenzie / Defjam · Amiga OCS/ECS · 1988**

A standalone Amiga intro with a waving Defjam logo, a starfield and two synchronized scrollers. This project preserves the intro, not the commercial game.

![Refined intro running on an emulated PAL A500](assets/preview/refined-a500.png)

*Refined booted from ADF in Copperline on an A500 with Kickstart 1.3, PAL.*

## Historical Background

Fenzie recalls writing this intro in July 1988 while a member of Defjam (author recollection, 25 December 2026). The exact first release date remains unknown. As he recalls, he developed standalone intros and handed them over to the group, whose members supplied release-specific scrolltexts and used them with game releases. He did not choose or even know which game this particular intro would accompany.

The surviving version is associated with *Trivial Pursuit – A New Beginning*, a Defjam and Red Sector Inc. release catalogued by [Demozoo](https://demozoo.org/productions/393852/). The archive, `Defjam&RSI-CrTrivialPursuit.dms`, contains the intro alone. Demozoo also lists it on U.G.A Software's December 1988 compilation *Intros 4*. That is a later distribution; the original release day is not established here.

This restoration uses the descriptive title **Defjam Intro**, rather than naming the work after the game it happened to accompany. The historical scroller spells its subtitle “A New Begining”; the preserved and editable display text retains that spelling and its release context.

## Known reuse

Fenzie remembers that the group reused this intro frequently during 1988–89. The following catalog entries have visually matching screenshots: the distinctive rippling outlined Defjam logo, starfield and twin orange scrollers with magenta rules. They are also indexed under the same soundtrack. The earliest dated example found so far is 27 July 1988, consistent with Fenzie's recollection of writing it that summer. This dates known circulation, not the first release. These are visually matching variants rather than verified byte-identical binaries; credits for release-specific text and cracking are distinct from the original intro code.

| Catalog date | Edition |
| --- | --- |
| 27 July 1988 | [Dr. T's Midi Recording Studio v1.1](https://demozoo.org/productions/231112/) (CCS & Defjam) |
| 8 August 1988 | [Bionic Commando](https://demozoo.org/productions/393864/) |
| 19 August 1988 | [Alien Syndrome](https://demozoo.org/productions/230481/) |
| November 1988 | [Fish!](https://demozoo.org/productions/240453/) |
| 1988 | [Trivial Pursuit – A New Beginning](https://demozoo.org/productions/393852/) (the preserved edition) |
| 1988 | [Reach For The Stars v3.00](https://demozoo.org/productions/393918/) |
| 1988 | [Questron II v1.1](https://demozoo.org/productions/240484/) |
| 1988 | [Bomb Jack](https://demozoo.org/productions/240439/) |
| 1988 | [Dr. T's D110 Editor](https://demozoo.org/productions/393902/) |
| 1989 | [Amiga Tetris](https://demozoo.org/productions/240432/) (also recognized by Fenzie) |
| 1989 | [GFA-Basic 3.02](https://demozoo.org/productions/231123/) |
| 1989 | [TV-Show v1.03](https://demozoo.org/productions/231176/) |
| 1989 | [TV-Text v1.11](https://demozoo.org/productions/231177/) |

## The Original Production

A curved, outlined Defjam logo ripples across the center of the screen over a white starfield. An orange text scroller appears at the top and bottom, framed by thin magenta lines. Both positions display the same scroll. The music plays through Paula while the demo runs; the left mouse button exits.

| Version | Location |
|---|---|
| **Original** | `original/Defjam&RSI-CrTrivialPursuit.dms`, unchanged |
| **Refined** | Maintained assembler on `main`, built as `build/DefJam-2026` |
| **Director’s Cut** | `feature/directors-cut`: smoother stars and depth-dependent brightness, same build entry point |

The supplied disk boots through a startup sequence containing only the command `6`. The Amiga HUNK executable `6` loads companion data from `DEFJAM2`. There is no separate game executable on the supplied filesystem.

## Original Credits

- **Code:** [Fenzie](https://demozoo.org/sceners/4077/), who wrote the original intro for Defjam in 1988 and confirmed his authorship during the restoration in December 2026. See also the [Demozoo release record](https://demozoo.org/productions/393852/).
- **Original group:** Defjam. The surviving release-specific edition carries the Defjam and Red Sector Inc. names.
- **Music:** [*Ganymed*, credited to Dr. Nobody](https://demozoo.org/music/241712/), per the catalog. The recovered audio data contains a **Beathoven 1.09** banner crediting Thomas Lopatic for the sequencer/synthesizer.
- **Graphics and release-specific scrolltext:** individual credits remain unconfirmed. The scroll identifies Lorien as a graphics designer in the group roster, but does not specifically attribute the graphics in this intro to him. The text was supplied as part of the group's release process, rather than identifying the intro's original title or authorship.

## Original Scrolltext

The scroll opens with the two group names and the title, thanks Psycho Billy II for the original, lists Defjam members and their roles, and greets other groups. Read the [plain-text transcript](docs/original-scrolltext.txt) with normalized casing and spacing. Historical spellings are retained.

The editable build input is `assets/display/scrolltext.txt`. The font uses uppercase glyphs; Refined maps lowercase to uppercase and uses a space for line breaks.

## Technical Overview

- **Copper and Blitter:** Copper waits and register changes shape the logo row by row and set its color gradient. The Blitter moves the logo segments and shifts the bitmap shared by the two scrollers.
- **Starfield:** the original 60-point integer projection and rotation update the stars in two bitplanes.
- **Audio:** the recovered Beathoven score, instruments and samples drive Paula. Refined schedules replay through an Exec vertical-blank interrupt server rather than taking ownership of the level-3 interrupt vector.
- **Memory:** source and references are relocatable. AmigaDOS places the graphics workspace in 36,080 bytes of `BSS_C` and the audio DMA data in 24,454 bytes of `DATA_C`. Graphics and audio no longer depend on particular absolute RAM addresses.

## Restoration Journey

1. Verified the DMS archive, decoded a working ADF and identified the two intro members on its AmigaDOS OFS filesystem.
2. Translated the intro's backwards decompressor and matched the resulting 237,568-byte image against live emulator RAM at the loader handoff. This was an analysis check, not a requirement for the Refined build.
3. Reconstructed the display and replay as symbolic 68000 source, separated the assets, and replaced absolute bitplane and Copper addresses with pointers to relocated Chip RAM.
4. Made the intro an ordinary AmigaDOS executable. It reserves all four channels through audio.device at lowest precedence and refuses active external Paula DMA. On left-click, it removes the replay callback, stops demo DMA, restores the view and audio modulation/interrupt state, releases the channels and Blitter, and returns to DOS.

Kickstart 1.2 exposed an inherited Blitter direction flag: the first clear ran backwards into runtime state. Refined initializes the direction explicitly and waits for idle before touching Blitter registers.

See [the preservation and analysis baseline](analysis/baseline.md) for addresses and evidence.

## Director’s Cut (December 2026)

This branch incorporates the previous `feature/smoother_stars` experiment into the current historical restoration. The original and Refined versions remain unchanged on `main`. It retains the logo, twin scrollers, 60 stars and the recovered music/replay.

- **Star motion:** signed Q11.5 coordinates, a rounded reciprocal lookup for perspective and three small shears for radius-preserving rotation; no per-star division. Depth and rotation increments are halved and the rotation-mode durations doubled to keep the approximate original real-time motion.
- **50 Hz rendering:** both halves of the main loop prepare a star frame in a hidden pair of bitplanes, then publish the pointers at raster line 255. Zero-displacement logo Blitter jobs are skipped to make room for the second star update, without changing the logo artwork or wave schedule.
- **Star births:** the deterministic seed positions span the 320 × 200 field rather than clustering at the centre. The original three brightness levels become `$444`, `$999` and `$FFF`; far-away newborn stars are more subdued and brighten with age as they move toward the viewer.
- **Memory:** an additional 16,000-byte Chip RAM buffer pair and a 28,002-byte reciprocal table. The original assets, Copper logo gradient, scroll wording, sound data and replay are unchanged.

On an A500 PAL / Kickstart 1.3 / 512 KiB Chip, all 299 consecutive transitions in a 300-frame capture changed the star image, and a left click returned AmigaDOS return code 0. A1000 PAL / Kickstart 1.2 / 512 KiB Chip also booted the ADF and displayed the intro; a separate clicked run returned to the AmigaDOS prompt. The integer regression tests verify full-screen births, projection rounding and near-constant rotation radius. `RasterProfile equ 1` can display the inherited experimental timing bars; normal builds use `0`.

## Recovered Assets

| Location | Purpose |
|---|---|
| `assets/display/defjam-logo.planes` | Original planar logo stored separately from source |
| `assets/display/scroll-font.planes` | Original bitmap glyph data |
| `assets/display/scrolltext.txt` | Editable original display wording |
| `assets/music/*.s8` | Original signed 8-bit Paula sample blocks |
| `assets/preview/` | Visual references, not assembler inputs |

Browse the [original logo plane](assets/preview/defjam-logo.png) and the [scroll font atlas](assets/preview/scroll-font.png). The playback code uses the recovered score and samples. No soundtrack recording is required by the build.

## Project Structure

- `src/main.s`: AmigaDOS entry, hardware ownership and exit.
- `src/effects.s`, `src/tables.s`, `src/hardware.i`: graphics, Copper data and symbolic hardware definitions.
- `src/music.s`: reconstructed replay and score data.
- `assets/`, `docs/`: build assets, preview and formatted scrolltext.
- `original/`, `analysis/`: preserved DMS and restoration evidence.
- `build/`: generated executable, disk images and other local products.

## Build & Run

Install **vasm** (`vasmm68k_mot`) and **vlink** on PATH. The Refined build uses only the source and local assets, not the preserved disk, intermediate analysis files or a separate template checkout.

- **Cmd+Shift+B** runs **Amiga: Build** and produces `build/DefJam-2026`.
- **Copperline / Refined / A500 / KS1.3** starts the executable directly.
- **Amiga: ADF Refined** builds `build/DefJam-2026.adf` with `copperline-ctl`.
- **Amiga: ADF Original** uses Python 3 and xDMS to check and decode the untouched archive into `build/DefJam-Original.adf`.
- **Left click** to return to AmigaDOS.

For the A1000 profiles, let the Kickstart disk load, then select the demo disk with Cmd+D at the Workbench disk prompt.

Emulator tools and legally obtained firmware are configured in VS Code user settings, not bundled.

## Compatibility & Validation

| Configuration | Evidence |
|---|---|
| Copperline 1.4.0, A500 / Kickstart 1.3 / PAL / 512 KiB Chip | Direct launch and ADF boot showed the logo gradient, starfield and both scrollers. The aligned audio preserved the arrangement across loop boundaries with small phase differences. Left-click returned DOS 0; a separate ADF test started and exited twice in the same DOS session. |
| Copperline 1.4.0, A1000 / Kickstart 1.2 / PAL / 512 KiB Chip | Refined ADF boot, graphics, both audio channels and left-click return to AmigaDOS validated. Original and Refined share the same stereo entrance interval; see the analysis baseline. |

Validation is limited to the profiles listed. Do not infer NTSC, later Kickstart, real-hardware or sample-exact audio compatibility.

## Preservation & Checksums

| Artifact | Size | SHA-256 |
|---|---:|---|
| Preserved DMS | 25,819 B | `cb80f89734a5a55379b6de4249563e8c8cdbd6fa55e2397ef53a6d494aa3f0bc` |
| Decoded ADF | 901,120 B | `dff7915880c42fc49e416f51d48db68327ce3a09737c3c988f6e63f7b80d75c9` |
| Unpacked intro image | 237,568 B | `526087d22c5396bb879dc0dd2a4215536d9ea0b886d495586eeae15cbd6d6713` |

The unpacked image was captured at `$40000–$79FFF`, at the original entry point `$49000`, and matched the static decode byte for byte. The original DMS is retained without modification. Refined is not intended to reproduce the original executable bytes.

## Acknowledgements & References

- The original Defjam and Red Sector Inc. contributors, and the people named in the scroller.
- [Demozoo production record](https://demozoo.org/productions/393852/) and [music record](https://demozoo.org/music/241712/).
- xDMS, IRA, vasm, vlink and [Copperline](https://github.com/CopperlineHQ/Copperline), used in the restoration and validation.

Historical code, graphics and music retain their respective attribution. Preservation does not establish a new license or permission to redistribute them.
