#!/usr/bin/env python3
"""Minimal extractor for Unity's macOS ``.pkg`` build-support installers.

A Unity module ``.pkg`` is a xar archive that contains a ``Payload`` file,
which is a gzip-compressed cpio (odc / newc) stream. Only the Python
standard library is used so that no extra tools (xar, cpio, 7z) are needed.

Usage: unitypkg.py <file.pkg> <dest-dir> [path-prefix ...]

Only cpio members whose path (with any leading "./" removed) starts with
one of the given prefixes are written. Paths are sanitised so nothing is
ever written outside <dest-dir>.
"""
import gzip
import io
import os
import stat
import struct
import sys
import xml.etree.ElementTree as ET
import zlib


def die(msg):
    sys.stderr.write("unitypkg: %s\n" % msg)
    sys.exit(1)


def xar_members(f):
    hdr = f.read(28)
    magic, hsize, _ver, toc_c, _toc_u, _ck = struct.unpack(">4sHHQQI", hdr)
    if magic != b"xar!":
        die("not a xar/pkg archive")
    f.seek(hsize)
    toc = ET.fromstring(zlib.decompress(f.read(toc_c)))
    heap = hsize + toc_c

    def walk(node, prefix):
        for fe in node.findall("file"):
            name = prefix + (fe.findtext("name") or "")
            data = fe.find("data")
            if data is not None:
                enc = data.find("encoding")
                yield (name,
                       heap + int(data.findtext("offset")),
                       int(data.findtext("length")),
                       enc.get("style") if enc is not None else "")
            yield from walk(fe, name + "/")

    yield from walk(toc.find("toc"), "")


def read_member(f, off, length, enc):
    f.seek(off)
    raw = f.read(length)
    if "gzip" in enc:
        return zlib.decompress(raw)
    if "bzip2" in enc:
        import bz2
        return bz2.decompress(raw)
    return raw


def safe_join(root, rel):
    rel = rel.lstrip("/")
    while rel.startswith("./"):
        rel = rel[2:]
    out = os.path.realpath(os.path.join(root, rel))
    if out != root and not out.startswith(root + os.sep):
        die("refusing to write outside destination: %r" % rel)
    return out


def cpio_extract(stream, dest, prefixes):
    dest = os.path.realpath(dest)
    count = 0
    while True:
        magic = stream.read(6)
        if len(magic) < 6:
            break
        if magic == b"070707":            # odc (portable ASCII)
            h = stream.read(70)
            mode = int(h[12:18], 8)
            namesize = int(h[53:59], 8)
            filesize = int(h[59:70], 8)
            name = stream.read(namesize)[:-1].decode("utf-8", "replace")
            pad_name = pad_data = 0
        elif magic in (b"070701", b"070702"):  # newc
            h = stream.read(104)
            mode = int(h[8:16], 16)
            filesize = int(h[48:56], 16)
            namesize = int(h[88:96], 16)
            name = stream.read(namesize)[:-1].decode("utf-8", "replace")
            pad_name = (4 - (110 + namesize) % 4) % 4
            pad_data = (4 - filesize % 4) % 4
        else:
            die("unsupported cpio header %r" % magic)
        stream.read(pad_name)
        if name == "TRAILER!!!":
            break
        data = stream.read(filesize)
        stream.read(pad_data)

        rel = name
        while rel.startswith("./"):
            rel = rel[2:]
        if prefixes and not any(rel.startswith(p) for p in prefixes):
            continue
        out = safe_join(dest, rel)
        if stat.S_ISDIR(mode):
            os.makedirs(out, exist_ok=True)
        elif stat.S_ISLNK(mode):
            os.makedirs(os.path.dirname(out), exist_ok=True)
            if os.path.lexists(out):
                os.remove(out)
            target = data.decode()
            if os.path.isabs(target):
                die("refusing absolute symlink %r -> %r" % (rel, target))
            os.symlink(target, out)
        elif stat.S_ISREG(mode):
            os.makedirs(os.path.dirname(out), exist_ok=True)
            with open(out, "wb") as o:
                o.write(data)
            os.chmod(out, 0o755 if mode & 0o111 else 0o644)
            count += 1
    return count


def main():
    if len(sys.argv) < 3:
        die("usage: unitypkg.py <file.pkg> <dest-dir> [prefix ...]")
    pkg, dest, prefixes = sys.argv[1], sys.argv[2], sys.argv[3:]
    os.makedirs(dest, exist_ok=True)
    with open(pkg, "rb") as f:
        payloads = [m for m in xar_members(f) if m[0].endswith("Payload")]
        if not payloads:
            die("no Payload in package")
        total = 0
        for _name, off, length, enc in payloads:
            blob = read_member(f, off, length, enc)
            if blob[:2] == b"\x1f\x8b":
                stream = gzip.GzipFile(fileobj=io.BytesIO(blob))
            else:
                stream = io.BytesIO(blob)
            total += cpio_extract(stream, dest, prefixes)
    if total == 0:
        die("nothing extracted (prefix mismatch?)")
    print("extracted %d files" % total)


if __name__ == "__main__":
    main()
