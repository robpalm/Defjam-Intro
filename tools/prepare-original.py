#!/usr/bin/env python3
"""Verify the preserved DMS and stage its decoded ADF without altering the input."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import stat
import subprocess
import tempfile


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def verify(path, expected):
    data = path.read_bytes()
    if len(data) != expected["size_bytes"] or sha256(data) != expected["sha256"]:
        raise ValueError(f"{path.name}: size or SHA-256 does not match demo.json")
    return data


def prepare(root, build_dir, decoder):
    root = root.resolve()
    manifest = json.loads((root / "demo.json").read_text(encoding="utf-8"))
    original = manifest["original"]
    adf = manifest["decoded_adf"]
    source = (root / original["path"]).resolve()
    original_dir = (root / "original").resolve()
    if source.parent != original_dir or root not in original_dir.parents:
        raise ValueError("the DMS must be a file immediately below original/")
    verify(source, original)
    if Path(build_dir).is_absolute():
        raise ValueError("build directory must be project-relative")
    output_dir = (root / build_dir).resolve()
    if output_dir == root or root not in output_dir.parents:
        raise ValueError("build directory must be below the project root")
    if output_dir == original_dir or original_dir in output_dir.parents:
        raise ValueError("output must not go into original/")
    if Path(adf["filename"]).name != adf["filename"]:
        raise ValueError("ADF name must be a filename")
    output = output_dir / adf["filename"]
    if output.is_symlink() or (output.exists() and not stat.S_ISREG(output.stat().st_mode)):
        raise ValueError("ADF output must be a normal file")
    if output.exists():
        verify(output, adf)
        return output

    local = root.parent.parent / "converters" / "xdms"
    decoder = decoder or os.environ.get("XDMS") or shutil.which("xdms")
    if not decoder and local.is_file():
        decoder = str(local)
    if not decoder:
        raise ValueError("xDMS not found; install it on PATH or set XDMS")

    output_dir.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".original-", dir=output_dir) as work:
        staging = Path(work)
        staged_source = staging / "original.dms"
        shutil.copyfile(source, staged_source)
        verify(staged_source, original)
        staged_adf = staging / "original.adf"
        subprocess.run([decoder, "t", str(staged_source)], check=True)
        subprocess.run([decoder, "u", str(staged_source), "+" + str(staged_adf)], check=True)
        verify(staged_adf, adf)
        # Exclusive destination; a concurrent writer or user file is never overwritten.
        try:
            os.link(staged_adf, output)
        except FileExistsError:
            if output.is_symlink():
                raise ValueError("ADF output must not be a symlink")
            verify(output, adf)
    return output


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build-dir", default="build")
    parser.add_argument("--xdms")
    args = parser.parse_args()
    try:
        path = prepare(Path(__file__).resolve().parents[1], args.build_dir, args.xdms)
    except (OSError, ValueError, KeyError, subprocess.CalledProcessError) as error:
        parser.exit(1, f"Original preparation failed: {error}\n")
    print(path)


if __name__ == "__main__":
    main()
