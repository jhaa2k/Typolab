"""Verify complete APK ZIP streams, essential entries and ABI before publishing."""
import pathlib
import sys
import zipfile

REQUIRED = {"AndroidManifest.xml", "classes.dex", "resources.arsc",
            "lib/arm64-v8a/libflutter.so"}

def verify(path):
    path = pathlib.Path(path)
    if not path.is_file() or path.stat().st_size == 0:
        raise ValueError(f"Missing or empty APK: {path}")
    with zipfile.ZipFile(path) as apk:
        entries = set(apk.namelist())
        missing = REQUIRED - entries
        if missing:
            raise ValueError(f"{path}: missing entries {sorted(missing)}")
        if path.name == "TypoLab-arm64-v8a.apk":
            abis = {n.split("/")[1] for n in entries
                    if n.startswith("lib/") and n.endswith(".so")}
            if abis != {"arm64-v8a"}:
                raise ValueError(f"{path}: unexpected native ABIs {abis}")
        bad = apk.testzip()
        if bad is not None:
            raise ValueError(f"{path}: CRC mismatch in {bad}")
        for name in REQUIRED:
            if apk.getinfo(name).file_size == 0:
                raise ValueError(f"{path}: empty entry {name}")
    print(f"OK: {path} ({path.stat().st_size:,} bytes)")

if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit("usage: verify_apks.py APK [APK ...]")
    for arg in sys.argv[1:]:
        verify(arg)
