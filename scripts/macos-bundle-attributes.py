#!/usr/bin/env python3
"""Check/clean quarantine metadata on this project's build artifacts, before signing."""
import argparse
import ctypes
import os
from pathlib import Path

QUARANTINE = b"com.apple.quarantine"
libc = ctypes.CDLL("/usr/lib/libSystem.B.dylib", use_errno=True)
libc.listxattr.argtypes = [ctypes.c_char_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.c_int]
libc.listxattr.restype = ctypes.c_ssize_t
libc.removexattr.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_int]
libc.removexattr.restype = ctypes.c_int


def has_quarantine(path):
    name = os.fsencode(path)
    length = libc.listxattr(name, None, 0, 1)  # XATTR_NOFOLLOW
    if length < 0:
        raise OSError(ctypes.get_errno(), os.strerror(ctypes.get_errno()), str(path))
    if not length:
        return False
    buffer = ctypes.create_string_buffer(length)
    count = libc.listxattr(name, buffer, length, 1)
    if count < 0:
        raise OSError(ctypes.get_errno(), os.strerror(ctypes.get_errno()), str(path))
    return QUARANTINE in buffer.raw[:count].split(b"\0")


def quarantine_paths(root):
    root = Path(root)
    if not root.exists():
        raise FileNotFoundError(root)
    yield from (p for p in [root, *root.rglob("*")] if has_quarantine(p))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--clean", action="store_true")
    parser.add_argument("paths", nargs="+", type=Path)
    args = parser.parse_args()
    found = [p for root in args.paths for p in quarantine_paths(root)]
    if args.clean:
        for path in found:
            if libc.removexattr(os.fsencode(path), QUARANTINE, 1) != 0:
                raise OSError(ctypes.get_errno(), os.strerror(ctypes.get_errno()), str(path))
        assert not any(p for root in args.paths for p in quarantine_paths(root))
        print(f"PASS: removed quarantine metadata from {len(found)} build paths")
    elif found:
        parser.exit(1, "Quarantine metadata found:\n" + "\n".join(map(str, found)) + "\n")
    else:
        print("PASS: no quarantine metadata in build artifacts")


if __name__ == "__main__":
    main()
