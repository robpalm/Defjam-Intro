#!/usr/bin/env python3
"""Verify the display and replay assets against the pinned unpacked intro image."""

import argparse
import hashlib
from pathlib import Path
import struct

IMAGE_SHA256 = "526087d22c5396bb879dc0dd2a4215536d9ea0b886d495586eeae15cbd6d6713"
SIDECAR_BYTES = 22892
PAYLOAD_BYTES = 237568

# Offsets in the decoder output, not absolute Amiga addresses.
ASSETS = {
    "display/defjam-logo.planes": (0x32800, 0x35000),
    "display/scroll-font.planes": (0x39000, 0x391E0),
    "music/looped-melody.s8": (0x12A0, 0x32A0),
    "music/bass.s8": (0x32A0, 0x4C38),
    "music/drum-short.s8": (0x4C38, 0x52D8),
    "music/drum-first.s8": (0x5BDE, 0x6B84),
    "music/drum-second.s8": (0x6B84, 0x7B2A),
}


def decode(source):
    """Translate the intro's plain backwards bitstream into a bounded byte array."""
    if len(source) != SIDECAR_BYTES:
        raise ValueError(f"DEFJAM2 must be {SIDECAR_BYTES} bytes")
    cursor = len(source) - 8
    word, length = struct.unpack_from(">II", source, cursor)
    if length != PAYLOAD_BYTES:
        raise ValueError(f"expected exactly {PAYLOAD_BYTES} decoded bytes")
    output = bytearray(length)
    remaining = length

    def bit():
        nonlocal cursor, word
        value = word & 1
        word >>= 1
        if not word:
            cursor -= 4
            if cursor < 0:
                raise ValueError("truncated bitstream")
            word = struct.unpack_from(">I", source, cursor)[0]
            value = word & 1
            word = (word >> 1) | 0x80000000
        return value

    def bits(count):
        result = 0
        for _ in range(count):
            result = (result << 1) | bit()
        return result

    while remaining:
        literal_count = bits(3)
        if literal_count == 7:
            literal_count = (bits(10) or bits(18)) if bit() else bits(4) + 7
        if literal_count > remaining:
            raise ValueError("literal run exceeds the output")
        for _ in range(literal_count):
            remaining -= 1
            output[remaining] = bits(8)
        if not remaining:
            break

        kind = bits(2)
        if kind == 0:
            length, width = 2, 8
        elif kind == 1:
            length, width = 3, 8 if bit() else 14
        else:
            if kind == 2:
                length = 4
            else:
                mode = bits(2)
                length = bits(8) if mode == 3 else bits(2) + 7 if mode == 2 else mode + 5
            width = 16 if not bit() else 8 if bit() else 12
        distance = bits(width)
        if not 0 < length <= remaining or not 1 <= distance <= len(output) - remaining:
            raise ValueError("copy run is outside the already decoded suffix")
        for _ in range(length):
            remaining -= 1
            output[remaining] = output[remaining + distance]

    if cursor:
        raise ValueError("unexpected data left at start of bitstream")
    if hashlib.sha256(output).hexdigest() != IMAGE_SHA256:
        raise ValueError("decoded bytes do not match the emulator handoff")
    return bytes(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("extracted_disk", type=Path, help="OFS extraction directory containing 6 and DEFJAM2")
    args = parser.parse_args()
    assets = Path(__file__).resolve().parents[1] / "assets"
    try:
        image = decode((args.extracted_disk / "DEFJAM2").read_bytes())
        for name, (start, end) in ASSETS.items():
            if (assets / name).read_bytes() != image[start:end]:
                raise ValueError(f"recovered asset differs: {name}")
        source = (args.extracted_disk / "6").read_bytes()
        original_scroll = source[0x248:].split(b"\xff", 1)[0]
        if len(original_scroll) != 1307:
            raise ValueError("unrecognized historical scroll stream")
        edited_scroll = (assets / "display/scrolltext.txt").read_bytes()
        print("Logo, font and five Paula blocks match the verified payload.")
        print("Scrolltext:", "original" if original_scroll == edited_scroll else "edited")
    except (OSError, ValueError) as error:
        parser.exit(1, f"Asset verification failed: {error}\n")


if __name__ == "__main__":
    main()
