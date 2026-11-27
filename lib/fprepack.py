#!/usr/bin/env python3
"""Turn Facepunch.Steamworks.Win64.dll into its Linux (Posix) equivalent.

Facepunch.Steamworks is compiled per platform. The only ABI difference
between the Win64 and Posix builds is ``Platform.StructPlatformPackSize``:
callback structs are declared ``[StructLayout(Pack = 8)]`` on Windows and
``Pack = 4`` on Linux/macOS, which matches how the Steamworks SDK itself
packs callbacks (VALVE_CALLBACK_PACK_LARGE vs _SMALL). Without this fix,
fields such as the CSteamID in ``UserStatsReceived_t`` are read from the
wrong offset on Linux.

This script rewrites the PackingSize column of every ClassLayout row that
says 8 to 4, by parsing the ECMA-335 metadata tables directly (stdlib
only). Nothing else in the assembly is touched.

Usage: fprepack.py <in.dll> <out.dll>
"""
import struct
import sys


def die(msg):
    sys.stderr.write("fprepack: %s\n" % msg)
    sys.exit(1)


def rva_to_off(sections, rva):
    for va, vsize, raw, rawsize in sections:
        if va <= rva < va + max(vsize, rawsize):
            return raw + (rva - va)
    die("RVA 0x%x not in any section" % rva)


def main():
    if len(sys.argv) != 3:
        die("usage: fprepack.py <in.dll> <out.dll>")
    data = bytearray(open(sys.argv[1], "rb").read())

    # --- PE headers -------------------------------------------------------
    pe = struct.unpack_from("<I", data, 0x3C)[0]
    if data[pe:pe + 4] != b"PE\0\0":
        die("not a PE file")
    nsect, = struct.unpack_from("<H", data, pe + 6)
    optsize, = struct.unpack_from("<H", data, pe + 20)
    opt = pe + 24
    magic, = struct.unpack_from("<H", data, opt)
    ddir = opt + (112 if magic == 0x20B else 96)
    clr_rva, _ = struct.unpack_from("<II", data, ddir + 14 * 8)
    sections = []
    for i in range(nsect):
        s = opt + optsize + 40 * i
        vsize, va, rawsize, raw = struct.unpack_from("<IIII", data, s + 8)
        sections.append((va, vsize, raw, rawsize))

    # --- CLI header and metadata root ---------------------------------------
    cli = rva_to_off(sections, clr_rva)
    md_rva, _ = struct.unpack_from("<II", data, cli + 8)
    md = rva_to_off(sections, md_rva)
    if struct.unpack_from("<I", data, md)[0] != 0x424A5342:
        die("bad metadata signature")
    vlen, = struct.unpack_from("<I", data, md + 12)
    p = md + 16 + vlen
    nstreams, = struct.unpack_from("<H", data, p + 2)
    p += 4
    tables_off = None
    for _ in range(nstreams):
        off, _size = struct.unpack_from("<II", data, p)
        end = data.index(b"\0", p + 8)
        name = data[p + 8:end].decode()
        p = (end + 1 + 3) & ~3
        if name in ("#~", "#-"):
            tables_off = md + off
    if tables_off is None:
        die("no #~ stream")

    # --- table stream header -------------------------------------------------
    heap_sizes = data[tables_off + 6]
    valid, = struct.unpack_from("<Q", data, tables_off + 8)
    p = tables_off + 24
    rows = [0] * 64
    for t in range(64):
        if valid >> t & 1:
            rows[t], = struct.unpack_from("<I", data, p)
            p += 4
    if heap_sizes & 0x40:
        p += 4  # extra data
    S = 4 if heap_sizes & 1 else 2  # string heap index
    G = 4 if heap_sizes & 2 else 2  # guid heap index
    B = 4 if heap_sizes & 4 else 2  # blob heap index

    def idx(t):
        return 2 if rows[t] < 0x10000 else 4

    def coded(bits, tables):
        m = max(rows[t] for t in tables if t is not None)
        return 2 if m < (1 << (16 - bits)) else 4

    resolution_scope = coded(2, [0x00, 0x1A, 0x23, 0x01])
    typedef_or_ref = coded(2, [0x02, 0x01, 0x1B])
    member_ref_parent = coded(3, [0x02, 0x01, 0x1A, 0x06, 0x1B])
    has_constant = coded(2, [0x04, 0x08, 0x17])
    has_custom_attr = coded(5, [0x06, 0x04, 0x01, 0x02, 0x08, 0x09, 0x0A, 0x00,
                                0x0E, 0x17, 0x14, 0x11, 0x1A, 0x1B, 0x20, 0x23,
                                0x26, 0x27, 0x28, 0x2A, 0x2C, 0x2B])
    custom_attr_type = coded(3, [0x06, 0x0A])
    has_field_marshal = coded(1, [0x04, 0x08])
    has_decl_security = coded(2, [0x02, 0x06, 0x20])

    row_size = {
        0x00: 2 + S + G + G + G,                          # Module
        0x01: resolution_scope + S + S,                   # TypeRef
        0x02: 4 + S + S + typedef_or_ref + idx(0x04) + idx(0x06),  # TypeDef
        0x03: idx(0x04),                                  # FieldPtr
        0x04: 2 + S + B,                                  # Field
        0x05: idx(0x06),                                  # MethodPtr
        0x06: 4 + 2 + 2 + S + B + idx(0x08),              # MethodDef
        0x07: idx(0x08),                                  # ParamPtr
        0x08: 2 + 2 + S,                                  # Param
        0x09: idx(0x02) + typedef_or_ref,                 # InterfaceImpl
        0x0A: member_ref_parent + S + B,                  # MemberRef
        0x0B: 2 + has_constant + B,                       # Constant
        0x0C: has_custom_attr + custom_attr_type + B,     # CustomAttribute
        0x0D: has_field_marshal + B,                      # FieldMarshal
        0x0E: 2 + has_decl_security + B,                  # DeclSecurity
    }
    for t in range(0x0F):
        p += rows[t] * row_size[t]

    # --- ClassLayout (0x0F): PackingSize u16, ClassSize u32, Parent idx ------
    cl_size = 2 + 4 + idx(0x02)
    patched = 0
    for r in range(rows[0x0F]):
        off = p + r * cl_size
        pack, = struct.unpack_from("<H", data, off)
        if pack not in (0, 1, 2, 4, 8, 16, 32, 64, 128):
            die("metadata parse error (packing %d)" % pack)
        if pack == 8:
            struct.pack_into("<H", data, off, 4)
            patched += 1

    open(sys.argv[2], "wb").write(data)
    print("repacked %d of %d struct layouts (Pack 8 -> 4)" % (patched, rows[0x0F]))


if __name__ == "__main__":
    main()
