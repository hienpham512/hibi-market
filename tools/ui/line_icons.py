#!/usr/bin/env python3
"""Writes the interface's simple line icons (D76, docs/ui-localization.md "Icons: two levels", level 1):
assets/ui/icons/line/<id>.svg. Outline only, one stroke weight (3 px on the 64 px grid, 4 px safe margin), rounded
caps and joins, white strokes: colour and glow come from the IconGlow shader in Godot. Minimal: the fewest strokes
that still read. Every item, currency, tool, weather, tier, town building and decoration has one (the buildings and
decorations from shared shapes). Run again after editing; `python3 tools/ui/line_icons.py --sheet out.png` also draws
a quick preview without Godot (the real review sheet is rendered in Godot with the glow).

  python3 tools/ui/line_icons.py
"""
import math
import os
import re
import sys

OUT = "assets/ui/icons/line"
W = 3  # stroke at 64 px


# --- a tiny drawing kit: each returns an SVG element string -------------------------------------------------------

def P(d):
    return f'<path d="{d}"/>'


def C(x, y, r):
    return f'<circle cx="{x}" cy="{y}" r="{r}"/>'


def E(x, y, rx, ry, rot=0):
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" transform="rotate({rot} {x} {y})"/>'


def L(*pts):
    return f'<polyline points="{" ".join(f"{x},{y}" for x, y in pts)}"/>'


def G(*pts):  # closed polygon
    return f'<polygon points="{" ".join(f"{x},{y}" for x, y in pts)}"/>'


def R(x, y, w, h, r=4):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}"/>'


def D(x, y, r=1.6):  # a dot (filled)
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff" stroke="none"/>'


def arc(cx, cy, r, a0, a1):
    x0, y0 = cx + r * math.cos(math.radians(a0)), cy + r * math.sin(math.radians(a0))
    x1, y1 = cx + r * math.cos(math.radians(a1)), cy + r * math.sin(math.radians(a1))
    large = 1 if (a1 - a0) % 360 > 180 else 0
    return P(f"M{x0:.1f},{y0:.1f} A{r},{r} 0 {large} 1 {x1:.1f},{y1:.1f}")


def leaf(x, y, length, angle):
    a = math.radians(angle)
    tx, ty = x + math.cos(a) * length, y + math.sin(a) * length
    nx, ny = -math.sin(a) * length * 0.32, math.cos(a) * length * 0.32
    mx, my = (x + tx) / 2, (y + ty) / 2
    return P(f"M{x:.1f},{y:.1f} Q{mx + nx:.1f},{my + ny:.1f} {tx:.1f},{ty:.1f} Q{mx - nx:.1f},{my - ny:.1f} {x:.1f},{y:.1f}")


# --- shared shapes -----------------------------------------------------------------------------------------------

def cup(steam=True):
    out = [P("M18,28 L20,48 Q20,52 24,52 L40,52 Q44,52 44,48 L46,28 Z")]
    if steam:
        out += [P("M27,22 Q24,17 27,12"), P("M37,22 Q34,17 37,12")]
    return out


def bowl(dots=0, y=34):
    out = [P(f"M12,{y} L52,{y} Q50,{y + 18} 32,{y + 18} Q14,{y + 18} 12,{y} Z")]
    pts = [(24, y - 4), (32, y - 6), (40, y - 4), (28, y - 9), (36, y - 9), (32, y - 13)]
    out += [C(x, yy, 3) for x, yy in pts[:dots]]
    return out


def house(roof="gable", door=True):
    out = [P("M14,30 L14,52 L50,52 L50,30")]
    out.append(L((8, 32), (32, 12), (56, 32)) if roof == "gable" else P("M8,30 Q32,8 56,30"))
    if door:
        out.append(P("M27,52 L27,40 L37,40 L37,52"))
    return out


def stall():
    return [P("M10,24 L54,24 L50,14 L14,14 Z"), L((14, 24), (14, 52)), L((50, 24), (50, 52)),
            L((10, 40), (54, 40)), P("M20,24 Q24,30 28,24 Q32,30 36,24 Q40,30 44,24")]


