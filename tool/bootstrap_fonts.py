"""Fetch checksum-pinned, OFL-licensed font families before building."""
import hashlib
from pathlib import Path
from urllib.request import urlopen
import time

ROOT = Path(__file__).resolve().parents[1]
TARGET = ROOT / "assets/fonts/poppins"
BASE = "https://raw.githubusercontent.com/google/fonts/7085eb89a950e85db5b166b7a58d414544b4140c/ofl/poppins/"
FILES = [
    {
        "name": "OFL.txt",
        "sha": "76df3b565672e3248a5715339d092d4cb6c75019",
        "size": 4385
    },
    {
        "name": "Poppins-Black.ttf",
        "sha": "6612e5228fcdeabd840f4ca17de889ca447e22f4",
        "size": 153440
    },
    {
        "name": "Poppins-BlackItalic.ttf",
        "sha": "71a50d9ce6d2a04bb2c2aa20129485ba25a32b91",
        "size": 174116
    },
    {
        "name": "Poppins-Bold.ttf",
        "sha": "1982f38ab21303459aa1155265052ca599fa58d1",
        "size": 155996
    },
    {
        "name": "Poppins-BoldItalic.ttf",
        "sha": "43b6b9ee30852f1d94110403de25671e5533698e",
        "size": 179108
    },
    {
        "name": "Poppins-ExtraBold.ttf",
        "sha": "167667d203d98f5b27c3ff58d486eea9c5287fe4",
        "size": 154836
    },
    {
        "name": "Poppins-ExtraBoldItalic.ttf",
        "sha": "c81b84a5ab0f5cf4682382fa685d4c5e0901986a",
        "size": 176468
    },
    {
        "name": "Poppins-ExtraLight.ttf",
        "sha": "713d9e0bab2b8d1558d7892c537fdfd0129e6aa6",
        "size": 163568
    },
    {
        "name": "Poppins-ExtraLightItalic.ttf",
        "sha": "4dbabd4e635131f74bc44b9e93f4f0a5d0d19c32",
        "size": 188748
    },
    {
        "name": "Poppins-Italic.ttf",
        "sha": "8631652654966ed9fe10bd5b6cda0d8337866117",
        "size": 184544
    },
    {
        "name": "Poppins-Light.ttf",
        "sha": "931ae8fdc6a32eaa6666f31343f5cd37e74954a4",
        "size": 161936
    },
    {
        "name": "Poppins-LightItalic.ttf",
        "sha": "edb975b0bb45d41a037ef95b294d5cab24e92932",
        "size": 186976
    },
    {
        "name": "Poppins-Medium.ttf",
        "sha": "a590f5c3e4902a7cb10f4bbc5da0e65e667f7950",
        "size": 158576
    },
    {
        "name": "Poppins-MediumItalic.ttf",
        "sha": "75011beeb5f0c7450f83639e16b54f68f7685f9f",
        "size": 183012
    },
    {
        "name": "Poppins-Regular.ttf",
        "sha": "0bda228ade88b0bb5aac7da2c881d0c3f64d0817",
        "size": 160316
    },
    {
        "name": "Poppins-SemiBold.ttf",
        "sha": "c30ad104723a0e6e00e54768626cb02c5fdf6aee",
        "size": 157312
    },
    {
        "name": "Poppins-SemiBoldItalic.ttf",
        "sha": "a1352f273bfa694d7b2c9c1fd65ba9e4de380830",
        "size": 181108
    },
    {
        "name": "Poppins-Thin.ttf",
        "sha": "92f799718d8c9882252b57d3778010b253dcf38e",
        "size": 163672
    },
    {
        "name": "Poppins-ThinItalic.ttf",
        "sha": "d7353bd6b8795ac4bf9980741e95cac0eda53a51",
        "size": 189552
    }
]
TARGET.mkdir(parents=True, exist_ok=True)
def valid(data, entry):
    return len(data) == entry["size"] and hashlib.sha1(("blob %d\0" % len(data)).encode()+data).hexdigest() == entry["sha"]
for entry in FILES:
    dest = TARGET / entry["name"]
    if dest.exists() and valid(dest.read_bytes(),entry):
        continue
    for attempt in range(3):
        try:
            with urlopen(BASE+entry["name"], timeout=30) as response:
                data=response.read(entry["size"]+1)
            if not valid(data,entry):
                raise ValueError("Font checksum mismatch: "+entry["name"])
            dest.write_bytes(data)
            break
        except Exception:
            if attempt == 2: raise
            time.sleep(2**attempt)
print("Verified 18 Poppins styles and OFL license.")

# Prepare the rest of the offline catalog at build time, never at app runtime.
import json
import os
from concurrent.futures import ThreadPoolExecutor
from urllib.parse import quote

manifest = json.loads((ROOT / "tool/font_catalog.json").read_text(encoding="utf-8"))
library = ROOT / "assets/fonts/library"
licenses = library / "licenses"
licenses.mkdir(parents=True, exist_ok=True)
source = f"https://raw.githubusercontent.com/google/fonts/{manifest['commit']}/"

def install(entry_and_target):
    entry, target = entry_and_target
    dest = target / entry["file"]
    if dest.exists() and valid(dest.read_bytes(), entry):
        return
    temporary = dest.with_name(f".{dest.name}.{os.getpid()}.download")
    try:
        for attempt in range(4):
            try:
                with urlopen(source + quote(entry["path"]), timeout=45) as response:
                    data = response.read(entry["size"] + 1)
                if not valid(data, entry):
                    raise ValueError("Font checksum mismatch: " + entry["path"])
                temporary.write_bytes(data)
                temporary.replace(dest)
                return
            except Exception:
                if attempt == 3:
                    raise
                time.sleep(2**attempt)
    finally:
        temporary.unlink(missing_ok=True)

assets = []
for family in manifest["families"]:
    assets.append((family["license"], licenses))
    assets.extend((face, library) for face in family["faces"])
with ThreadPoolExecutor(max_workers=12) as pool:
    list(pool.map(install, assets))
print(f"Verified {len(manifest['families'])} additional offline font families and OFL licenses.")
