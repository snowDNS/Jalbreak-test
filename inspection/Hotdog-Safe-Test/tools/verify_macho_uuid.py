#!/usr/bin/env python3
"""Read-only Mach-O LC_UUID and SHA-256 verifier.

Supports thin 32-bit and 64-bit Mach-O images in either byte order.
It deliberately does not unpack IPSWs or dyld caches; pass an already
extracted Mach-O file (for example, libcopyfile.dylib).
"""
from __future__ import annotations

import argparse
import hashlib
import json
import struct
import sys
import uuid
from pathlib import Path

# magic bytes -> (endianness, header format, header size)
MAGICS = {
    b"\xce\xfa\xed\xfe": ("<", "IiiIIII", 28),  # MH_MAGIC
    b"\xcf\xfa\xed\xfe": ("<", "IiiIIIII", 32), # MH_MAGIC_64
    b"\xfe\xed\xfa\xce": (">", "IiiIIII", 28),
    b"\xfe\xed\xfa\xcf": (">", "IiiIIIII", 32),
}
LC_UUID = 0x1B


def inspect_macho(data: bytes) -> dict:
    if len(data) < 28:
        raise ValueError("file is too small to contain a Mach-O header")
    magic = data[:4]
    if magic not in MAGICS:
        raise ValueError(
            "unsupported file: expected a thin Mach-O image; "
            "extract the library from the dyld cache first"
        )
    endian, header_format, header_size = MAGICS[magic]
    header = struct.unpack_from(endian + header_format, data, 0)
    ncmds = header[4]
    sizeofcmds = header[5]
    commands_end = header_size + sizeofcmds
    if commands_end > len(data):
        raise ValueError("load-command area extends beyond end of file")

    offset = header_size
    found = []
    for _ in range(ncmds):
        if offset + 8 > commands_end:
            raise ValueError("truncated load-command header")
        cmd, cmdsize = struct.unpack_from(endian + "II", data, offset)
        if cmdsize < 8 or offset + cmdsize > commands_end:
            raise ValueError("invalid load-command size")
        if cmd == LC_UUID:
            if cmdsize < 24:
                raise ValueError("LC_UUID command is shorter than 24 bytes")
            found.append(str(uuid.UUID(bytes=data[offset + 8:offset + 24])).upper())
        offset += cmdsize

    if offset != commands_end:
        raise ValueError("load-command sizes do not match sizeofcmds")
    if not found:
        raise ValueError("no LC_UUID command found")
    if len(set(found)) != 1:
        raise ValueError("multiple conflicting LC_UUID commands found")
    return {"uuid": found[0], "is_64_bit": header_size == 32, "n_load_commands": ncmds}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("macho", type=Path, help="path to extracted Mach-O file")
    parser.add_argument(
        "--expected-uuid",
        default="C6A37537FCD93962A7298C3AF3704D51",
        help="expected UUID (default: observed iPhone 12 beta 1 UUID)",
    )
    args = parser.parse_args()

    try:
        expected = str(uuid.UUID(args.expected_uuid)).upper()
        data = args.macho.read_bytes()
        details = inspect_macho(data)
    except (OSError, ValueError, struct.error) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 2

    actual = details["uuid"]
    result = {
        "file": str(args.macho),
        "size_bytes": len(data),
        "sha256": hashlib.sha256(data).hexdigest(),
        "mach_o_uuid": actual,
        "expected_uuid": expected,
        "uuid_match": actual == expected,
        "is_64_bit": details["is_64_bit"],
        "load_commands": details["n_load_commands"],
        "interpretation": (
            "UUID matches the on-device observation; this does not prove "
            "source provenance, patch status, or vulnerability."
            if actual == expected
            else "UUID does not match the on-device observation."
        ),
    }
    print(json.dumps(result, indent=2))
    return 0 if actual == expected else 1


if __name__ == "__main__":
    raise SystemExit(main())
