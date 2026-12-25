import hashlib
import tempfile
import unittest
from pathlib import Path
from snapshot import snapshot

class SnapshotTests(unittest.TestCase):
    def test_hash_and_size(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "a").write_bytes(b"abc")
            self.assertEqual(snapshot(root), [{"path":"a","size":3,"sha256":hashlib.sha256(b"abc").hexdigest()}])
    def test_sorted_and_unicode(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "z").write_bytes(b"")
            (root / "a").mkdir()
            (root / "a" / "测试.txt").write_bytes(b"hello")
            self.assertEqual([x["path"] for x in snapshot(root)], ["a/测试.txt", "z"])
    def test_symlinks_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "a").write_bytes(b"abc")
            (root / "b").symlink_to(root / "a")
            with self.assertRaises(ValueError):
                snapshot(root)
    def test_empty(self):
        with tempfile.TemporaryDirectory() as directory:
            self.assertEqual(snapshot(directory), [])

if __name__ == "__main__":
    unittest.main()
