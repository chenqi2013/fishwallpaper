#!/usr/bin/env python3
"""Map AAPT2 protobuf output and freshly compiled DEX into a bundle base module."""
from pathlib import Path
import sys
import zipfile


def main():
    resources, dex_dir, output = map(Path, sys.argv[1:])
    with zipfile.ZipFile(resources) as source, zipfile.ZipFile(
        output, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6
    ) as target:
        names = set(source.namelist())
        if not {"AndroidManifest.xml", "resources.pb"} <= names:
            raise ValueError("AAPT2 output must contain a protobuf manifest and resource table")
        for name in sorted(names):
            if name.endswith("/"):
                continue
            if name == "AndroidManifest.xml":
                dest = "manifest/AndroidManifest.xml"
            elif name == "resources.pb" or name.startswith(("res/", "assets/", "lib/")):
                dest = name
            else:
                raise ValueError(f"Unexpected AAPT2 output: {name}")
            target.writestr(dest, source.read(name))
        dex_files = sorted(dex_dir.glob("classes*.dex"))
        if not dex_files or dex_files[0].name != "classes.dex":
            raise ValueError("Missing classes.dex")
        for dex in dex_files:
            target.write(dex, "dex/" + dex.name)


if __name__ == "__main__":
    main()
