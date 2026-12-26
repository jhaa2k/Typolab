#!/usr/bin/env python3
"""Android 11 real UI acceptance: default text design → SVG vectors → file."""
import pathlib
import re
import subprocess
import time
import xml.etree.ElementTree as ET

def adb(*args, timeout=30):
    return subprocess.check_output(["adb", *args], text=True, timeout=timeout).strip()

def tree():
    adb("shell", "uiautomator", "dump", "/sdcard/typolab-export-check.xml", timeout=30)
    return ET.fromstring(adb("shell", "cat", "/sdcard/typolab-export-check.xml"))

def tap(label, *, contains=False, retries=12):
    for _ in range(retries):
        try:
            root=tree()
            choices=[]
            for node in root.iter("node"):
                values=[node.get("text",""),node.get("content-desc","")]
                if not any((label.lower() in x.lower() if contains else label.lower() == x.lower()) for x in values):
                    continue
                coords=[int(n) for n in re.findall(r"\d+",node.get("bounds",""))]
                if len(coords)==4 and coords[2]>coords[0] and coords[3]>coords[1] and node.get("enabled")=="true":
                    choices.append(coords)
            if choices:
                x1,y1,x2,y2=choices[0]
                adb("shell","input","tap",str((x1+x2)//2),str((y1+y2)//2))
                time.sleep(.8)
                return
        except (subprocess.SubprocessError,ET.ParseError):
            pass
        time.sleep(1)
    print(adb("shell","cat","/sdcard/typolab-export-check.xml"))
    raise RuntimeError(f"Cannot find UI action: {label}")

def files():
    return set(adb("shell","find","/sdcard/Download/TypoLab","-maxdepth","1","-name","*.svg").splitlines()) if subprocess.run(["adb","shell","test","-d","/sdcard/Download/TypoLab"]).returncode==0 else set()

before=files()
tap("Export")
tap("PNG",contains=True)
tap("SVG · vectors")
tap("Save",contains=True)
new=set()
for _ in range(45):
    new=files()-before
    if new: break
    time.sleep(1)
if not new:
    raise RuntimeError("No SVG file saved by real Android export")
path=sorted(new)[0]
local=pathlib.Path("typolab-native-outline-smoke.svg")
adb("pull",path,str(local))
doc=ET.parse(local)
ns={"svg":"http://www.w3.org/2000/svg"}
paths=doc.findall(".//svg:path",ns)
assert len(paths)>=2, "Default text design did not produce both vector text layers"
assert not doc.findall(".//svg:image",ns), "Raster image embedded in vector export"
assert not doc.findall(".//svg:text",ns), "Text not converted into font-independent outlines"
assert all(p.get("d","").startswith("M") and "Z" in p.get("d","") and len(p.get("d",""))>100 for p in paths), "Glyph contours missing"
print(f"Android 11 real SVG export verified: {len(paths)} independent vector paths, no raster images or live text; {local.stat().st_size} bytes")
