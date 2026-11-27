#!/usr/bin/env python3
"""Make a Windows Addressables catalog usable by the Linux player.

The Windows build writes bundle locations such as
``{...RuntimePath}\\StandaloneWindows64\\campaign_scenes_level0-1.bundle``.
Unity's native file layer on Linux does not treat ``\\`` as a separator, so
every AssetBundle load would fail. Only entries in ``m_InternalIds`` that
point at local files are rewritten.

Usage: fixcatalog.py <in catalog.json> <out catalog.json>
"""
import json
import sys


def main():
    src, dst = sys.argv[1], sys.argv[2]
    with open(src, "r", encoding="utf-8") as f:
        cat = json.load(f)
    ids = cat.get("m_InternalIds")
    if not isinstance(ids, list):
        sys.exit("fixcatalog: no m_InternalIds in catalog")
    fixed = 0
    for i, s in enumerate(ids):
        if isinstance(s, str) and "\\" in s and "://" not in s:
            ids[i] = s.replace("\\", "/")
            fixed += 1
    tmp = dst + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(cat, f, separators=(",", ":"))
    import os
    os.replace(tmp, dst)
    print("fixed %d of %d catalog paths" % (fixed, len(ids)))


if __name__ == "__main__":
    main()
