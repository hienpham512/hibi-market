#!/usr/bin/env python3
"""Who speaks with which voice set (D231): read from docs/cast.md (each character's "Character: ..." line and its
proportion class), written to data/audio/voice_cast.tres (character id -> voice set). Night spirits (y*) take the spirit
voices; helpers and animals (h*, a*) don't speak. Run again when the cast changes.

  python3 tools/audio/voice_cast.py
"""
import re
import zlib

text = open("docs/cast.md", encoding="utf-8").read()
cast = {}
for m in re.finditer(r"^### `?([a-z]\d\d_[a-z_]+)`? — (.+?)$(.*?)(?=^### |\Z)", text, re.S | re.M):
    cid, body = m.group(1), m.group(3)
    who = re.search(r"Character: ([^.]*)\.", body)
    cls = re.search(r"Proportion class: \*\*([a-z_]+)\*\*", body)
    cast[cid] = ((who.group(1) if who else "") .lower(), cls.group(1) if cls else "adult")

FEMALE = ["girl", "woman", "lady", "grandmother", "mother", "she ", "maid", "princess", "nun", "widow", "wife", "her "]
MALE = ["boy", "man", "gentleman", "grandfather", "father", "fisherman", "monk", "priest", "he ", "his ", "merchant", "captain"]


def voice_for(cid, who, cls):
    pick = zlib.crc32(cid.encode()) % 3
    if cid.startswith("y"):
        female = any(w in who for w in FEMALE) and not any(f" {w}" in f" {who}" for w in ["man ", "boy"])
        return "spirit_f" if female else "spirit_m"
    if cid[0] in "ha":
        return ""
    female = any(w in who for w in FEMALE)
    if cls in ("child", "small_child", "teen"):
        return "girl" if female else "boy"
    if cls in ("elder", "tall_elder"):
        return "grandma" if female else "grandpa"
    return ("woman_" if female else "man_") + "abc"[pick]


lines = ['[gd_resource type="Resource" load_steps=1 format=3]', "", "[resource]", 'metadata/voices = {']
entries = []
for cid, (who, cls) in sorted(cast.items()):
    v = voice_for(cid, who, cls)
    if v:
        entries.append(f'"{cid}": "{v}"')
lines.append(",\n".join(entries))
lines.append("}")
open("data/audio/voice_cast.tres", "w", encoding="utf-8").write("\n".join(lines) + "\n")
print(len(entries), "voices;", {v: sum(1 for e in entries if e.endswith(f'"{v}"')) for v in sorted(set(e.split(': ')[1].strip('"') for e in entries))})
