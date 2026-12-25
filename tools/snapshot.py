"""Generate a portable SHA-256 manifest. The comparison engine is MoonBit."""
import argparse
import hashlib
import json
import os
import stat
import sys
from pathlib import Path

def snapshot(root):
    root = Path(root)
    if root.is_symlink() or not root.is_dir():
        raise ValueError("root must be a real directory")
    records = []
    def onerror(error):
        raise error
    for current, dirs, files in os.walk(root, topdown=True, followlinks=False, onerror=onerror):
        for name in dirs + files:
            if (Path(current) / name).is_symlink():
                raise ValueError("symbolic links are not supported: " + name)
        for name in files:
            path = Path(current) / name
            rel = path.relative_to(root).as_posix()
            if any(c in rel for c in "\\:") or any(ord(c) < 32 for c in rel):
                raise ValueError("nonportable path: " + repr(rel))
            before = path.stat()
            if not stat.S_ISREG(before.st_mode):
                raise ValueError("not a regular file: " + rel)
            if before.st_size > 2147483647:
                raise ValueError("file exceeds 2 GiB limit: " + rel)
            digest = hashlib.sha256()
            total = 0
            with path.open("rb") as file:
                for chunk in iter(lambda: file.read(1024 * 1024), b""):
                    total += len(chunk)
                    digest.update(chunk)
            after = path.stat()
            if (before.st_size, before.st_mtime_ns, before.st_ino) != (after.st_size, after.st_mtime_ns, after.st_ino) or total != before.st_size:
                raise ValueError("file changed while snapshotting: " + rel)
            records.append({"path": rel, "size": total, "sha256": digest.hexdigest()})
    return sorted(records, key=lambda row: row["path"])

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory")
    args = parser.parse_args()
    try:
        print(json.dumps(snapshot(args.directory), ensure_ascii=True, indent=2))
    except (OSError, ValueError) as error:
        print(error, file=sys.stderr)
        sys.exit(2)
