#!/usr/bin/env python3
"""Stage the exact unsigned HAP embedded in the OHOS APP package."""
import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import zipfile

BUNDLE_NAME = "com.azurekiln.netrix"


def fail(message: str) -> None:
    raise SystemExit(f"::error::{message}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--output-dir", type=Path, required=True)
    args = parser.parse_args()
    roots = [Path("build/ohos"), Path("netrix_ohos/build"), Path("ohos/build")]
    candidates = sorted({path.resolve() for root in roots if root.exists()
                         for path in root.rglob("*.app") if path.is_file() and not path.is_symlink()})
    unsigned = [path for path in candidates
                if path.name.lower().endswith("-unsigned.app")]
    if not unsigned:
        fail(f"No unsigned APP package found; candidates: {candidates}")
    hashes = {hashlib.sha256(path.read_bytes()).hexdigest() for path in unsigned}
    if len(hashes) != 1:
        fail(f"Found divergent unsigned APP packages: {unsigned}")
    source = unsigned[0]
    try:
        with zipfile.ZipFile(source) as archive:
            broken = archive.testzip()
            if broken:
                fail(f"APP archive CRC failure at {broken}")
            hap_members = [name for name in archive.namelist()
                           if PurePosixPath(name).suffix.lower() == ".hap"]
            if len(hap_members) != 1:
                fail(f"APP must contain exactly one HAP; found {hap_members}")
            hap_bytes = archive.read(hap_members[0])
    except (OSError, zipfile.BadZipFile) as error:
        fail(f"Invalid APP package {source}: {error}")
    try:
        import io
        with zipfile.ZipFile(io.BytesIO(hap_bytes)) as hap:
            broken = hap.testzip()
            if broken:
                fail(f"Nested HAP archive CRC failure at {broken}")
            if "module.json" not in hap.namelist():
                fail("Nested HAP does not contain module.json")
            module = json.loads(hap.read("module.json"))
    except (OSError, ValueError, zipfile.BadZipFile) as error:
        fail(f"Invalid HAP inside APP: {error}")
    if module.get("app", {}).get("bundleName") != BUNDLE_NAME:
        fail(f"HAP bundleName is {module.get('app', {}).get('bundleName')!r}, expected {BUNDLE_NAME}")
    args.output_dir.mkdir(parents=True, exist_ok=True)
    app_path = args.output_dir / "netrix-ohos-arm64-unsigned.app"
    hap_path = args.output_dir / "netrix-ohos-arm64-unsigned.hap"
    app_path.write_bytes(source.read_bytes())
    hap_path.write_bytes(hap_bytes)
    lines = []
    for path in (app_path, hap_path):
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        lines.append(f"{digest}  {path.name}")
        print(f"PASS {path.name} ({path.stat().st_size} bytes, SHA-256 {digest})")
    (args.output_dir / "SHA256SUMS").write_text("\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
