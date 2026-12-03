#!/usr/bin/env python3
"""Generates Lanternfall's UI frames, item icons and ground textures from scratch.

Everything is drawn with PIL/numpy, so it is original to this project.
Run from the project root:  python3 tools/generate_art.py
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SS = 4  # supersampling factor
random.seed(11)
np.random.seed(11)

GOLD = (242, 184, 75, 255)
GOLD_DIM = (168, 128, 47, 255)
INK = (8, 18, 24, 255)


def canvas(w, h):
    return Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))


def finish(img, w, h):
    return img.resize((w, h), Image.LANCZOS)


def lerp(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(4))


def gpoly(img, pts, top, bottom, outline=None, ow=2.5):
    """Polygon with a vertical gradient fill and optional outline. pts in final-size pixels."""
    w, h = img.size
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).polygon([(x * SS, y * SS) for x, y in pts], fill=255)
    ys = [p[1] * SS for p in pts]
    y0, y1 = min(ys), max(ys)
    t = np.clip((np.arange(h) - y0) / max(1.0, (y1 - y0)), 0, 1)[:, None]
    arr = np.zeros((h, w, 4), dtype=np.float32)
    for c in range(4):
        arr[:, :, c] = top[c] + (bottom[c] - top[c]) * t
    layer = Image.fromarray(arr.astype(np.uint8), "RGBA")
    a = np.array(mask, dtype=np.float32) / 255.0 * (np.array(layer)[:, :, 3] / 255.0)
    layer.putalpha(Image.fromarray((a * 255).astype(np.uint8), "L"))
    img.alpha_composite(layer)
    if outline:
        ImageDraw.Draw(img).line([(x * SS, y * SS) for x, y in pts + [pts[0]]],
                                 fill=outline, width=int(ow * SS), joint="curve")


def glow(img, cx, cy, r, color, strength=0.8):
    w, h = img.size
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.sqrt((xx - cx * SS) ** 2 + (yy - cy * SS) ** 2) / (r * SS)
    a = np.clip(1.0 - d, 0, 1) ** 2 * strength
    layer = np.zeros((h, w, 4), dtype=np.uint8)
    layer[:, :, 0], layer[:, :, 1], layer[:, :, 2] = color[0], color[1], color[2]
    layer[:, :, 3] = (a * 255).astype(np.uint8)
    img.alpha_composite(Image.fromarray(layer, "RGBA"))


def circle(img, cx, cy, r, top, bottom, outline=None, ow=2.5):
    pts = [(cx + math.cos(a) * r, cy + math.sin(a) * r) for a in np.linspace(0, math.tau, 40, endpoint=False)]
    gpoly(img, pts, top, bottom, outline, ow)


def rot(img, deg):
    return img.rotate(deg, resample=Image.BICUBIC, center=(img.size[0] / 2, img.size[1] / 2))


STEEL = ((226, 240, 248, 255), (140, 165, 185, 255))
DARK = (14, 24, 30, 255)
BROWN = ((120, 84, 52, 255), (70, 46, 28, 255))
AMBER = ((255, 226, 140, 255), (232, 160, 50, 255))


# ------------------------------------------------------------------ icons

def base_icon():
    return canvas(96, 96)


def icon_wickblade():
    im = base_icon()
    gpoly(im, [(48, 4), (57, 16), (57, 60), (39, 60), (39, 16)], *STEEL, DARK)
    gpoly(im, [(47, 12), (49, 12), (49, 58), (47, 58)], (255, 255, 255, 200), (190, 215, 235, 200))
    gpoly(im, [(24, 60), (72, 60), (70, 68), (26, 68)], *AMBER, DARK)
    gpoly(im, [(43, 68), (53, 68), (53, 82), (43, 82)], *BROWN, DARK)
    glow(im, 48, 88, 14, (255, 190, 80), 0.9)
    circle(im, 48, 88, 6, *AMBER, DARK)
    return finish(rot(im, -35), 96, 96)


def icon_daggers():
    out = canvas(96, 96)
    for ang in (-28, 28):
        im = base_icon()
        gpoly(im, [(48, 14), (55, 24), (55, 56), (41, 56), (41, 24)], *STEEL, DARK)
        gpoly(im, [(32, 56), (64, 56), (62, 62), (34, 62)], (200, 120, 255, 255), (110, 60, 170, 255), DARK)
        gpoly(im, [(44, 62), (52, 62), (52, 76), (44, 76)], *BROWN, DARK)
        circle(im, 48, 80, 5, (210, 150, 255, 255), (120, 70, 180, 255), DARK)
        out.alpha_composite(rot(im, ang))
    return finish(out, 96, 96)


def icon_maul():
    im = base_icon()
    gpoly(im, [(45, 30), (51, 30), (51, 90), (45, 90)], *BROWN, DARK)
    gpoly(im, [(18, 8), (78, 8), (82, 34), (14, 34)], (120, 130, 140, 255), (58, 64, 72, 255), DARK)
    gpoly(im, [(22, 16), (74, 16), (76, 22), (20, 22)], (255, 150, 60, 255), (230, 70, 30, 255))
    glow(im, 48, 20, 30, (255, 120, 40), 0.55)
    return finish(rot(im, -30), 96, 96)


def icon_spear():
    im = base_icon()
    gpoly(im, [(46, 24), (50, 24), (50, 92), (46, 92)], *BROWN, DARK)
    gpoly(im, [(48, 0), (60, 20), (48, 32), (36, 20)], (255, 244, 200, 255), (240, 190, 90, 255), DARK)
    gpoly(im, [(40, 32), (56, 32), (54, 38), (42, 38)], *AMBER, DARK)
    glow(im, 48, 16, 22, (255, 220, 120), 0.6)
    return finish(rot(im, -38), 96, 96)


def icon_greatsword():
    im = base_icon()
    gpoly(im, [(48, 0), (64, 14), (62, 62), (34, 62), (32, 14)], (168, 120, 240, 255), (70, 40, 130, 255), DARK)
    gpoly(im, [(47, 8), (49, 8), (49, 60), (47, 60)], (255, 240, 255, 220), (220, 190, 255, 200))
    gpoly(im, [(18, 62), (78, 62), (74, 71), (22, 71)], *AMBER, DARK)
    gpoly(im, [(42, 71), (54, 71), (54, 86), (42, 86)], *BROWN, DARK)
    circle(im, 48, 90, 6, *AMBER, DARK)
    glow(im, 48, 30, 30, (190, 140, 255), 0.5)
    return finish(rot(im, -35), 96, 96)


def armor_body(top, bottom, trim, shoulders=False, horns=False, glow_c=None):
    im = base_icon()
    if glow_c:
        glow(im, 48, 50, 38, glow_c, 0.5)
    gpoly(im, [(30, 18), (66, 18), (78, 34), (70, 80), (26, 80), (18, 34)], top, bottom, DARK)
    gpoly(im, [(40, 18), (56, 18), (48, 34)], (20, 32, 40, 255), (10, 20, 26, 255), DARK)
    gpoly(im, [(26, 62), (70, 62), (70, 68), (26, 68)], trim, trim, DARK, 1.5)
    gpoly(im, [(44, 34), (52, 34), (52, 80), (44, 80)], lerp(bottom, trim, 0.4), bottom)
    if shoulders:
        gpoly(im, [(12, 30), (34, 22), (36, 40), (14, 46)], lerp(top, (255, 255, 255, 255), 0.2), bottom, DARK)
        gpoly(im, [(84, 30), (62, 22), (60, 40), (82, 46)], lerp(top, (255, 255, 255, 255), 0.2), bottom, DARK)
    if horns:
        gpoly(im, [(34, 20), (24, 4), (40, 14)], trim, trim, DARK, 1.5)
        gpoly(im, [(62, 20), (72, 4), (56, 14)], trim, trim, DARK, 1.5)
    return finish(im, 96, 96)


def charm(gem_top, gem_bottom, glow_c, shape="gem"):
    im = base_icon()
    ImageDraw.Draw(im).arc([20 * SS, 4 * SS, 76 * SS, 60 * SS], 200, 340, fill=(190, 160, 90, 255), width=3 * SS)
    glow(im, 48, 58, 30, glow_c, 0.7)
    gpoly(im, [(36, 44), (60, 44), (66, 54), (48, 84), (30, 54)], (220, 180, 90, 255), (140, 100, 40, 255), DARK)
    if shape == "heart":
        pts = [(48 + 12 * math.sin(t) ** 3 * 0.9, 58 - (10 * math.cos(t) - 4 * math.cos(2 * t) - 1.5 * math.cos(3 * t)) * 0.85)
               for t in np.linspace(0, math.tau, 30, endpoint=False)]
        gpoly(im, pts, gem_top, gem_bottom, DARK, 1.5)
    elif shape == "lens":
        circle(im, 48, 59, 13, gem_top, gem_bottom, DARK, 1.5)
        circle(im, 48, 59, 8, (249, 225, 155, 255), (152, 169, 129, 255), DARK, 1)
        gpoly(im, [(41, 60), (52, 50), (55, 52), (44, 63)], (255, 255, 243, 245), (202, 240, 230, 200))
    elif shape == "coin":
        circle(im, 48, 60, 12, gem_top, gem_bottom, DARK, 1.5)
        gpoly(im, [(46, 52), (50, 52), (50, 68), (46, 68)], (255, 255, 255, 160), (255, 255, 255, 90))
    else:
        gpoly(im, [(48, 46), (58, 58), (48, 76), (38, 58)], gem_top, gem_bottom, DARK, 1.5)
    return finish(im, 96, 96)


def ui_icon(kind):
    im = base_icon()
    if kind == "shard":
        glow(im, 48, 48, 40, (255, 190, 80), 0.6)
        gpoly(im, [(48, 8), (70, 48), (48, 88), (26, 48)], (255, 236, 160, 255), (232, 150, 40, 255), DARK)
        gpoly(im, [(48, 16), (58, 46), (48, 52), (38, 46)], (255, 255, 255, 190), (255, 240, 190, 120))
    elif kind == "heart":
        pts = [(48 + 34 * math.sin(t) ** 3 / 1.1, 46 - (28 * math.cos(t) - 11 * math.cos(2 * t) - 4 * math.cos(3 * t) - 2 * math.cos(4 * t)) / 1.15)
               for t in np.linspace(0, math.tau, 40, endpoint=False)]
        gpoly(im, pts, (255, 110, 100, 255), (190, 40, 50, 255), DARK)
    elif kind == "light":
        glow(im, 48, 52, 42, (255, 200, 100), 0.7)
        gpoly(im, [(48, 6), (74, 52), (70, 72), (48, 88), (26, 72), (22, 52)], (255, 240, 170, 255), (240, 170, 50, 255), DARK)
    elif kind == "quest":
        gpoly(im, [(18, 14), (78, 14), (78, 82), (18, 82)], (236, 220, 176, 255), (198, 170, 118, 255), DARK)
        for i in range(4):
            gpoly(im, [(28, 28 + i * 13), (68, 28 + i * 13), (68, 32 + i * 13), (28, 32 + i * 13)], (110, 80, 50, 255), (110, 80, 50, 255))
    elif kind == "bag":
        gpoly(im, [(26, 30), (70, 30), (82, 82), (14, 82)], (170, 120, 70, 255), (100, 64, 36, 255), DARK)
        gpoly(im, [(34, 18), (62, 18), (66, 32), (30, 32)], (200, 150, 90, 255), (130, 90, 50, 255), DARK)
        circle(im, 48, 58, 7, *AMBER, DARK, 1.5)
    elif kind == "map":
        gpoly(im, [(10, 22), (36, 14), (60, 24), (86, 16), (86, 76), (60, 84), (36, 74), (10, 82)], (236, 220, 176, 255), (198, 170, 118, 255), DARK)
        ImageDraw.Draw(im).line([(24 * SS, 60 * SS), (44 * SS, 40 * SS), (62 * SS, 56 * SS), (76 * SS, 32 * SS)], fill=(200, 60, 50, 255), width=3 * SS)
    elif kind == "pause":
        gpoly(im, [(28, 20), (42, 20), (42, 76), (28, 76)], (245, 245, 245, 255), (200, 210, 215, 255), DARK)
        gpoly(im, [(54, 20), (68, 20), (68, 76), (54, 76)], (245, 245, 245, 255), (200, 210, 215, 255), DARK)
    elif kind == "dash":
        for i, a in enumerate((255, 190, 120)):
            gpoly(im, [(14 + i * 22, 22), (40 + i * 22, 48), (14 + i * 22, 74), (24 + i * 22, 48)], (255, 255, 255, a), (200, 230, 255, a))
    elif kind == "lock":
        ImageDraw.Draw(im).arc([28 * SS, 8 * SS, 68 * SS, 56 * SS], 180, 360, fill=(190, 190, 200, 255), width=6 * SS)
        gpoly(im, [(22, 40), (74, 40), (74, 86), (22, 86)], (200, 200, 210, 255), (120, 124, 140, 255), DARK)
    elif kind == "check":
        ImageDraw.Draw(im).line([(20 * SS, 52 * SS), (40 * SS, 72 * SS), (76 * SS, 26 * SS)], fill=(120, 230, 150, 255), width=9 * SS, joint="curve")
    elif kind == "skull":
        circle(im, 48, 40, 28, (240, 240, 235, 255), (190, 190, 185, 255), DARK)
        gpoly(im, [(30, 60), (66, 60), (62, 84), (34, 84)], (230, 230, 225, 255), (180, 180, 175, 255), DARK)
        circle(im, 38, 42, 7, (30, 20, 40, 255), (30, 20, 40, 255))
        circle(im, 58, 42, 7, (30, 20, 40, 255), (30, 20, 40, 255))
    return finish(im, 96, 96)


def make_icons():
    out = "assets/icons"
    os.makedirs(out, exist_ok=True)
    icons = {
        "wickblade": icon_wickblade(), "dusk_daggers": icon_daggers(), "cinder_maul": icon_maul(),
        "sunlance": icon_spear(), "hollowbane": icon_greatsword(),
        "cloak": armor_body((70, 150, 140, 255), (30, 80, 80, 255), GOLD_DIM),
        "leather_vest": armor_body((176, 120, 74, 255), (96, 60, 34, 255), GOLD_DIM),
        "ironbark_mail": armor_body((140, 170, 150, 255), (60, 84, 72, 255), (190, 210, 170, 255), shoulders=True),
        "cinder_plate": armor_body((200, 76, 56, 255), (84, 24, 24, 255), (255, 170, 70, 255), True, True, (255, 110, 40)),
        "sunforged": armor_body((255, 232, 150, 255), (200, 140, 50, 255), (255, 255, 230, 255), True, True, (255, 220, 120)),
        "lantern_charm": charm((255, 236, 160, 255), (240, 170, 50, 255), (255, 200, 100)),
        "ember_charm": charm((255, 150, 90, 255), (200, 50, 30, 255), (255, 100, 50)),
        "vital_charm": charm((255, 120, 120, 255), (190, 40, 60, 255), (255, 90, 100), "heart"),
        "dayglass": charm((244, 255, 221, 255), (95, 190, 178, 255), (155, 240, 208), "lens"),
        "fortune_charm": charm((170, 240, 150, 255), (60, 150, 70, 255), (130, 240, 130), "coin"),
    }
    for k in ("shard", "heart", "light", "quest", "bag", "map", "pause", "dash", "lock", "check", "skull"):
        icons["ui_" + k] = ui_icon(k)
    for name, im in icons.items():
        im.save(f"{out}/{name}.png")
    return icons


# ------------------------------------------------------------- UI frames

def rounded(img, box, radius, fill=None, outline=None, width=0):
    ImageDraw.Draw(img).rounded_rectangle([c * SS for c in box], radius=radius * SS, fill=fill, outline=outline, width=int(width * SS))


def vgrad(w, h, top, bottom):
    t = np.linspace(0, 1, h * SS)[:, None]
    arr = np.zeros((h * SS, w * SS, 4), dtype=np.float32)
    for c in range(4):
        arr[:, :, c] = top[c] + (bottom[c] - top[c]) * t
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def frame(w, h, top, bottom, border, inner, radius=22, ornaments=True):
    im = canvas(w, h)
    mask = canvas(w, h)
    rounded(mask, (3, 3, w - 3, h - 3), radius, fill=(255, 255, 255, 255))
    g = vgrad(w, h, top, bottom)
    g.putalpha(mask.split()[3])
    im.alpha_composite(g)
    rounded(im, (3, 3, w - 3, h - 3), radius, outline=border, width=3)
    rounded(im, (10, 10, w - 10, h - 10), max(4, radius - 8), outline=inner, width=1.2)
    if ornaments:
        for cx, cy in ((10, 10), (w - 10, 10), (10, h - 10), (w - 10, h - 10)):
            gpoly(im, [(cx, cy - 6), (cx + 6, cy), (cx, cy + 6), (cx - 6, cy)], *AMBER, DARK, 1.2)
    return finish(im, w, h)


def make_ui():
    os.makedirs("assets/ui", exist_ok=True)
    frame(192, 192, (22, 42, 52, 245), (9, 18, 24, 250), GOLD_DIM, (98, 82, 40, 200)).save("assets/ui/panel.png")
    frame(192, 192, (28, 52, 62, 235), (12, 24, 30, 245), GOLD, (120, 98, 46, 220)).save("assets/ui/panel_bright.png")
    frame(192, 96, (30, 70, 76, 255), (14, 40, 48, 255), (70, 150, 140, 255), (40, 90, 90, 220), 20, False).save("assets/ui/button_normal.png")
    frame(192, 96, (44, 96, 100, 255), (20, 60, 66, 255), GOLD, (150, 120, 50, 230), 20, False).save("assets/ui/button_hover.png")
    frame(192, 96, (14, 38, 44, 255), (22, 54, 60, 255), GOLD, (150, 120, 50, 230), 20, False).save("assets/ui/button_pressed.png")
    frame(192, 96, (26, 36, 40, 255), (16, 24, 28, 255), (60, 72, 76, 255), (44, 54, 58, 200), 20, False).save("assets/ui/button_disabled.png")
    frame(192, 96, (60, 50, 22, 255), (34, 28, 12, 255), GOLD, (160, 130, 50, 230), 20, False).save("assets/ui/button_gold.png")


# ---------------------------------------------------------------- textures

def periodic_noise(size, power=1.8, seed=0):
    rng = np.random.default_rng(seed)
    white = rng.standard_normal((size, size))
    f = np.fft.fft2(white)
    fy = np.fft.fftfreq(size)[:, None]
    fx = np.fft.fftfreq(size)[None, :]
    r = np.sqrt(fx ** 2 + fy ** 2)
    r[0, 0] = 1.0
    n = np.real(np.fft.ifft2(f / (r ** power)))
    n = (n - n.min()) / (n.max() - n.min())
    return n


def stone_texture(name, base, light, dark, seed, brick=False, veins=False, sparkle=None):
    size = 256
    n1 = periodic_noise(size, 1.6, seed)
    n2 = periodic_noise(size, 2.6, seed + 1)
    tone = 0.55 * n1 + 0.45 * n2
    base = np.array(base, dtype=np.float32)
    light = np.array(light, dtype=np.float32)
    dark = np.array(dark, dtype=np.float32)
    t = tone[:, :, None]
    col = np.where(t > 0.5, base + (light - base) * (t - 0.5) * 2, base + (dark - base) * (0.5 - t) * 2)
    img = Image.fromarray(np.clip(col, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    d = ImageDraw.Draw(img)
    if brick:
        for row in range(0, size, 32):
            d.line([(0, row), (size, row)], fill=(*[int(c * 0.45) for c in dark], 255), width=3)
            off = 0 if (row // 32) % 2 == 0 else 32
            for x in range(off, size + 32, 64):
                d.line([(x, row), (x, row + 32)], fill=(*[int(c * 0.45) for c in dark], 255), width=3)
    if veins:
        arr = np.array(img).astype(np.float32)
        yy, xx = np.mgrid[0:size, 0:size]
        v = np.abs(np.sin((xx * 0.045 + yy * 0.02 + n1 * 9.0))) < 0.04
        arr[v, :3] = arr[v, :3] * 0.4 + np.array(light) * 0.6
        img = Image.fromarray(arr.astype(np.uint8), "RGBA")
        d = ImageDraw.Draw(img)
    rnd = random.Random(seed)
    cracks = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cracks)
    for _ in range(7):  # cracks drawn at wrapped offsets so the tile still repeats
        x, y = rnd.randrange(size), rnd.randrange(size)
        pts = [(x, y)]
        for _ in range(rnd.randrange(3, 6)):
            x += rnd.randrange(-26, 27)
            y += rnd.randrange(8, 30)
            pts.append((x, y))
        for ox in (-size, 0, size):
            for oy in (-size, 0, size):
                cd.line([(px + ox, py + oy) for px, py in pts], fill=(*[int(c * 0.45) for c in dark], 105), width=2)
    img.alpha_composite(cracks)
    d = ImageDraw.Draw(img)
    if sparkle:
        for _ in range(26):
            x, y = rnd.randrange(size), rnd.randrange(size)
            d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(*sparkle, 255))
    img.save(f"assets/textures/{name}.png")


def rime_mask():
    img = canvas(128, 160)
    snow = (238, 249, 239, 255)
    blue = (98, 137, 160, 255)
    dark = (39, 61, 85, 255)
    brass = (223, 187, 113, 255)
    gpoly(img, [(14, 17), (48, 36), (64, 26), (80, 36), (114, 17), (110, 91),
                (87, 119), (64, 146), (41, 119), (18, 91)], snow, blue, INK)
    for side in [-1, 1]:
        def facet(points, top, bottom):
            gpoly(img, [(64 + side * x, y) for x, y in points], top, bottom)
        facet([(0, 49), (28, 45), (47, 25), (36, 62), (8, 77)], snow, blue)
        facet([(7, 76), (37, 63), (28, 84), (11, 91)], INK, dark)
        facet([(12, 79), (29, 72), (23, 81)], snow, brass)
        facet([(10, 95), (34, 87), (18, 115), (5, 130)], blue, snow)
        facet([(38, 41), (55, 7), (48, 51)], snow, blue)
    gpoly(img, [(64, 73), (72, 91), (64, 119), (56, 91)], brass, dark)
    finish(img, 128, 160).save("assets/bosses/rime_mask.png")


def make_textures():
    os.makedirs("assets/textures", exist_ok=True)
    stone_texture("ground_wilds", (44, 66, 62), (66, 94, 84), (24, 40, 40), 1)
    stone_texture("ground_caverns", (40, 44, 82), (68, 76, 128), (20, 22, 48), 2, sparkle=(150, 220, 255))
    stone_texture("ground_keep", (70, 48, 46), (104, 70, 62), (34, 24, 26), 3, brick=True)
    stone_texture("ground_sky", (84, 86, 92), (159, 152, 133), (52, 60, 68), 9, brick=True)
    stone_texture("ground_frost", (63, 86, 106), (102, 132, 147), (32, 51, 68), 5, sparkle=(201, 231, 235))
    stone_texture("ground_sanctum", (52, 40, 78), (92, 72, 130), (26, 20, 44), 4, veins=True)


if __name__ == "__main__":
    rime_mask()
    make_icons()
    make_ui()
    make_textures()
    print("art generated")