def tree(kind="round"):
    if kind == "pine":
        return [L((32, 52), (32, 44)), G((32, 10), (50, 34), (40, 34), (52, 44), (12, 44), (24, 34), (14, 34))]
    if kind == "willow":
        return [L((32, 52), (32, 18)), P("M32,18 Q18,16 14,40"), P("M32,18 Q46,16 50,40"), P("M32,20 Q24,26 24,44"),
                P("M32,20 Q40,26 40,44")]
    if kind == "blossom":
        return [L((32, 52), (32, 36)), C(32, 24, 14)] + [D(26 + (i % 3) * 6, 20 + (i // 3) * 7, 1.8) for i in range(6)]
    if kind == "fruit":
        return [L((32, 52), (32, 36)), C(32, 24, 14), C(26, 26, 2.5), C(37, 21, 2.5), C(36, 30, 2.5)]
    if kind == "small":
        return [L((32, 52), (32, 40)), C(32, 30, 10)]
    if kind == "bamboo":
        return [L((24, 54), (24, 10)), L((38, 54), (38, 14)), L((21, 30), (27, 30)), L((35, 34), (41, 34)),
                leaf(38, 18, 12, -30), leaf(24, 16, 12, 210)]
    return [L((32, 52), (32, 38)), P("M32,38 C14,40 12,16 32,12 C52,16 50,40 32,38 Z")]


def fence():
    return [L((10, 26), (54, 26)), L((10, 40), (54, 40))] + [L((x, 18), (x, 50)) for x in (14, 26, 38, 50)]


def wall():
    return [R(10, 22, 44, 28, 3), L((10, 36), (54, 36)), L((24, 22), (24, 36)), L((40, 22), (40, 36)), L((32, 36), (32, 50))]


def lantern(paper=True):
    return [L((32, 8), (32, 12)), R(24, 12, 16, 5, 2), E(32, 31, 13, 15), R(24, 45, 16, 5, 2), L((26, 26), (38, 26)),
            L((26, 36), (38, 36))]


def stone_lantern():
    return [L((22, 18), (42, 18), (32, 9), (22, 18)), R(24, 18, 16, 12, 2), R(27, 22, 10, 5, 1), L((32, 30), (32, 44)),
            R(22, 44, 20, 8, 2)]


def flower(x=32, y=26, r=7):
    return [C(x, y, 3)] + [C(x + math.cos(a) * r, y + math.sin(a) * r, 4) for a in [i * math.tau / 5 - 1.57 for i in range(5)]]


def pot(plant="flower"):
    out = [P("M20,40 L44,40 L41,54 L23,54 Z")]
    out += flower(32, 24, 6) + [L((32, 30), (32, 40))] if plant == "flower" else [leaf(32, 40, 18, -70), leaf(32, 40, 18, -120)]
    return out


def bench():
    return [L((10, 32), (54, 32)), L((10, 38), (54, 38)), L((16, 38), (16, 50)), L((48, 38), (48, 50)), L((14, 32), (14, 22)),
            L((50, 32), (50, 22)), L((12, 22), (52, 22))]


def banner():
    return [L((20, 8), (20, 56)), L((20, 12), (44, 12)), P("M24,12 L24,46 L32,42 L40,46 L40,12")]


def tile(kind):
    out = [G((32, 14), (54, 26), (32, 38), (10, 26))]
    if kind == "brick":
        out += [L((21, 20), (43, 32)), L((21, 32), (32, 26))]
    elif kind == "stone":
        out += [L((32, 14), (32, 38)), L((10, 26), (54, 26))]
    elif kind == "grass":
        out += [L((26, 30), (25, 24)), L((32, 30), (32, 22)), L((38, 30), (39, 24))]
    elif kind == "wood":
        out += [L((21, 20), (43, 32)), L((27, 17), (49, 29))]
    else:
        out += [D(26, 24), D(34, 22), D(30, 30), D(38, 28)]
    return out + [L((10, 26), (10, 32), (32, 44), (54, 32), (54, 26))]


def fish(x=32, y=32, s=1.0):
    return [P(f"M{x - 18 * s},{y} Q{x - 4 * s},{y - 12 * s} {x + 10 * s},{y} Q{x - 4 * s},{y + 12 * s} {x - 18 * s},{y} Z"),
            G((x + 10 * s, y), (x + 20 * s, y - 8 * s), (x + 20 * s, y + 8 * s)), D(x - 10 * s, y - 2 * s, 1.8)]


def sweet_stack():
    return [E(24, 44, 10, 7), E(40, 44, 10, 7), E(32, 32, 10, 7)]


# --- the icons -----------------------------------------------------------------------------------------------------

ICONS = {
    # crops
    "rice": [L((32, 56), (32, 22)), L((26, 56), (22, 26)), L((38, 56), (42, 26))] + [E(x, y, 2.6, 4.5, r) for x, y, r in
             ((32, 16, 0), (21, 21, -20), (43, 21, 20), (28, 12, -10), (36, 12, 10))],
    "daikon": [P("M24,24 Q22,40 30,56 Q40,40 38,24 Z"), leaf(30, 24, 16, -120), leaf(32, 24, 16, -90), leaf(34, 24, 16, -60)],
    "cabbage": [C(32, 34, 18), P("M32,52 Q22,34 32,16"), P("M32,52 Q42,34 32,16"), P("M16,30 Q26,32 32,24")],
    "soybeans": [P("M12,40 Q14,22 32,22 Q50,22 52,40 Q32,32 12,40 Z"), C(22, 32, 4), C(32, 29, 4), C(42, 32, 4)],
    "tea_leaves": [leaf(22, 50, 30, -70), leaf(24, 50, 24, -125), L((22, 50), (18, 56))],
    "azuki": bowl(6),
    "wheat": [L((32, 58), (32, 14))] + [leaf(32, y, 9, a) for y in (20, 28, 36) for a in (-130, -50)] + [leaf(32, 14, 8, -90)],
    "sweet_potato": [P("M10,38 Q14,22 34,24 Q54,26 54,38 Q48,50 30,48 Q12,46 10,38 Z"), L((54, 36), (58, 34)), D(24, 34),
                     D(36, 38), D(44, 32)],
    "sesame": bowl(0) + [D(x, y, 1.4) for x, y in ((24, 30), (30, 27), (36, 30), (42, 28), (27, 24), (34, 23))],
    "kabocha": [P("M12,38 Q12,22 32,22 Q52,22 52,38 Q52,52 32,52 Q12,52 12,38 Z"), P("M24,23 Q20,38 24,52"),
                P("M40,23 Q44,38 40,52"), L((32, 22), (34, 12))],
    "strawberry": [P("M18,26 Q32,20 46,26 Q46,44 32,56 Q18,44 18,26 Z"), leaf(32, 24, 9, -150), leaf(32, 24, 9, -30),
                   L((32, 24), (32, 14)), D(26, 34), D(38, 34), D(32, 42)],
    # dishes and goods
    "mochi": sweet_stack(),
    "dango": [L((14, 56), (50, 8)), C(23, 44, 7), C(32, 32, 7), C(41, 20, 7)],
    "green_tea": cup(),
    "matcha": bowl(0) + [L((48, 30), (56, 14)), P("M44,26 Q52,26 52,34")],
    "tofu": [G((14, 26), (34, 18), (52, 26), (32, 34)), L((14, 26), (14, 44), (32, 52), (52, 44), (52, 26)), L((32, 34), (32, 52))],
    "senbei": [C(32, 32, 20), R(24, 22, 16, 10, 2), D(24, 40), D(38, 42), D(42, 34)],
    "hojicha": [P("M14,30 Q14,52 32,52 Q50,52 50,30 Z"), P("M50,34 Q60,36 54,44"), P("M14,30 L50,30"), P("M24,24 Q32,16 40,24")],
    "imo_yokan": [R(12, 26, 40, 22, 3), L((25, 26), (25, 48)), L((38, 26), (38, 48))],
    "aburaage": [P("M12,26 Q12,20 18,20 L46,20 Q52,20 52,26 L50,44 Q50,50 44,50 L20,50 Q14,50 14,44 Z"), P("M20,28 Q32,34 44,28")],
    "taiyaki": fish(30, 32, 1.1) + [P("M14,32 Q22,30 28,36")],
    # D1105: the dango café's and the taiyaki stall's new dishes
    "mitarashi_dango": [L((10, 58), (54, 6)), C(18, 48, 6), C(26, 38, 6), C(34, 28, 6), C(42, 18, 6), P("M20,54 Q22,58 20,60"), P("M36,34 Q38,38 36,40")],
    "goma_dango": [L((14, 56), (50, 8)), C(23, 44, 7), C(32, 32, 7), C(41, 20, 7), C(21, 42, 1), C(25, 46, 1), C(30, 30, 1), C(34, 34, 1), C(39, 18, 1), C(43, 22, 1)],
    "custard_taiyaki": fish(26, 28, 0.95) + [P("M10,28 Q18,26 24,32"), C(48, 48, 8), C(48, 48, 4)],
    "matcha_taiyaki": fish(30, 32, 1.1) + [P("M14,32 Q22,30 28,36"), P("M44,50 Q52,42 58,50 Q52,58 44,50 Z")],
    "sesame_tea": [P("M20,12 L24,54 L40,54 L44,12"), L((21, 24), (43, 24)), D(28, 36), D(36, 42), D(32, 30)],
    "ichigo_daifuku": [P("M12,44 Q12,22 32,22 Q52,22 52,44 Z"), P("M24,24 Q32,8 40,24"), L((12, 44), (52, 44))],
    "egg": [P("M32,10 Q48,10 48,34 Q48,54 32,54 Q16,54 16,34 Q16,10 32,10 Z")],
    "milk": [P("M24,22 L24,52 Q24,56 28,56 L36,56 Q40,56 40,52 L40,22 L36,14 L28,14 Z"), L((28, 10), (36, 10)), L((24, 34), (40, 34))],
    "purin": [P("M16,48 L22,22 L42,22 L48,48 Z"), P("M22,22 Q32,16 42,22"), L((10, 52), (54, 52))],
    "matcha_latte": [P("M20,12 L24,54 L40,54 L44,12"), P("M22,30 Q32,34 42,30"), L((34, 10), (38, 4))],
    "castella": [G((12, 30), (40, 18), (52, 26), (24, 38)), L((12, 30), (12, 44), (24, 52), (52, 40), (52, 26)), L((24, 38), (24, 52)),
                 L((12, 34), (24, 42), (52, 30))],
    # currencies, the HUD
    "coin": [C(32, 32, 22), R(26, 26, 12, 12, 2)],
    "kitsunebi": [P("M32,56 Q14,54 16,38 Q18,26 28,18 Q26,30 34,32 Q32,22 40,10 Q50,26 48,40 Q46,54 32,56 Z"), C(32, 44, 5)],
    "star": [G(*[(32 + math.cos(math.radians(-90 + i * 36)) * (22 if i % 2 == 0 else 10),
                  33 + math.sin(math.radians(-90 + i * 36)) * (22 if i % 2 == 0 else 10)) for i in range(10)])],
    "clock": [C(32, 32, 22), L((32, 18), (32, 32), (42, 38))],
    "day": [C(32, 32, 10)] + [L((32 + math.cos(a) * 16, 32 + math.sin(a) * 16), (32 + math.cos(a) * 22, 32 + math.sin(a) * 22))
                              for a in [i * math.tau / 8 for i in range(8)]],
    "moon": [P("M40,10 Q20,14 20,34 Q22,54 44,54 Q30,46 30,32 Q30,18 40,10 Z")],
    "cloud": [P("M16,44 Q8,44 8,36 Q8,28 18,28 Q20,16 32,16 Q44,16 46,28 Q56,28 56,36 Q56,44 48,44 Z")],
    "rain": [P("M16,36 Q8,36 8,28 Q8,20 18,20 Q20,8 32,8 Q44,8 46,20 Q56,20 56,28 Q56,36 48,36 Z"),
             L((20, 44), (16, 54)), L((32, 44), (28, 54)), L((44, 44), (40, 54))],
    "atmosphere": lantern(),
    "lantern": lantern(),
    "heart": [P("M32,54 Q8,38 10,24 Q12,12 24,12 Q30,12 32,20 Q34,12 40,12 Q52,12 54,24 Q56,38 32,54 Z")],
    "person": [C(32, 20, 9), P("M14,54 Q14,34 32,34 Q50,34 50,54")],
    "home": house(),
    "storehouse": [P("M12,26 L12,52 L52,52 L52,26"), L((8, 28), (32, 12), (56, 28)), R(26, 36, 12, 16, 2), L((12, 32), (52, 32))],
    "orders": [P("M8,40 L56,40 L48,52 L16,52 Z"), L((32, 40), (32, 8)), G((32, 10), (50, 34), (32, 34))],
    "book": [P("M32,16 Q22,10 10,12 L10,50 Q22,48 32,54 Q42,48 54,50 L54,12 Q42,10 32,16 Z"), L((32, 16), (32, 54))],
    "shop": stall(),
    "build": [L((16, 52), (38, 30)), P("M30,22 L44,8 L56,20 L42,34 Z"), L((38, 14), (50, 26))],
    "settings": [C(32, 32, 8)] + [P(f"M{32 + math.cos(a) * 14:.1f},{32 + math.sin(a) * 14:.1f} L{32 + math.cos(a) * 22:.1f},"
                                    f"{32 + math.sin(a) * 22:.1f}") for a in [i * math.tau / 8 for i in range(8)]] + [C(32, 32, 15)],
    "menu": [L((14, 20), (50, 20)), L((14, 32), (50, 32)), L((14, 44), (50, 44))],
    "goals": [P("M16,12 L44,12 Q50,12 50,18 L50,52 L22,52 Q16,52 16,46 Z"), L((24, 24), (42, 24)), L((24, 32), (42, 32)),
              L((24, 40), (36, 40))],
    "sickle": [L((18, 56), (30, 36)), P("M30,36 Q16,20 30,10 Q50,6 52,24 Q44,16 30,36 Z")],
    "seed_bag": [P("M18,22 L46,22 L50,52 Q50,56 46,56 L18,56 Q14,56 14,52 Z"), L((22, 14), (42, 14), (46, 22), (18, 22), (22, 14)),
                 D(28, 40), D(36, 44), D(32, 34)],
    "farm": [G((32, 14), (56, 28), (32, 42), (8, 28)), L((20, 21), (44, 35)), L((26, 17), (50, 31)), L((14, 24), (38, 38))],
    "market": lantern(),
    "close": [L((18, 18), (46, 46)), L((46, 18), (18, 46))],
    "check": [L((14, 34), (26, 46), (50, 18))],
    "lock": [R(16, 28, 32, 26, 4), P("M22,28 L22,20 Q22,10 32,10 Q42,10 42,20 L42,28"), L((32, 38), (32, 44))],
    "plus": [L((32, 14), (32, 50)), L((14, 32), (50, 32))],
    "fish": fish(),
    "town_lot": [R(10, 16, 44, 36, 2)] + [L((10 + i * 11, 16), (10 + i * 11, 52)) for i in (1, 2, 3)] + [L((10, 34), (54, 34))],
    # the market's build mode (D75): pieces and tools
    "pier": [L((24, 8), (24, 56)), L((40, 8), (40, 56))] + [L((24, y), (40, y)) for y in (14, 24, 34, 44, 54)] +
            [P("M8,40 Q16,36 24,40"), P("M40,40 Q48,36 56,40")],
    "bridge": [P("M6,40 Q32,14 58,40"), L((6, 40), (58, 40)), L((18, 27), (18, 40)), L((32, 22), (32, 40)), L((46, 27), (46, 40)),
               P("M6,50 Q14,46 22,50 Q30,54 38,50 Q46,46 58,50")],
    "boat_stall": [P("M8,40 L56,40 L48,52 L16,52 Z"), L((18, 40), (18, 22)), L((46, 40), (46, 22)), P("M14,22 L50,22 L46,14 L18,14 Z")],
    "town_hall": [L((6, 26), (32, 10), (58, 26)), R(12, 26, 40, 26, 2), L((22, 52), (22, 36), (42, 36), (42, 52)), L((12, 32), (52, 32))],
    "dirt_path": [G((32, 14), (54, 26), (32, 38), (10, 26)), D(26, 25), D(36, 28), D(31, 21)],
    "road": [L((10, 56), (24, 8)), L((54, 56), (40, 8)), L((32, 52), (32, 44)), L((32, 34), (32, 28)), L((32, 18), (32, 14))],
    "move": [L((32, 8), (32, 56)), L((8, 32), (56, 32)), L((26, 14), (32, 8), (38, 14)), L((26, 50), (32, 56), (38, 50)),
             L((14, 26), (8, 32), (14, 38)), L((50, 26), (56, 32), (50, 38))],
    "rotate": [P("M48,22 A18,18 0 1 0 50,38"), L((48, 10), (48, 22), (36, 22))],
    "store_piece": [G((32, 10), (54, 20), (54, 44), (32, 54), (10, 44), (10, 20)), L((10, 20), (32, 30), (54, 20)), L((32, 30), (32, 54))],
    "blueprint": [P("M18,56 L18,22 Q18,10 32,10 Q46,10 46,22 L46,56 L40,50 L34,56 L28,50 L22,56 Z"), D(27, 26, 2.2), D(37, 26, 2.2)],
    "undo": [P("M18,26 L42,26 Q54,26 54,38 Q54,50 42,50 L26,50"), L((26, 16), (16, 26), (26, 36))],
    "redo": [P("M46,26 L22,26 Q10,26 10,38 Q10,50 22,50 L38,50"), L((38, 16), (48, 26), (38, 36))],
    "onigiri": [P("M32,10 Q46,22 52,44 Q52,52 44,52 L20,52 Q12,52 12,44 Q18,22 32,10 Z"), R(22, 36, 20, 16, 2)],
    "clam_soup": [P("M10,30 Q12,52 32,54 Q52,52 54,30 Z"), L((8, 30), (56, 30)), P("M24,24 Q28,16 32,24"), P("M34,22 Q38,14 42,22")],
    "ayu": [P("M8,32 Q20,18 40,24 Q50,28 52,32 Q50,36 40,40 Q20,46 8,32 Z"), P("M52,32 L60,24 L58,32 L60,40 Z"), C(16, 30, 2)],
    "carp": [P("M8,32 Q20,16 40,22 Q50,28 52,32 Q50,36 40,42 Q20,48 8,32 Z"), P("M52,32 L60,22 L58,32 L60,42 Z"), C(16, 30, 2), C(30, 30, 5)],
    "tai": [P("M8,34 Q16,14 36,18 Q50,24 52,34 Q48,46 34,48 Q16,50 8,34 Z"), P("M52,34 L60,26 L58,34 L60,42 Z"), C(16, 32, 2), L((26, 18), (30, 12), (38, 16))],
    "shijimi": [P("M14,40 Q14,22 26,20 Q38,22 38,40 Z"), P("M30,46 Q30,30 42,28 Q54,30 54,46 Z"), L((20, 26), (20, 38)), L((26, 24), (26, 38))],
    "nori": [R(12, 14, 40, 36, 3), L((12, 26), (52, 26)), L((12, 38), (52, 38)), R(28, 10, 8, 44, 1)],
    "persimmon": [P("M14,36 Q14,22 32,22 Q50,22 50,36 Q50,52 32,52 Q14,52 14,36 Z"), P("M22,22 L32,16 L42,22"), L((32, 16), (32, 10))],
    "mikan": [C(26, 36, 14), C(42, 42, 9), L((26, 22), (26, 16)), leaf(26, 16, 12, -40)],
    "ume": [C(22, 40, 9), C(40, 42, 9), C(31, 28, 9), leaf(34, 20, 12, -30)],
    "hoe": [L((14, 56), (44, 14)), G((38, 12), (54, 18), (50, 30), (42, 22))],  # (D136: the farm's tool bar)
    "yusura": [C(22, 44, 8), C(42, 44, 8), L((22, 36), (30, 18)), L((42, 36), (32, 18)), leaf(32, 16, 12, -20)],
    "kuwa": [E(24, 38, 7, 11, -20), E(40, 40, 7, 11, 20), C(22, 34, 2), C(26, 42, 2), C(38, 36, 2), C(42, 44, 2), leaf(32, 20, 12, -30)],
    "wood": [C(18, 42, 9), C(46, 42, 9), C(32, 22, 9), L((18, 33), (46, 33)), L((18, 51), (46, 51)), C(18, 42, 3), C(46, 42, 3), C(32, 22, 3)],
    "bamboo": [L((22, 56), (22, 10)), L((32, 56), (32, 14)), L((42, 56), (42, 18)), L((18, 28), (26, 28)), L((28, 34), (36, 34)), L((38, 40), (46, 40))],
    "stone": [P("M10,48 Q12,30 28,28 Q46,26 52,40 Q54,52 34,54 Q14,56 10,48 Z"), P("M30,28 Q32,16 42,16 Q52,18 50,30")],
    "sapling": [P("M20,40 L44,40 L40,56 L24,56 Z"), L((32, 40), (32, 24)), C(32, 18, 8), leaf(32, 30, 10, -30)],
    "camera": [R(8, 20, 48, 32, 6), C(32, 36, 10), C(32, 36, 5), R(22, 14, 14, 6, 2), D(48, 26, 2)],
    "udon": [P("M8,30 Q32,58 56,30 Z"), L((6, 30), (58, 30)), P("M18,30 Q24,22 30,30"), P("M30,30 Q36,22 42,30"), L((36, 6), (28, 26)), L((44, 8), (34, 26))],
    "tsukimi_udon": [P("M8,30 Q32,58 56,30 Z"), L((6, 30), (58, 30)), C(32, 24, 7), D(32, 24, 3)],
    "kitsune_udon": [P("M8,30 Q32,58 56,30 Z"), L((6, 30), (58, 30)), R(22, 18, 20, 10, 2)],
    "houtou": [P("M8,30 Q32,58 56,30 Z"), L((6, 30), (58, 30)), P("M18,28 Q24,18 30,28 Z"), P("M34,28 Q40,18 46,28 Z")],
    "iburigakko": [C(16, 36, 8), C(32, 34, 8), C(48, 32, 8), C(16, 36, 4), C(32, 34, 4), C(48, 32, 4), L((6, 48), (58, 48))],
    "kunsei_tamago": [P("M20,46 Q10,46 12,32 Q16,18 22,18 Q30,18 30,32 Q32,46 20,46 Z"), P("M44,46 Q34,46 36,32 Q40,18 46,18 Q54,18 54,32 Q56,46 44,46 Z"), P("M14,10 Q18,6 16,2"), P("M40,10 Q44,6 42,2")],
    "smoked_ayu": [P("M10,32 Q22,20 40,26 Q50,30 52,32 Q50,34 40,38 Q22,44 10,32 Z"), P("M52,32 L60,26 L58,32 L60,38 Z"), C(18, 30, 2), P("M28,16 Q32,10 28,4"), P("M38,16 Q42,10 38,4")],
    "smoked_carp": [R(10, 22, 44, 10, 3), R(10, 36, 44, 10, 3), P("M24,16 Q28,10 24,4"), P("M38,16 Q42,10 38,4")],
    "inari": [P("M10,40 Q12,24 22,24 Q30,24 30,40 Z"), P("M34,40 Q36,24 46,24 Q54,24 54,40 Z"), L((6, 44), (58, 44))],
    "ayu_zushi": [R(8, 30, 22, 12, 5), R(34, 30, 22, 12, 5), P("M8,30 Q19,22 30,30"), P("M34,30 Q45,22 56,30"), L((6, 46), (58, 46))],
    "tai_nigiri": [R(8, 30, 22, 12, 5), R(34, 30, 22, 12, 5), P("M8,30 Q19,20 30,30"), P("M34,30 Q45,20 56,30"), L((12, 26), (26, 26)), L((38, 26), (52, 26))],
    "norimaki": [C(20, 32, 10), C(20, 32, 6), C(44, 32, 10), C(44, 32, 6), D(20, 32, 2), D(44, 32, 2)],
    "fish_trap": [P("M22,54 L18,22 Q32,8 46,22 L42,54 Z"), L((20, 32), (44, 32)), L((21, 44), (43, 44)), L((32, 12), (32, 54))],
    "tamagoyaki": [R(10, 26, 14, 18, 3), R(25, 26, 14, 18, 3), R(40, 26, 14, 18, 3), P("M14,35 Q17,31 20,35"), P("M29,35 Q32,31 35,35"), P("M44,35 Q47,31 50,35"), L((6, 48), (58, 48))],
    "yaki_onigiri": [P("M32,12 Q44,22 50,42 Q50,50 42,50 L22,50 Q14,50 14,42 Q20,22 32,12 Z"), P("M22,34 L42,34"), P("M24,40 L40,40")],
    "grilled_ayu": [P("M10,32 Q22,20 40,26 Q50,30 52,32 Q50,34 40,38 Q22,44 10,32 Z"), P("M52,32 L60,26 L58,32 L60,38 Z"), C(18, 30, 2), L((4, 32), (62, 32))],
    "carp_kabayaki": [R(10, 20, 44, 10, 3), R(10, 36, 44, 10, 3), L((20, 20), (20, 30)), L((32, 20), (32, 30)), L((44, 20), (44, 30)), L((20, 36), (20, 46)), L((32, 36), (32, 46)), L((44, 36), (44, 46))],
    "tai_shioyaki": [P("M10,32 Q22,16 40,24 Q50,28 52,32 Q50,36 40,40 Q22,48 10,32 Z"), P("M52,32 L60,24 L58,32 L60,40 Z"), C(18, 30, 2), D(30, 30), D(36, 34), D(26, 36)],
    "cow_feed": [P("M18,26 Q14,52 22,54 L42,54 Q50,52 46,26 Z"), P("M20,26 Q32,18 44,26"), C(26, 22, 2), C(33, 20, 2), C(39, 22, 2), L((22, 32), (42, 32))],
    "fertilizer": [P("M18,24 Q16,52 22,54 L42,54 Q48,52 46,24 Z"), P("M18,24 Q32,18 46,24"), P("M32,22 Q32,12 24,8"), P("M32,16 Q38,8 44,10")],
    "copy": [R(22, 22, 28, 32, 4), P("M14,42 L14,14 Q14,10 18,10 L40,10")],
    "paste": [R(16, 14, 32, 40, 4), R(24, 9, 16, 9, 3), L((24, 30), (40, 30)), L((24, 38), (40, 38))],
    "overlay": [G((32, 10), (56, 22), (32, 34), (8, 22)), L((8, 32), (32, 44), (56, 32)), L((8, 42), (32, 54), (56, 42))],
    "land": [L((14, 56), (14, 10)), G((14, 10), (48, 18), (14, 28)), G((8, 56), (56, 56), (48, 44), (16, 44))],
    "daynight": [arc(32, 32, 20, 90, 270), P("M32,12 A20,20 0 0 1 32,52 Q22,44 22,32 Q22,20 32,12 Z")],
    "category_ground": [G((32, 12), (56, 26), (32, 40), (8, 26)), L((8, 26), (8, 34), (32, 48), (56, 34), (56, 26))],
    "category_restaurant": bowl(0) + [L((24, 10), (36, 34)), L((32, 8), (42, 32))],
    "category_service": [P("M6,26 Q32,4 58,26 Z"), L((14, 26), (14, 52)), L((50, 26), (50, 52)), L((10, 44), (54, 44))],
    "category_decor": tree("blossom"),
    # tiers (rarity.md): a jewel with one more facet line each tier
    **{f"tier_{t}": [G((32, 8), (48, 22), (32, 44), (16, 22)), L((16, 22), (48, 22))] +
       [D(32 + (i - n / 2.0) * 7 + 3.5, 54, 2.2) for i in range(n + 1)]
       for n, t in enumerate(["common", "uncommon", "rare", "epic", "mythic", "legendary"])},
}

# the town's buildings and the shop's decorations: by name, from the shared shapes
SHAPES = {
    "vegetable": ICONS["daikon"], "sweets": ICONS["mochi"], "tea": cup(), "tofu": ICONS["tofu"], "dango": ICONS["dango"],
    "taiyaki": ICONS["taiyaki"], "machiya": house(), "ryokan": house("curve"), "yakitori": [L((10, 56), (54, 12))] +
    [R(20 + i * 9, 34 - i * 8, 9, 8, 2) for i in range(3)], "takoyaki": [C(20, 36, 8), C(36, 36, 8), C(28, 22, 8)],
    "oden": [P("M12,26 L52,26 L48,50 L16,50 Z"), P("M24,26 L24,14 M32,26 L32,10 M40,26 L40,16")],
    "goldfish": fish(30, 34, 0.9) + [arc(32, 32, 26, 200, 340)], "flowers": flower(32, 28, 9) + [L((32, 36), (32, 56))],
    "masks": [P("M14,18 Q32,8 50,18 Q54,40 32,56 Q10,40 14,18 Z"), E(24, 28, 5, 3, -15), E(40, 28, 5, 3, 15), P("M26,42 Q32,46 38,42")],
    "umbrella": [P("M8,32 Q32,4 56,32 Z"), L((32, 32), (32, 54)), P("M32,54 Q32,58 26,56")],
    "noodle": bowl(0) + [L((24, 10), (36, 34)), L((32, 8), (42, 32)), P("M18,36 Q32,40 46,36")],
    "fishmonger": fish(), "sushi": [R(12, 32, 40, 14, 6), P("M14,32 Q32,22 50,32")],
    "fans": [P("M32,52 L10,22 Q32,6 54,22 Z"), L((32, 52), (22, 14)), L((32, 52), (42, 14))],
    "sake": [P("M26,8 L38,8 L38,16 Q48,22 48,34 L48,54 L16,54 L16,34 Q16,22 26,16 Z"), R(22, 30, 20, 14, 2)],
    "izakaya": lantern(), "pottery": [P("M24,10 L40,10 L38,18 Q52,26 50,40 Q48,54 32,54 Q16,54 14,40 Q12,26 26,18 Z")],
    "charm": [R(20, 18, 24, 36, 6), P("M26,18 Q32,8 38,18"), L((26, 30), (38, 30))],
    "sento": [P("M10,36 Q10,54 32,54 Q54,54 54,36 Z"), P("M22,30 Q18,22 22,14"), P("M32,30 Q28,22 32,14"), P("M42,30 Q38,22 42,14")],
    "fortune": [R(18, 10, 28, 44, 3), L((24, 22), (40, 22)), L((24, 30), (40, 30)), L((24, 38), (34, 38))],
    "bench": bench(), "lantern": lantern(), "stone_lantern": stone_lantern(), "tree": tree(), "pine": tree("pine"),
    "willow": tree("willow"), "blossom": tree("blossom"), "fruit_tree": tree("fruit"), "small_tree": tree("small"),
    "bamboo": tree("bamboo"), "rocks": [P("M10,50 Q12,32 26,30 Q36,26 42,36 Q54,36 54,50 Z"), P("M26,30 Q30,40 28,50")],
    "bush": [P("M10,50 Q8,36 20,34 Q22,22 34,24 Q48,24 48,36 Q58,38 54,50 Z")], "well": [E(32, 40, 18, 7), L((14, 40), (14, 52)),
    L((50, 40), (50, 52)), P("M14,52 Q32,60 50,52"), L((18, 38), (18, 14)), L((46, 38), (46, 14)), L((12, 14), (52, 14))],
    "pavilion": [P("M6,26 Q32,4 58,26 Z"), L((14, 26), (14, 52)), L((50, 26), (50, 52)), L((10, 44), (54, 44))],
    "board": [R(14, 12, 36, 28, 3), L((20, 40), (20, 56)), L((44, 40), (44, 56)), L((20, 22), (44, 22)), L((20, 30), (36, 30))],
    "fence": fence(), "wall": wall(), "hedge": [R(8, 26, 48, 24, 10)] + [D(20, 34), D(32, 38), D(44, 34)],
    "stones": [E(14, 44, 6, 4), E(28, 42, 6, 4), E(42, 44, 6, 4), E(54, 42, 4, 3)], "gate": [L((14, 54), (14, 16)),
    L((50, 54), (50, 16)), P("M8,16 Q32,10 56,16"), L((12, 24), (52, 24))], "flowerbed": [R(8, 38, 48, 14, 4)] +
    flower(20, 28, 5) + flower(42, 28, 5), "planter": [R(10, 36, 44, 16, 3)] + [leaf(22, 36, 14, -100), leaf(32, 36, 16, -80),
    leaf(42, 36, 14, -60)], "pot": pot(), "fern_pot": pot("leaf"), "flowers_pot": pot(), "grass": [L((20, 54), (16, 22)),
    L((32, 54), (32, 12)), L((44, 54), (48, 22)), L((26, 54), (24, 32)), L((38, 54), (40, 32))],
    "lotus": [E(32, 46, 22, 7), P("M32,40 Q22,32 26,20 Q32,28 32,40 Q32,28 38,20 Q42,32 32,40 Z")], "banner": banner(),
    "chimes": [L((12, 12), (52, 12))] + [x for i in range(3) for x in (L((20 + i * 12, 12), (20 + i * 12, 24)),
    P(f"M{14 + i * 12},34 Q{14 + i * 12},24 {20 + i * 12},24 Q{26 + i * 12},24 {26 + i * 12},34 Z"), L((20 + i * 12, 34), (20 + i * 12, 44)))],
    "barrel": [P("M18,12 Q14,32 18,52 L46,52 Q50,32 46,12 Z"), L((16, 24), (48, 24)), L((16, 40), (48, 40))],
    "crates": [R(10, 30, 22, 22, 2), R(32, 30, 22, 22, 2), R(20, 10, 22, 20, 2), L((10, 30), (32, 52)), L((32, 30), (54, 52))],
    "cart": [P("M10,24 L46,24 L42,40 L14,40 Z"), C(20, 46, 6), C(38, 46, 6), L((46, 24), (56, 16))],
    "koi": [E(32, 34, 24, 16)] + fish(32, 34, 0.6), "stepping": [E(16, 50, 7, 4), E(30, 38, 7, 4), E(44, 28, 7, 4), E(52, 16, 5, 3)],
    "basin": [P("M12,32 L52,32 Q50,52 32,52 Q14,52 12,32 Z"), L((40, 32), (52, 14)), L((52, 14), (58, 16))],
    "menu_board": [P("M18,12 L46,12 L50,54 L14,54 Z"), L((22, 24), (42, 24)), L((22, 32), (42, 32)), L((22, 40), (36, 40))],
    "daruma": [P("M32,10 Q50,10 50,32 Q50,54 32,54 Q14,54 14,32 Q14,10 32,10 Z"), C(32, 30, 9), D(28, 29), D(36, 29)],
    "jizo": [C(32, 18, 8), P("M18,54 Q18,28 32,28 Q46,28 46,54 Z"), P("M22,32 L42,32 L40,38 L24,38 Z")],
    "shrine": [L((8, 26), (32, 10), (56, 26)), R(16, 26, 32, 22, 2), L((10, 54), (54, 54)), L((26, 38), (38, 38))],
    "tile_stone": tile("stone"), "tile_brick": tile("brick"), "tile_cobble": tile("cobble"), "tile_grass": tile("grass"),
    "tile_wood": tile("wood"), "tile_gravel": tile("gravel"),
}
# which shape each town building and shop entry uses (by the words in its id)
NAME_RULES = [
    ("vegetable", "vegetable"), ("sweets", "sweets"), ("tea_store", "tea"), ("tofu", "tofu"), ("dango", "dango"),
    ("taiyaki", "taiyaki"), ("machiya", "machiya"), ("ryokan", "ryokan"), ("yakitori", "yakitori"), ("takoyaki", "takoyaki"),
    ("oden", "oden"), ("goldfish", "goldfish"), ("flowers", "flowers"), ("masks", "masks"), ("umbrella", "umbrella"),
    ("noodle", "noodle"), ("fishmonger", "fishmonger"), ("sushi", "sushi"), ("fans", "fans"), ("lantern_shop", "lantern"),
    ("store_lantern", "lantern"), ("sake", "sake"), ("izakaya", "izakaya"), ("pottery", "pottery"), ("charm", "charm"),
    ("sento", "sento"), ("fortune", "fortune"), ("bench", "bench"), ("stone_lantern", "stone_lantern"), ("toro", "stone_lantern"),
    ("lantern_string", "lantern"), ("lantern", "lantern"), ("andon", "lantern"), ("sakura", "blossom"), ("plum", "blossom"),
    ("persimmon", "fruit_tree"), ("pine", "pine"), ("willow", "willow"), ("small_round", "small_tree"), ("tree", "tree"),
    ("keyaki", "tree"), ("stone_wall", "wall"), ("plaster_wall", "wall"), ("bamboo_tall", "fence"), ("fence_bamboo", "fence"), ("bamboo", "bamboo"), ("rocks", "rocks"),
    ("tea_row", "bush"), ("azalea", "bush"), ("hydrangea", "bush"), ("well", "well"), ("pavilion", "pavilion"),
    ("notice", "board"), ("fence", "fence"), ("wall", "wall"), ("hedge", "hedge"), ("border", "stones"), ("gate", "gate"),
    ("flowerbed", "flowerbed"), ("planter", "planter"), ("pot_plant_b", "fern_pot"), ("pot", "pot"), ("grass_tall", "grass"),
    ("lotus", "lotus"), ("nobori", "banner"), ("wind_chime", "chimes"), ("rain_barrel", "barrel"), ("barrel", "barrel"),
    ("crate", "crates"), ("handcart", "cart"), ("koi", "koi"), ("stepping", "stepping"), ("tsukubai", "basin"),
    ("maneki", "menu_board"), ("daruma", "daruma"), ("jizo", "jizo"), ("shrine", "shrine"), ("tile_stone", "tile_stone"),
    ("tile_brick", "tile_brick"), ("tile_cobble", "tile_cobble"), ("tile_grass", "tile_grass"), ("tile_wood", "tile_wood"),
    ("tile_gravel", "tile_gravel"), ("home", "machiya"),
]


def shape_for(name):
    for key, shape in NAME_RULES:
        if key in name:
            return SHAPES[shape]
    return None


def svg(elements):
    body = "\n  ".join(elements)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64" fill="none" stroke="#ffffff" '
            f'stroke-width="{W}" stroke-linecap="round" stroke-linejoin="round">\n  {body}\n</svg>\n')


def catalogue_ids():
    """The town's building ids (town_<id>) and the shop's entries (catalog_<id>), read from the data."""
    ids = []
    for f in sorted(os.listdir("data/town")):
        if f.endswith(".tres"):
            ids.append("town_" + f[:-5])
    text = open("data/catalog/catalog.tres").read()
    ids += ["catalog_" + m for m in re.findall(r'"id": "([a-z0-9_]+)"', text)]
    return ids


# D675: the new catches (D662): fish by their own outline, creatures and junk by a few strokes each
def _long_fish():
    return [P("M6,34 Q20,26 46,30 Q54,32 56,34 Q54,36 46,38 Q20,42 6,34 Z"), C(50, 33, 1.5)]


def _flat_fish():
    return [E(30, 32, 20, 14), G((10, 32), (2, 24), (2, 40)), C(40, 28, 2)]


def _crab():
    return [E(32, 36, 14, 9), L((18, 34), (10, 28)), L((46, 34), (54, 28)), C(10, 24, 4), C(54, 24, 4), L((22, 44), (16, 52)),
            L((42, 44), (48, 52)), L((28, 46), (26, 54)), L((36, 46), (38, 54))]


def _prawn():
    return [P("M14,24 Q34,16 46,30 Q52,40 42,48"), P("M18,30 Q34,24 42,34"), L((42, 48), (36, 54), (48, 54), (42, 48)),
            L((14, 24), (6, 14)), L((14, 24), (4, 22))]


def _turtle():
    return [E(32, 34, 18, 12), L((20, 30), (44, 30)), L((26, 24), (26, 44)), L((38, 24), (38, 44)), C(54, 34, 4), C(16, 46, 3),
            C(48, 46, 3), C(16, 22, 3), C(48, 22, 3)]


def _shell_spiral():
    return [P("M16,48 Q12,28 32,16 Q50,24 46,40 Q38,50 28,44 Q22,36 32,32"), L((16, 48), (50, 48))]


def _bivalve():
    return [P("M10,38 Q12,18 32,16 Q52,18 54,38 Z"), L((20, 36), (24, 22)), L((32, 36), (32, 18)), L((44, 36), (40, 22))]


ICONS.update({k: [*fish()] for k in ["ugui", "oikawa", "yamame", "kawamutsu", "iwana", "golden_ayu", "funa", "wakasagi", "moroko",
                                      "hasu", "biwa_goby", "nishikigoi", "biwamasu", "white_koi", "aji", "iwashi", "saba", "kasago",
                                      "fugu", "buri", "katsuo", "maguro"]})
ICONS.update({k: _long_fish() for k in ["dojo", "unagi", "namazu", "lake_namazu"]})
ICONS.update({k: _flat_fish() for k in ["karei", "hirame"]})
ICONS.update({"sawagani": _crab(), "tenagaebi": _prawn(), "kurumaebi": _prawn(), "suppon": _turtle(), "ishigame": _turtle(),
              "umigame": _turtle(), "tanishi": _shell_spiral(), "sazae": _shell_spiral(), "ikechogai": _bivalve(), "awabi": _bivalve(),
              "pearl": _bivalve() + [C(32, 30, 4)],
              "kaeru": [E(32, 38, 16, 11), C(24, 24, 5), C(40, 24, 5), L((18, 46), (10, 52)), L((46, 46), (54, 52))],
              "sanshouo": [P("M6,36 Q20,28 40,32 Q50,34 58,30"), P("M6,36 Q20,42 40,38 Q50,36 58,30"), L((20, 34), (14, 44)),
                           L((36, 36), (42, 46)), L((22, 32), (16, 22)), L((38, 32), (44, 22))],
              "marimo": [C(32, 34, 18), C(26, 28, 3), C(38, 36, 3), C(30, 42, 2)],
              "ika": [P("M8,32 Q22,22 40,26 L40,38 Q22,42 8,32 Z"), L((40, 26), (56, 22)), L((40, 30), (58, 30)), L((40, 34), (58, 36)),
                      L((40, 38), (56, 44))],
              "uni": [C(32, 34, 12)] + [L((32 + 13 * math.cos(a_ * math.pi / 6), 34 + 13 * math.sin(a_ * math.pi / 6)),
                                          (32 + 22 * math.cos(a_ * math.pi / 6), 34 + 22 * math.sin(a_ * math.pi / 6))) for a_ in range(12)],
              "zori": [E(32, 32, 12, 24), L((32, 20), (24, 30)), L((32, 20), (40, 30))],
              "driftwood": [P("M6,38 Q30,30 58,34"), P("M6,44 Q30,38 58,40"), L((36, 34), (46, 22))],
              "broken_kasa": [P("M6,36 Q32,8 58,36"), L((32, 16), (32, 56)), L((32, 16), (14, 34)), L((32, 16), (50, 30))],
              "koban": [E(32, 32, 24, 15), L((20, 24), (20, 40)), L((28, 20), (28, 44)), L((36, 20), (36, 44)), L((44, 24), (44, 40))],
              "old_geta": [R(10, 22, 44, 14, 3), R(16, 36, 6, 10, 1), R(42, 36, 6, 10, 1), L((32, 22), (24, 14)), L((32, 22), (40, 14))],
              "lost_kanzashi": [L((8, 52), (40, 20)), C(46, 16, 6), C(40, 30, 2), C(40, 38, 2)],
              "broken_lantern": [E(32, 34, 16, 18), R(24, 12, 16, 6, 2), R(24, 50, 16, 6, 2), L((18, 28), (46, 28)), L((16, 40), (48, 40))],
              "kelp_tangle": [P("M20,56 Q12,36 22,10"), P("M32,56 Q40,34 30,8"), P("M44,56 Q52,38 44,14")],
              "ukidama": [C(32, 34, 20), L((14, 26), (50, 26)), L((12, 38), (52, 38)), L((32, 14), (32, 54)), L((32, 14), (32, 6))],
              "old_anchor": [L((32, 8), (32, 54)), C(32, 8, 4), L((20, 18), (44, 18)), P("M12,40 Q16,56 32,54 Q48,56 52,40")],
              "treasure_box": [R(10, 28, 44, 24, 2), P("M10,28 Q32,10 54,28"), L((32, 28), (32, 52)), R(28, 34, 8, 8, 1)]})


# D1045/D1047: the 21 new shop goods' line icons (the fewest strokes that read)
ICONS.update({
    "ebi_gyoza": [P("M10,40 Q20,22 32,40 Z"), P("M32,40 Q42,22 54,40 Z"), L((16, 30), (18, 26)), L((22, 28), (24, 24)),
                  L((38, 30), (40, 26)), L((44, 28), (46, 24)), L((54, 40), (58, 34)), L((8, 50), (56, 50))],
    "harumaki": [R(8, 20, 40, 10, 5), R(14, 34, 40, 10, 5), C(54, 39, 5), L((8, 52), (56, 52))],
    "ichigo_kakigori": [P("M18,48 L22,58 L42,58 L46,48"), P("M14,48 Q14,22 32,18 Q50,22 50,48 Z"), P("M24,16 Q28,8 32,14 Q36,8 40,16 Q32,24 24,16 Z")],
    "uji_kintoki": [P("M18,48 L22,58 L42,58 L46,48"), P("M14,48 Q14,22 32,18 Q50,22 50,48 Z"), P("M16,34 Q32,28 48,34"),
                    C(26, 22, 3), C(34, 20, 3), C(30, 26, 3)],
    "furofuki_daikon": [P("M10,36 Q32,58 54,36 Z"), R(20, 22, 24, 14, 3), P("M20,22 Q32,14 44,22")],
    "mochi_kinchaku": [P("M10,40 Q32,58 54,40 Z"), P("M16,40 Q14,26 22,24 Q30,26 28,40"), P("M36,40 Q34,26 42,24 Q50,26 48,40"),
                       L((18, 26), (26, 26)), L((38, 26), (46, 26))],
    "hiroshimayaki": [E(32, 40, 24, 8), P("M8,40 L8,34"), P("M56,40 L56,34"), E(32, 32, 24, 8), P("M14,30 Q32,26 50,30"),
                      L((44, 16), (56, 26))],
    "monjayaki": [E(32, 38, 26, 14), E(32, 38, 14, 7), D(28, 37), D(36, 39), L((50, 18), (44, 30))],
    "ikayaki": [P("M14,24 Q34,20 46,30 L46,38 Q34,46 14,40 Z"), L((46, 32), (58, 28)), L((46, 36), (58, 40)), L((6, 32), (60, 32)),
                L((22, 26), (22, 40)), L((30, 26), (30, 42))],
    "akashiyaki": [R(8, 42, 48, 8, 2), C(18, 34, 7), C(32, 34, 7), C(46, 34, 7), C(25, 22, 6), C(39, 22, 6)],
    "ebi_tempura": [P("M8,46 Q30,30 48,24"), P("M12,52 Q32,38 50,30"), L((48, 24), (56, 16)), L((48, 24), (58, 24)),
                    L((8, 46), (12, 52))],
    "kakiage": [C(32, 34, 18), L((20, 28), (34, 40)), L((26, 22), (40, 30)), L((22, 40), (42, 26)), L((30, 46), (44, 36)),
                L((8, 54), (56, 54))],
    "hamaya": [L((12, 56), (50, 10)), L((50, 10), (54, 6)), L((12, 56), (8, 48)), L((12, 56), (20, 58)), L((16, 50), (10, 44)),
               L((16, 50), (24, 54)), L((36, 28), (36, 40)), R(30, 40, 12, 10, 2)],
    "sensu": [P("M8,44 Q32,0 56,44"), L((32, 54), (8, 44)), L((32, 54), (20, 26)), L((32, 54), (32, 20)), L((32, 54), (44, 26)),
              L((32, 54), (56, 44))],
    "maneki_neko": [C(32, 22, 11), L((23, 15), (24, 6), (30, 12)), L((41, 15), (40, 6), (34, 12)), R(18, 32, 28, 22, 8),
                    L((46, 26), (52, 14)), C(32, 38, 3)],
    "yoyo_balloon": [C(32, 40, 16), P("M18,36 Q32,30 46,36"), P("M18,44 Q32,50 46,44"), L((32, 24), (32, 8)), C(32, 6, 3)],
    "toro_nagashi": [R(20, 16, 24, 26, 2), L((28, 22), (28, 36)), L((36, 22), (36, 36)), R(14, 42, 36, 6, 2),
                     P("M6,54 Q18,50 32,54 Q46,58 58,54")],
    "oni_mask": [P("M14,26 Q14,56 32,56 Q50,56 50,26 Q50,16 32,16 Q14,16 14,26 Z"), L((18, 18), (12, 6)), L((46, 18), (52, 6)),
                 C(24, 30, 4), C(40, 30, 4), P("M22,44 Q32,40 42,44"), L((24, 44), (26, 50)), L((40, 44), (38, 50))],
    "tokkuri": [P("M28,8 L36,8 L36,20 Q50,26 48,46 Q46,58 32,58 Q18,58 16,46 Q14,26 28,20 Z"), R(48, 48, 10, 10, 2)],
    "yuzushu": [P("M26,6 L34,6 L34,18 Q42,22 42,30 L42,56 L18,56 L18,30 Q18,22 26,18 Z"), R(22, 34, 16, 12, 1), C(50, 50, 7)],
    "higasa": [P("M6,34 Q32,4 58,34"), P("M6,34 Q12,38 18,34 Q25,38 32,34 Q39,38 46,34 Q52,38 58,34"), L((32, 12), (32, 56)),
               P("M32,56 Q32,60 28,60")],
})


def main():
    os.makedirs(OUT, exist_ok=True)
    # (D1049: it no longer deletes the folder first: 145 icons there are hand-made, not in these tables, and a run wiped
    # them; it only writes its own, so remove one by hand when its id goes)
    n = 0
    for name, elements in ICONS.items():
        open(os.path.join(OUT, name + ".svg"), "w").write(svg(elements))
        n += 1
    missing = []
    for cid in catalogue_ids():
        shape = shape_for(cid)
        if shape is None:
            missing.append(cid)
            continue
        open(os.path.join(OUT, cid + ".svg"), "w").write(svg(shape))
        n += 1
    print(n, "line icons;", "no shape for:", missing)


main()
