"""D260: the farmhouse's furniture (the owner: "a farmhouse with an interior; the player decorates the rooms with
furniture, Hibi Town's farmhouse is the model"). Built with the market kit (chunky, rounded), one model each.

  blender -b --factory-startup --python tools/blender/furniture.py -- [ids]     # nothing: all

Writes assets/models/furniture/<id>.glb: base at z=0, front -Y (Godot +Z), metres.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402,F401
import market_kit as k  # noqa: E402

OUT = os.path.abspath("assets/models/furniture")
WOOD = (0.62, 0.42, 0.24)
WOOD_DARK = (0.38, 0.24, 0.15)
WOOD_LIGHT = (0.80, 0.64, 0.44)
CREAM = (0.96, 0.93, 0.85)
INDIGO = (0.22, 0.30, 0.52)
RED = (0.78, 0.24, 0.20)
PAPER = (0.98, 0.94, 0.82)


def m(name, c, grain=False, glow=False):
    return k.mat(name, c, grain=grain, glow=glow)


def kotatsu():
    k.box("Quilt", (0.95, 0.95, 0.32), (0, 0, 0.17), m("Quilt", (0.80, 0.36, 0.30)), bevel=0.08)
    k.box("Top", (0.9, 0.9, 0.04), (0, 0, 0.36), m("Wood", WOOD, True), bevel=0.01)
    k.cyl("Mikan", 0.05, 0.04, (0.1, 0.05, 0.4), m("Mikan", (1.0, 0.62, 0.18)), verts=12)
    k.cyl("Basket", 0.12, 0.05, (0.05, 0.0, 0.4), m("Basket", (0.78, 0.62, 0.36)), verts=16)


def futon():
    k.box("Mattress", (1.0, 2.0, 0.1), (0, 0, 0.05), m("Futon", CREAM), bevel=0.04)
    k.box("Quilt", (1.0, 1.4, 0.1), (0, 0.25, 0.13), m("Kakebuton", INDIGO), bevel=0.05)
    k.box("Pillow", (0.5, 0.25, 0.1), (0, -0.75, 0.14), m("Pillow", (0.95, 0.88, 0.70)), bevel=0.04)


def tansu():
    k.box("Body", (1.0, 0.45, 1.1), (0, 0, 0.55), m("Wood", WOOD, True), bevel=0.02)
    for i in range(4):
        z = 0.18 + i * 0.25
        k.box(f"Drawer{i}", (0.92, 0.02, 0.2), (0, -0.23, z), m("WoodLight", WOOD_LIGHT, True), bevel=0.01, segments=1)
        k.box(f"Pull{i}", (0.16, 0.03, 0.03), (0, -0.25, z), m("Iron", (0.18, 0.16, 0.14)), bevel=0.005, segments=1)


def chabudai():
    k.cyl("Top", 0.45, 0.05, (0, 0, 0.32), m("Wood", WOOD, True), verts=28, bevel=0.01)
    for a in range(4):
        r = math.radians(45 + a * 90)
        k.box(f"Leg{a}", (0.05, 0.05, 0.3), (math.cos(r) * 0.3, math.sin(r) * 0.3, 0.15), m("WoodDark", WOOD_DARK, True), bevel=0.01, segments=1)
    k.cyl("Teapot", 0.07, 0.09, (0.1, 0.0, 0.39), m("Teapot", (0.30, 0.34, 0.30)), verts=12)


def zabuton():
    for i, (x, y) in enumerate(((-0.35, 0.0), (0.35, 0.0))):
        k.box(f"Cushion{i}", (0.55, 0.55, 0.08), (x, y, 0.04), m("Zabuton", ((0.70, 0.30, 0.40), (0.34, 0.46, 0.38))[i]), bevel=0.04)


def kamado():
    k.box("Stove", (1.2, 0.7, 0.7), (0, 0, 0.35), m("Clay", (0.86, 0.80, 0.70)), bevel=0.06)
    for x in (-0.3, 0.3):
        k.cyl(f"Pot{x}", 0.2, 0.22, (x, 0, 0.8), m("Iron", (0.22, 0.20, 0.18)), verts=16)
        k.cyl(f"Lid{x}", 0.19, 0.04, (x, 0, 0.93), m("Lid", WOOD, True), verts=16)
        k.box(f"Mouth{x}", (0.22, 0.02, 0.18), (x, -0.36, 0.22), m("Fire", (0.95, 0.46, 0.20), glow=True), bevel=0.02, segments=1)


def ofuro():
    k.cyl("Tub", 0.6, 0.6, (0, 0, 0.3), m("Hinoki", WOOD_LIGHT, True), verts=24)
    k.cyl("Water", 0.55, 0.02, (0, 0, 0.55), m("Water", (0.62, 0.80, 0.86)), verts=24)
    for z in (0.1, 0.5):
        k.cyl(f"Hoop{z}", 0.61, 0.04, (0, 0, z), m("Copper", (0.62, 0.38, 0.22)), verts=24)
    k.box("Bucket", (0.25, 0.25, 0.2), (0.75, -0.2, 0.1), m("Hinoki", WOOD_LIGHT, True), bevel=0.03)


def kakejiku():
    k.box("Scroll", (0.5, 0.03, 1.3), (0, 0, 0.95), m("Scroll", PAPER), bevel=0.01, segments=1)
    k.box("Mount", (0.6, 0.02, 1.45), (0, 0.01, 0.95), m("Mount", (0.36, 0.42, 0.34)), bevel=0.005, segments=1)
    k.cyl("Rod", 0.025, 0.66, (0, -0.01, 0.24), m("Rod", WOOD_DARK), verts=8, rot=(0, math.pi / 2, 0))
    k.blob("Ink", (0.2, 0.01, 0.4), (0, -0.02, 1.0), m("Ink", (0.12, 0.12, 0.14)))


def ikebana():
    k.cyl("Base", 0.2, 0.08, (0, 0, 0.04), m("Board", WOOD_DARK, True), verts=6)
    k.lathe("Vase", [(0.0, 0.0), (0.1, 0.0), (0.12, 0.08), (0.06, 0.22), (0.07, 0.3), (0.0, 0.3)], (0, 0, 0.08), m("Vase", (0.24, 0.30, 0.42)))
    for i, (a, h) in enumerate(((0.2, 0.55), (-0.4, 0.42), (0.9, 0.35))):
        k.cyl(f"Stem{i}", 0.008, h, (math.sin(a) * h * 0.3, 0, 0.38 + h / 2), m("Stem", (0.36, 0.52, 0.28)), verts=5, rot=(0, a * 0.6, 0))
        k.blob(f"Bloom{i}", (0.08, 0.08, 0.06), (math.sin(a) * h * 0.6, 0, 0.38 + h), m(f"Bloom{i}", ((0.96, 0.62, 0.70), (0.98, 0.92, 0.80), RED)[i]))


def tea_set():
    k.box("Tray", (0.5, 0.35, 0.03), (0, 0, 0.015), m("Tray", WOOD_DARK, True), bevel=0.01)
    k.cyl("Pot", 0.08, 0.11, (-0.1, 0, 0.09), m("Clay", (0.52, 0.30, 0.22)), verts=14)
    for x in (0.08, 0.18):
        k.cyl(f"Cup{x}", 0.04, 0.06, (x, 0.05, 0.06), m("Cup", CREAM), verts=12)


def byobu():
    for i in range(4):
        a = 0.35 * (1 if i % 2 else -1)
        k.box(f"Panel{i}", (0.45, 0.03, 1.4), (-0.68 + i * 0.45, 0, 0.72), m("Screen", (0.94, 0.84, 0.56)), bevel=0.01, rot=(0, 0, a), segments=1)
    k.blob("Wave", (1.4, 0.04, 0.3), (0, -0.05, 0.5), m("Wave", (0.30, 0.44, 0.62)))


def bookshelf():
    k.box("Frame", (0.9, 0.35, 1.4), (0, 0, 0.7), m("Wood", WOOD, True), bevel=0.02)
    for z in (0.35, 0.75, 1.15):
        for i in range(6):
            k.box(f"Book{z}{i}", (0.1, 0.25, 0.3), (-0.3 + i * 0.12, -0.03, z), m(f"Cover{i % 3}", ((0.62, 0.22, 0.18), (0.22, 0.36, 0.30), (0.80, 0.66, 0.36))[i % 3]), bevel=0.01, segments=1)


def cat_bed():
    k.cyl("Basket", 0.3, 0.14, (0, 0, 0.07), m("Basket", (0.78, 0.62, 0.36)), verts=20)
    k.cyl("Cushion", 0.26, 0.06, (0, 0, 0.12), m("Cushion", (0.92, 0.70, 0.62)), verts=20)
    k.blob("Cat", (0.32, 0.22, 0.14), (0, 0, 0.2), m("Cat", (0.95, 0.80, 0.56)))


ITEMS = {f.__name__: f for f in (kotatsu, futon, tansu, chabudai, zabuton, kamado, ofuro, kakejiku, ikebana, tea_set, byobu, bookshelf, cat_bed)}


def main(ids):
    for name, make in ITEMS.items():
        if ids and name not in ids:
            continue
        k.reset()
        make()
        k.export(os.path.join(OUT, name + ".glb"))
        print("FURNITURE", name)


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
