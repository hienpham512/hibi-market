#!/usr/bin/env python3
"""Polish-04 #7 (the owner: "a font with a Japanese feel, open licence, covering all 10 languages, with matching
fallbacks"): the game's own fonts, so no language borrows the computer's. Adapted from Hibi Town's
tools/localization/subset_cjk_fonts.py (read only).

  python3 tools/localization/subset_cjk_fonts.py

Downloads (once, into builds/font_cache) and writes assets/fonts/ui/:
  - MPLUSRounded1c-Medium.ttf, MPLUSRounded1c-ExtraBold.ttf   the body and titles (Latin with every Vietnamese
    diacritic, Cyrillic, Japanese kana and kanji), whole;
  - KiwiMaru-Medium.ttf, ZenMaruGothic-Medium.ttf, ZenMaruGothic-Bold.ttf   the two other looks the owner can pick;
  - NotoSansSC-hibi.ttf   Simplified Chinese at weight 500: the translations' characters plus GB 2312's level-1
    hanzi (3,755) so new texts rarely miss one;
  - GowunDodum-hibi.ttf   Korean (a soft Hangul): the translations' characters plus KS X 1001's 2,350 syllables.
All SIL Open Font License (their OFL texts beside them). Run again after translating (test_fonts.gd checks every
translated character has a glyph).
"""
import os
import re
import urllib.request

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CACHE = os.path.join(ROOT, "builds", "font_cache")
OUT = os.path.join(ROOT, "assets", "fonts", "ui")
G = "https://github.com/google/fonts/raw/main/ofl/"
WHOLE = {
    "MPLUSRounded1c-Medium.ttf": "mplusrounded1c/MPLUSRounded1c-Medium.ttf",
    "MPLUSRounded1c-ExtraBold.ttf": "mplusrounded1c/MPLUSRounded1c-ExtraBold.ttf",
    "KiwiMaru-Medium.ttf": "kiwimaru/KiwiMaru-Medium.ttf",
    "ZenMaruGothic-Medium.ttf": "zenmarugothic/ZenMaruGothic-Medium.ttf",
    "ZenMaruGothic-Bold.ttf": "zenmarugothic/ZenMaruGothic-Bold.ttf",
}
OFL = {"OFL_MPLUSRounded1c.txt": "mplus1p/OFL.txt", "OFL_KiwiMaru.txt": "kiwimaru/OFL.txt",
       "OFL_ZenMaruGothic.txt": "zenmarugothic/OFL.txt", "OFL_NotoSansSC.txt": "notosanssc/OFL.txt",
       "OFL_GowunDodum.txt": "gowundodum/OFL.txt"}
ALWAYS = [(0x20, 0x7E), (0xA0, 0x17F), (0x2000, 0x206F), (0x3000, 0x303F), (0xFF00, 0xFFEF), (0x2190, 0x21FF), (0x25A0, 0x25FF)]


def fetch(name, path):
    os.makedirs(CACHE, exist_ok=True)
    local = os.path.join(CACHE, name)
    if not os.path.exists(local) or os.path.getsize(local) == 0:
        urllib.request.urlretrieve(G + path, local)
    return local


def translated(lang):
    text = open(os.path.join(ROOT, "locale", lang + ".po"), encoding="utf8").read()
    out = set()
    for m in re.finditer(r'^msgstr "((?:[^"\\]|\\.)*)"', text, re.M):
        out.update(ord(c) for c in m.group(1))
    return out


def gb2312_level1():
    out = set()
    for hi in range(0xB0, 0xD8):  # (level 1: rows 16-55, the 3,755 commonest hanzi)
        for lo in range(0xA1, 0xFF):
            try:
                out.update(ord(c) for c in bytes([hi, lo]).decode("gb2312"))
            except UnicodeDecodeError:
                pass
    return out


def ksx1001_hangul():
    out = set()
    for hi in range(0xB0, 0xC9):
        for lo in range(0xA1, 0xFF):
            try:
                out.update(ord(c) for c in bytes([hi, lo]).decode("euc_kr"))
            except UnicodeDecodeError:
                pass
    return out


def ranges(rs):
    return {c for a, b in rs for c in range(a, b + 1)}


def write_subset(src, dst, chars, weight=None):
    font = TTFont(src)
    if weight is not None and "fvar" in font:
        font = instancer.instantiateVariableFont(font, {"wght": weight})
    opts = subset.Options()
    opts.layout_features = ["*"]
    opts.name_IDs = ["*"]
    opts.notdef_outline = True
    sub = subset.Subsetter(opts)
    sub.populate(unicodes=sorted(chars))
    sub.subset(font)
    font.save(dst)
    print("wrote", os.path.relpath(dst, ROOT), os.path.getsize(dst) // 1024, "KB")


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, path in WHOLE.items():
        dst = os.path.join(OUT, name)
        if not os.path.exists(dst):
            urllib.request.urlretrieve(G + path, dst)
            print("got", name)
    for name, path in OFL.items():
        dst = os.path.join(OUT, name)
        if not os.path.exists(dst):
            urllib.request.urlretrieve(G + path, dst)
    sc = translated("zh_CN") | translated("ja") | gb2312_level1() | ranges(ALWAYS)  # (a rare kanji M PLUS lacks: here)
    write_subset(fetch("NotoSansSC.ttf", "notosanssc/NotoSansSC%5Bwght%5D.ttf"), os.path.join(OUT, "NotoSansSC-hibi.ttf"), sc, 500)
    ko = translated("ko") | ksx1001_hangul() | ranges(ALWAYS + [(0x3130, 0x318F)])
    write_subset(fetch("GowunDodum.ttf", "gowundodum/GowunDodum-Regular.ttf"), os.path.join(OUT, "GowunDodum-hibi.ttf"), ko)


if __name__ == "__main__":
    main()
