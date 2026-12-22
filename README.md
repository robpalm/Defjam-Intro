# Defjam Intro

**Fenzie / Defjam · Amiga OCS/ECS · 1988**

A standalone Amiga intro with a waving Defjam logo, a starfield and two synchronized scrollers. This project preserves the intro, not the commercial game.

![Refined intro running on an emulated PAL A500](assets/preview/refined-a500.png)

*Refined booted from ADF in Copperline on an A500 with Kickstart 1.3, PAL.*

## Historical Background

Fenzie wrote this intro in 1988 while a member of Defjam. As he recalls, he developed standalone intros and handed them over to the group, whose members supplied release-specific scrolltexts and used them with game releases. He did not choose or even know which game this particular intro would accompany.

The surviving version is associated with *Trivial Pursuit – A New Beginning*, a Defjam and Red Sector Inc. release catalogued by [Demozoo](https://demozoo.org/productions/393852/). The archive, `Defjam&RSI-CrTrivialPursuit.dms`, contains the intro alone. Demozoo also lists it on U.G.A Software's December 1988 compilation *Intros 4*. That is a later distribution; the original release day is not established here.

This restoration uses the descriptive title **Defjam Intro**, rather than naming the work after the game it happened to accompany. The historical scroller spells its subtitle “A New Begining”; the preserved and editable display text retains that spelling and its release context.

## The Original Production

A curved, outlined Defjam logo ripples across the center of the screen over a white starfield. An orange text scroller appears at the top and bottom, framed by thin magenta lines. Both positions display the same scroll. The music plays through Paula while the demo runs; the left mouse button exits.

| Version | Location |
|---|---|
| **Original** | `original/Defjam&RSI-CrTrivialPursuit.dms`, unchanged |
| **Refined** | Maintained assembler in `src/`, built as `build/DefJam-2026` |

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
- **Starfield:** the historical 60-point integer projection has been extended in this experimental branch with fractional positions, faster projection and double-buffered rendering (see below).
- **Audio:** the recovered Beathoven score, instruments and samples drive Paula. Refined schedules replay through an Exec vertical-blank interrupt server rather than taking ownership of the level-3 interrupt vector.
- **Memory:** source and references are relocatable. AmigaDOS places the graphics workspace in 36,080 bytes of `BSS_C` and the audio DMA data in 24,454 bytes of `DATA_C`. Graphics and audio no longer depend on particular absolute RAM addresses. The experimental double buffer increases graphics `BSS_C` to 52,080 bytes, and the perspective table adds 28,002 bytes of normal data.

## Restoration Journey

1. Verified the DMS archive, decoded a working ADF and identified the two intro members on its AmigaDOS OFS filesystem.
2. Translated the intro's backwards decompressor and matched the resulting 237,568-byte image against live emulator RAM at the loader handoff. This was an analysis check, not a requirement for the Refined build.
3. Reconstructed the display and replay as symbolic 68000 source, separated the assets, and replaced absolute bitplane and Copper addresses with pointers to relocated Chip RAM.
4. Made the intro an ordinary AmigaDOS executable. It reserves all four channels through audio.device at lowest precedence and refuses active external Paula DMA. On left-click, it removes the replay callback, stops demo DMA, restores the view and audio modulation/interrupt state, releases the channels and Blitter, and returns to DOS.

Kickstart 1.2 exposed an inherited Blitter direction flag: the first clear ran backwards into runtime state. Refined initializes the direction explicitly and waits for idle before touching Blitter registers.

See [the preservation and analysis baseline](analysis/baseline.md) for addresses and evidence.

## Experimental Optimization (December 2026)

Almost forty years after Fenzie coded the original intro, the `feature/smoother_stars` branch explores how much smoother the same effects can run on a stock 68000. The historical restoration remains separate on the main branch; the following changes are deliberately experimental rather than claims about the 1988 implementation.

### Starfield

- **Higher precision and wider coverage:** the original byte-derived integer positions are now represented as signed 16-bit Q11.5 fixed-point coordinates (five fractional bits, or 1/32 world-unit resolution). The original deterministic seed tables are scaled to the visible 320 × 200 field. All stars still begin at Z = 14,000, but can now appear near the edges as well as near the centre. This avoids concentrating every newborn star around the vanishing point.
- **Smoother rotation:** three rounding-aware shear operations approximate a rotation using shifts and additions, without a runtime sine/cosine calculation. For each update, `x += y/128`, `y -= x/64`, and `x += y/128`, with the direction reversed when required. This is approximately a 1/64-radian turn and preserves the rotation radius much better than the original first-order integer update.
- **Faster perspective:** a 14,001-entry word table, generated by vasm at assembly time, stores the rounded reciprocal scale for each integer depth. Projection uses two signed multiplications and extracts the rounded high words instead of performing two signed divisions per star. Very near or off-screen points are recycled rather than wrapping. The integer model verified more than 374,000 visible projections with no coordinate overflow and at most one pixel of difference from the exact rounded perspective.
- **50 Hz rendering:** the historical schedule updated stars once per two raster waits. The experiment updates the stars in both halves of the main loop, halves their depth and rotation steps, and doubles the rotation-mode durations in updates to preserve their approximate real-time speed. Two 16,000-byte pairs of star bitplanes allow rendering into a hidden buffer while the other is displayed. The CPU calculates the next positions while the Blitter clears the hidden buffer, then publishes the new bitplane pointers at raster line 255.
- **Configurable density:** `StarCount` in `src/main.s` controls the number of stars, with matching state-array sizes. Start with 60, the original count. 80 and 96 also assemble, but are not yet established as reliable at 50 Hz on a stock A500. The frame-cadence trial selected 60 before the final logo edge correction; Fenzie subsequently tested the corrected effect visually.

### Blitter and raster profiling

The logo wave uses 13 word columns, each split into four four-pixel-wide masks, for up to 52 Blitter jobs per update. A zero vertical displacement makes the source and destination coincide, so the existing minterm returns the same image. These no-op jobs are now skipped while the wave-history cursor and mask sequence still advance. The repeating wave table contains 16 zero offsets among 44 entries, so the expected saving is roughly 19 jobs per update on average once the history is filled. This is an analytical estimate, not a measured CPU percentage. The last populated word column is retained so the rightmost pixel of the M follows the wave.

`RasterProfile equ 1` in `src/main.s` enables traditional COLOR00 raster timing bars: red for the first work phase, blue for the second and black while waiting for the next raster boundary. The Copper's background writes are redirected only in this diagnostic mode. `RasterProfile equ 0` restores the normal presentation (the default). The coloured area measures elapsed raster time, including Blitter waits, not CPU instruction time alone.

The original 301-iteration startup warm-up is retained. It computes the initial starfield and fine-scroll state before display takeover; the colour flashes are not a second decompressor. The font atlas preview was also corrected from eight to seven bitmap rows per glyph; neither the original font data nor the scroller's actual glyph-copy routine was changed.

### Validation status

All three tested star counts (60, 80 and 96) assemble with the 68000 toolchain. The experimental baseline passed the automated PAL frame-cadence check at 60 stars, and Fenzie confirmed the full-screen birth positions, smoother movement and corrected logo visually. The final logo edge correction and larger star counts still need a separate numerical frame-cadence measurement; the original compatibility tests below apply to the historical restoration baseline, not to every experimental change. No original binary, logo bitmap, font, scrolltext or audio asset was modified.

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

These tests establish the historical restoration baseline. See the experimental validation status above for the branch-specific results. Validation is limited to the profiles listed. Do not infer NTSC, later Kickstart, real-hardware or sample-exact audio compatibility.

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
