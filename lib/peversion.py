#!/usr/bin/env python3
"""Print the FileVersion of a Windows PE file (stdlib only).

Used to tell BepInEx 5.4.21 (Doorstop 3) from 5.4.22+ (Doorstop 4) by
reading BepInEx.Preloader.dll's version resource.

Usage: peversion.py <file.dll>
"""
import sys


def main():
    data = open(sys.argv[1], "rb").read()
    key = "FileVersion".encode("utf-16-le") + b"\0\0"
    i = data.find(key)
    if i < 0:
        sys.exit(1)
    i += len(key)
    if i % 4:                      # value is DWORD aligned
        i += 4 - i % 4
    end = i
    while end + 1 < len(data) and data[end:end + 2] != b"\0\0":
        end += 2
    print(data[i:end].decode("utf-16-le", "replace").strip())


if __name__ == "__main__":
    main()
