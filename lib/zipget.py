#!/usr/bin/env python3
"""Extract files from a zip into a flat directory (stdlib only).

Usage: zipget.py <file.zip> <dest-dir> [suffix-or-member ...]

With no members given, every ``*.dll`` at any depth is extracted. Each
argument matches members whose path equals it or ends with it. Files are
written by basename only, so archive paths can never escape <dest-dir>.
"""
import os
import sys
import zipfile


def main():
    zpath, dest, wanted = sys.argv[1], sys.argv[2], sys.argv[3:]
    os.makedirs(dest, exist_ok=True)
    n = 0
    with zipfile.ZipFile(zpath) as z:
        for info in z.infolist():
            if info.is_dir():
                continue
            name = info.filename
            if wanted:
                if not any(name == w or name.endswith("/" + w) or name.endswith(w) for w in wanted):
                    continue
            elif not name.lower().endswith(".dll"):
                continue
            base = os.path.basename(name)
            if not base or base in (".", ".."):
                continue
            with z.open(info) as src, open(os.path.join(dest, base), "wb") as out:
                out.write(src.read())
            n += 1
    if n == 0:
        sys.exit("zipget: nothing matched in %s" % zpath)
    print("extracted %d files" % n)


if __name__ == "__main__":
    main()
