# Original intro baseline

## Disk and loader

The exact archive name is linked from [the Demozoo production
record](https://demozoo.org/productions/393852/). xDMS verifies the archive
and decodes the OFS disk named DEFJAM. The startup sequence is the ASCII
command 6 followed by LF. The disk is a standalone intro, not a separately
runnable copy of the game. Member checksums are in [demo.json](../demo.json).

The one-code-hunk loader reads DEFJAM2 and decodes a plain backwards
bitstream from the end of the file. It installs the loader's 1,307-byte
scroll stream and jumps to $49000. Static decode matched all 237,568 bytes
of $40000–$79FFF in Copperline before the first instruction at $49000. The
intro-specific scroll begins at offset $248 in file 6, not in the generic
scroll data left in the unpacked graphics code.

![Original running in Copperline A500 PAL](original-a500.png)

## Mapped memory ranges

| Original range (end exclusive) | Role |
|---|---|
| $40000–$48000 | Beathoven replay, arrangements and samples, originally copied to $30000 |
| $49000–$49ADA | Display, timing, Copper wave, projector, stars and scroller |
| $4920A–$492B6 | Copper head copied without its on-disk zero sentinel |
| $49548–$495AC | Copper tail, second scroller and terminal WAIT |
| $60000–$63E80 | Two 320 × 200 starfield bitplanes |
| $72800–$75000 | Logo source copied to a writable Blitter plane |
| $75000 | Original active Copper program |
| $76000 and $77000 | Logo offset history and 50-line Blitter masks |
| $78000 and $79000 | Writable scroll plane and 1-bit glyph atlas |
| $7B000 | Live, loader-supplied intro scrolltext |

Refined emits full relocated high/low Copper pointers. Copying the
original head's zero sentinel into the running list would stop Copper
before the logo palette and bottom scroller. The Chip allocation
includes a zero mask group for the final composite segment and two-byte
scroll-shift guard space.

## Timing, ownership and compatibility

The music is the active second arrangement from the recovered Beathoven
image, not all the embedded sequencer data. Its four voices run on an Exec
VBlank server. Refined makes no trap or raw vector change, reserves
audio.device channels without preemption, and refuses live external
Paula DMA. It restores saved modulation, interrupts and display on exit.
The transient unpacker/progress bars on the DOS display are omitted.

On A1000/Kickstart 1.2 a hardware watchpoint caught the first star-plane
clear running backwards into CPU state because Blitter descending mode
was inherited. This corrupted the logo offset cursor; later, its bad
destination overwrote a return address. Refined explicitly sets
ascending mode for the clear and waits for idle **before** changing the
Blitter registers.

Copperline A1000/Kickstart 1.2 PAL, 512 KiB Chip with no expansion:
Refined ADF boot showed both scrolling bands, logo gradient and stars.
Paula-only A/B recordings of Original and Refined preserved the stereo
entrance interval (about 2.885 s). Within the first 10 seconds after the
aligned onset, median local waveform correlations were 0.9997 (left)
and 0.9828 (right), allowing a local lag of up to 19 samples at 44.1 kHz.
The replay is not sample-exact.

## Reproduce the input checks

1. Run **Amiga: ADF Original** (or python3 tools/prepare-original.py) to
   decode the archive with xDMS and verify it against demo.json.
2. Extract into a fresh directory, for example with adfextract
   --extract=build/original-files build/DefJam-Original.adf.
3. Run python3 tools/verify-recovered.py build/original-files. This verifies
   the complete decoded payload and exact display/audio slices. The
   editable scrolltext is reported as original or edited, not rejected
   when intentionally changed.

Normal Refined builds do not need the archival disk or extracted executables.
