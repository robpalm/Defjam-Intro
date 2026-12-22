"""Regression tests for the original-media staging boundary."""

import hashlib
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch


def import_tool(name):
    path = Path(__file__).resolve().parents[1] / "tools" / (name + ".py")
    spec = importlib.util.spec_from_file_location(name, path)
    tool = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(tool)
    return tool


prep = import_tool("prepare-original")
recover = import_tool("verify-recovered")


def fingerprint(data):
    return {"size_bytes": len(data), "sha256": hashlib.sha256(data).hexdigest()}


class PrepareOriginalTests(unittest.TestCase):
    def setUp(self):
        session = tempfile.TemporaryDirectory()
        self.addCleanup(session.cleanup)
        self.root = Path(session.name)
        (self.root / "original").mkdir()
        self.source = self.root / "original" / "sample.dms"
        self.payload = b"disk bytes"
        self.source.write_bytes(b"archived bytes")
        manifest = {
            "original": {"path": "original/sample.dms", **fingerprint(self.source.read_bytes())},
            "decoded_adf": {"filename": "sample.adf", **fingerprint(self.payload)},
        }
        (self.root / "demo.json").write_text(json.dumps(manifest), encoding="utf-8")

    def test_stages_and_reuses_without_touching_source(self):
        before = self.source.read_bytes()

        def run(args, check):
            self.assertTrue(check)
            self.assertNotEqual(Path(args[2]), self.source)
            if args[1] == "u":
                Path(args[3][1:]).write_bytes(self.payload)

        with patch.object(prep.subprocess, "run", side_effect=run) as decoder:
            result = prep.prepare(self.root, "build", "fake-xdms")
            self.assertEqual(prep.prepare(self.root, "build", None), result)
            self.assertEqual(decoder.call_count, 2)
        self.assertEqual(self.source.read_bytes(), before)
        self.assertEqual(result.read_bytes(), self.payload)

    def test_keeps_existing_unrelated_output(self):
        build = self.root / "build"
        build.mkdir()
        result = build / "sample.adf"
        result.write_bytes(b"user data")
        with self.assertRaisesRegex(ValueError, "SHA-256"):
            prep.prepare(self.root, "build", "fake-xdms")
        self.assertEqual(result.read_bytes(), b"user data")

    def test_rejects_output_under_original(self):
        with self.assertRaisesRegex(ValueError, "not go into original"):
            prep.prepare(self.root, "original/cache", "fake-xdms")
        self.assertFalse((self.root / "original/cache").exists())


class IntroDecodeTests(unittest.TestCase):
    def test_rejects_short_sidecar(self):
        with self.assertRaisesRegex(ValueError, "must be"):
            recover.decode(b"small")

    def test_rejects_wrong_decoded_length(self):
        with self.assertRaisesRegex(ValueError, "decoded bytes"):
            recover.decode(bytes(recover.SIDECAR_BYTES))


if __name__ == "__main__":
    unittest.main()
