"""Read-only checks for Glutkern Core on Godot 4.8 and unencrypted PCK v4."""
import hashlib
from pathlib import Path
import re
import struct
import sys
import zipfile

def require(ok, message):
    if not ok:
        raise ValueError(message)


def pck(data):
    magic, version, major, minor, patch, flags, base, index = struct.unpack_from("<4sIIIIIQQ", data)
    require((magic, version, major, minor, patch, flags) == (b"GDPC", 4, 4, 8, 0, 2), "unexpected PCK format")
    require(112 <= base < index < len(data), "PCK bounds")
    count, = struct.unpack_from("<I", data, index)

    require(300<count<700, "PCK count")
    files = {}
    pos = index + 4
    for _ in range(count):
        size, = struct.unpack_from("<I", data, pos)
        pos += 4
        require(0 < size < 256 and size % 4 == 0, "name length")
        path = data[pos:pos+size].rstrip(b"\0").decode()
        pos += size
        offset, length, digest, opts = struct.unpack_from("<QQ16sI", data, pos)
        pos += 36
        start = base + offset
        require(path not in files and opts == 0 and start+length <= index, f"entry {path}")
        payload = data[start:start+length]
        require(hashlib.md5(payload, usedforsecurity=False).digest() == digest, f"engine checksum {path}")
        files[path] = payload
    require(pos == len(data), "unexpected suffix")
    return files
