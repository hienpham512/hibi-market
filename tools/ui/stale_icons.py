#!/usr/bin/env python3
"""D1184 (the owner: "wrong icon; remember: when a model changes, its icon changes too"): the pictures in
assets/ui/art/items older than the model they are drawn from (by their last commit, or the file's time when not
committed). Prints the stale icon names, comma-separated, for tools/capture_icons.sh:
    SKIP_BUILD=1 tools/capture_icons.sh $(python3 tools/ui/stale_icons.py)
Run from the repo root. Covers what icon_capture.gd draws from world models: tree_, fac_, town_, catalog_, animal_,
furniture_."""
import os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ICONS = os.path.join(ROOT, "assets/ui/art/items")


def res(p):
    return os.path.join(ROOT, p.replace("res://", ""))


def when(path):
    out = subprocess.run(["git", "log", "-1", "--format=%ct", "--", path], cwd=ROOT, capture_output=True, text=True).stdout.strip()
    dirty = subprocess.run(["git", "status", "--porcelain", "--", path], cwd=ROOT, capture_output=True, text=True).stdout.strip()
    if dirty or not out:
        return os.path.getmtime(path) if os.path.exists(path) else 0
    return int(out)


def tres(folder):
    d = os.path.join(ROOT, folder)
    for f in sorted(os.listdir(d)) if os.path.isdir(d) else []:
        if f.endswith(".tres"):
            yield open(os.path.join(d, f), encoding="utf-8").read()


def field(text, name):
    m = re.search(r'^%s = &?"([^"]*)"' % name, text, re.M)
    return m.group(1) if m else ""


def first_of(text, name):
    m = re.search(r'^%s = (?:PackedStringArray|Array\[String\])\(\[?"([^"]+)"' % name, text, re.M)
    return m.group(1) if m else ""


jobs = []  # (model, icon)
for t in tres("data/orchard"):
    if field(t, "model"):
        jobs.append((field(t, "model"), "tree_" + field(t, "id")))
for t in tres("data/farm_buildings"):
    m = re.search(r'^models = (?:PackedStringArray|Array\[String\])\(\[?([^)\]]*)', t, re.M)
    if m:
        ms = re.findall(r'"([^"]+)"', m.group(1))
        if ms:
            jobs.append((ms[min(1, len(ms) - 1)], "fac_" + field(t, "id")))
for t in tres("data/town"):
    lv = first_of(t, "levels")
    if lv:
        jobs.append((lv, "town_" + field(t, "id")))
for t in tres("data/build"):
    mdl = first_of(t, "models")
    if mdl:
        jobs.append((mdl, "catalog_" + re.sub(r"^decor_", "", field(t, "id"))))
for f in sorted(os.listdir(res("res://assets/models/animals"))):
    if f.endswith(".glb"):
        jobs.append(("res://assets/models/animals/" + f, "animal_" + re.sub(r"_a$", "", f[:-4])))
for f in sorted(os.listdir(res("res://assets/models/furniture"))):
    if f.endswith(".glb"):
        jobs.append(("res://assets/models/furniture/" + f, "furniture_" + f[:-4]))

stale, seen = [], set()
for model, icon in jobs:
    if icon in seen:
        continue
    seen.add(icon)
    mp, ip = res(model), os.path.join(ICONS, icon + ".png")
    if not os.path.exists(mp) or not os.path.exists(ip):
        continue
    if when(mp) > when(ip) + 60:
        stale.append(icon)
        print("stale:", icon, "<-", model, file=sys.stderr)
print(",".join(stale))
