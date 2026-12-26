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

def open_export():
    try:
        tap("Export artwork",contains=True,retries=4)
    except RuntimeError:
        # Older Flutter semantics exposed the header icon as an unlabeled
        # Android button. Recover the real final header action by the title's
        # bounds and the observed adjacent buttons (Undo, Redo, Command search, Export;
        # Deselect appears before Export on wider devices).
        root=tree()
        title=next((n for n in root.iter("node") if "TypoLab" in n.get("content-desc","") and "Untitled design" in n.get("content-desc","")),None)
        if title is None: raise
        title_rect=[int(v) for v in re.findall(r"\d+",title.get("bounds",""))]
        buttons=[]
        for n in root.iter("node"):
            if n.get("class")!="android.widget.Button": continue
            rect=[int(v) for v in re.findall(r"\d+",n.get("bounds",""))]
            if len(rect)==4 and rect[0]>=title_rect[2] and rect[1]<=title_rect[1] and rect[3]>=title_rect[3] and rect[2]>rect[0]:
                buttons.append((rect,n))
        buttons.sort(key=lambda pair:pair[0][0])
        if len(buttons) not in (4,5) or buttons[-1][1].get("enabled")!="true": raise
        x1,y1,x2,y2=buttons[-1][0]
        adb("shell","input","tap",str((x1+x2)//2),str((y1+y2)//2))
        time.sleep(1)

before=files()
open_export()
tap("PNG",contains=True)
tap("SVG · vectors",contains=True)
tap("Save",contains=True)
new=set()
for _ in range(45):
    new=files()-before
    if new: break
    time.sleep(1)
if not new:
    try: print(ET.tostring(tree(),encoding="unicode"))
    except Exception as e: print("UI diagnostic:",e)
    print(adb("logcat","-d","-s","flutter:E","AndroidRuntime:E",timeout=20)[-12000:])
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
