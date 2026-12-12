#!/usr/bin/env python3
"""Verify the actual exported PKG payload, including restored extended attributes."""
import argparse
import importlib.util
import plistlib
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("bundle_attributes", Path(__file__).with_name("macos-bundle-attributes.py"))
attributes = importlib.util.module_from_spec(spec)
spec.loader.exec_module(attributes)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("package", type=Path)
    args = parser.parse_args()
    subprocess.run(["pkgutil", "--check-signature", str(args.package)], check=True)
    with tempfile.TemporaryDirectory(prefix="LivingFish-PackageCheck-") as temp:
        expanded = Path(temp) / "expanded"
        subprocess.run(["pkgutil", "--expand-full", str(args.package), str(expanded)], check=True)
        quarantined = list(attributes.quarantine_paths(expanded))
        assert not quarantined, "Package contains quarantine metadata: " + str(quarantined)
        apps = list(expanded.rglob("LivingFish.app"))
        assert len(apps) == 1, "Missing or duplicate application payload"
        app = apps[0]
        subprocess.run(["codesign", "--verify", "--deep", "--strict", str(app)], check=True)
        entitlements = plistlib.loads(subprocess.check_output(
            ["codesign", "-d", "--entitlements", ":-", str(app)], stderr=subprocess.DEVNULL))
        assert entitlements.get("com.apple.security.app-sandbox") is True
        assert not entitlements.get("com.apple.security.get-task-allow")
        assert entitlements.get("com.apple.application-identifier") == "5PSV6DLA9W.com.anyukang.fishpet"
        info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
        assert info["CFBundleIdentifier"] == "com.anyukang.fishpet"
        print(f"PASS: signed package {info['CFBundleShortVersionString']} ({info['CFBundleVersion']}), sandbox enabled, no quarantine attributes in payload")


if __name__ == "__main__":
    main()
