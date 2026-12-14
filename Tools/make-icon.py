#!/usr/bin/env python3
"""Draws the AMS Backup Manager app icon: white hand-drawn shield + circular arrow on flat blue."""
import math, random, json, os
from PIL import Image, ImageDraw

S = 1024
SS = 4                      # supersampling for smooth edges
W = 54 * SS
BLUE = (0x2A, 0x5F, 0xB8)
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "App", "Resources", "Assets.xcassets")
SET = os.path.join(ROOT, "AppIcon.appiconset")
rnd = random.Random(7)

def wobble(pts, amp):
    """Smooth low-frequency wobble along a polyline."""
    n = len(pts)
    ph = [rnd.uniform(0, 6.28) for _ in range(3)]
    out = []
    for i, (x, y) in enumerate(pts):
        t = i / n * 6.2832
        d = amp * (math.sin(2 * t + ph[0]) * .6 + math.sin(5 * t + ph[1]) * .3 + math.sin(9 * t + ph[2]) * .1)
        out.append((x + d, y + d * .7))
    return out

def bez(p0, p1, p2, p3, n=60):
    return [((1-t)**3*p0[0] + 3*(1-t)**2*t*p1[0] + 3*(1-t)*t**2*p2[0] + t**3*p3[0],
             (1-t)**3*p0[1] + 3*(1-t)**2*t*p1[1] + 3*(1-t)*t**2*p2[1] + t**3*p3[1]) for t in [i/n for i in range(n+1)]]

def stroke(d, pts):
    d.line(pts, fill="white", width=W, joint="curve")
    r = W / 2
    for p in (pts[0], pts[-1]):
        d.ellipse([p[0]-r, p[1]-r, p[0]+r, p[1]+r], fill="white")
    for p in pts[1:-1:3]:
        d.ellipse([p[0]-r, p[1]-r, p[0]+r, p[1]+r], fill="white")

img = Image.new("RGB", (S*SS, S*SS), BLUE)
d = ImageDraw.Draw(img)
k = SS
cx = 512
# shield: closed path, centred at x=512, spanning about y 150..880
top, sh_top, sides, bottom = 150, 215, 215, 880
pts = []
pts += bez((cx, top), (cx-90, sh_top-20), (cx-200, sh_top-10), (cx-300, sh_top+10))   # top-left shoulder
pts += bez((cx-300, sh_top+10), (cx-300, 430), (cx-305, 560), (cx-285, 600))          # left side
pts += bez((cx-285, 600), (cx-240, 730), (cx-120, 820), (cx, bottom))                 # left to point
pts += bez((cx, bottom), (cx+120, 820), (cx+240, 730), (cx+285, 600))                 # point to right
pts += bez((cx+285, 600), (cx+305, 560), (cx+300, 430), (cx+300, sh_top+10))          # right side
pts += bez((cx+300, sh_top+10), (cx+200, sh_top-10), (cx+90, sh_top-20), (cx, top-2)) # top-right shoulder
pts = wobble(pts, 7)
pts = [(x*k, y*k) for x, y in pts]
stroke(d, pts)

# circular arrow: ~270 degrees, centre (512, 520), radius 150
ccx, ccy, R = 520, 485, 160
start, end = -70, 185          # degrees, going clockwise on screen (increasing angle)
arc = []
n = 90
for i in range(n+1):
    a = math.radians(start + (end-start)*i/n)
    arc.append((ccx + R*math.cos(a), ccy + R*math.sin(a)))
arc = wobble(arc, 3)
# arrowhead at the end, pointing along the tangent
a = math.radians(end)
tip = (ccx + R*math.cos(a), ccy + R*math.sin(a))
tx, ty = -math.sin(a), math.cos(a)      # tangent (clockwise)
nx, ny = math.cos(a), math.sin(a)       # outward normal
L = 95
tip2 = (tip[0] + tx*14, tip[1] + ty*14)
h1 = (tip2[0] - tx*L + nx*L*0.75, tip2[1] - ty*L + ny*L*0.75)
h2 = (tip2[0] - tx*L - nx*L*0.75, tip2[1] - ty*L - ny*L*0.75)
stroke(d, [(x*k, y*k) for x, y in arc])
stroke(d, [(x*k, y*k) for x, y in [h1, tip2, h2]])

img = img.resize((S, S), Image.LANCZOS).convert("RGB")
os.makedirs(SET, exist_ok=True)
img.save(os.path.join(SET, "icon-1024.png"))

# macOS sizes
images = [{"filename": "icon-1024.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}]
for base in (16, 32, 128, 256, 512):
    for scale in (1, 2):
        px = base * scale
        name = f"mac-{base}@{scale}x.png"
        img.resize((px, px), Image.LANCZOS).convert("RGB").save(os.path.join(SET, name))
        images.append({"filename": name, "idiom": "mac", "scale": f"{scale}x", "size": f"{base}x{base}"})
json.dump({"images": images, "info": {"author": "xcode", "version": 1}}, open(os.path.join(SET, "Contents.json"), "w"), indent=2)

json.dump({"info": {"author": "xcode", "version": 1}}, open(os.path.join(ROOT, "Contents.json"), "w"), indent=2)
acc = os.path.join(ROOT, "AccentColor.colorset"); os.makedirs(acc, exist_ok=True)
def col(r, g, b): return {"color-space": "srgb", "components": {"red": f"{r/255:.3f}", "green": f"{g/255:.3f}", "blue": f"{b/255:.3f}", "alpha": "1.000"}}
json.dump({"colors": [
    {"idiom": "universal", "color": col(0x2A, 0x5F, 0xB8)},
    {"idiom": "universal", "appearances": [{"appearance": "luminosity", "value": "dark"}], "color": col(0x5B, 0x8D, 0xEF)},
], "info": {"author": "xcode", "version": 1}}, open(os.path.join(acc, "Contents.json"), "w"), indent=2)
print("ok")
