#!/usr/bin/env python3
"""Checks that text stays readable for any wallpaper hue. Run: python3 matugen/check.py"""
import colorsys, json, subprocess
from concurrent.futures import ThreadPoolExecutor

def rgb(h): return [int(h[i:i + 2], 16) for i in (1, 3, 5)]
def lum(c): return sum(w * (v / 3294.6 if v <= 10.31 else ((v / 255 + 0.055) / 1.055) ** 2.4) for w, v in zip((0.2126, 0.7152, 0.0722), c))
def contrast(a, b): hi, lo = sorted((lum(a), lum(b)), reverse=True); return (hi + 0.05) / (lo + 0.05)
def over_white(c, alpha): return [v * alpha + 255 * (1 - alpha) for v in c]

def palette(hue):
    source = "#" + "".join(f"{round(v * 255):02x}" for v in colorsys.hls_to_rgb(hue / 360, 0.5, 0.6))
    out = subprocess.run(["matugen", "color", "hex", source, "-m", "dark", "--dry-run", "--json", "hex", "-q"], capture_output=True, text=True, check=True).stdout
    colors = json.loads(out)["colors"]
    return hue, lambda name: rgb(colors[name]["default"]["color"])

def worst(p):
    hue, c = p
    panel = over_white(c("surface"), 0.82)
    return min((contrast(c("on_surface"), panel), hue, "light on glass-panel over white"),
               (contrast(c("on_surface_variant"), panel), hue, "muted on glass-panel over white"),
               (contrast(c("outline_variant"), c("on_surface")), hue, "lightMuted on light"),
               (contrast(c("outline"), c("surface")), hue, "terminal grey on ink"),
               (contrast(c("on_primary"), c("primary")), hue, "dawnText on dawn"))

with ThreadPoolExecutor(6) as pool:
    ratio, hue, pair = min(map(worst, pool.map(palette, range(0, 360, 30))))
print(f"lowest contrast {ratio:.1f}:1 ({pair}, hue {hue})")
assert ratio >= 4.5
