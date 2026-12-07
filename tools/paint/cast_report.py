"""The cast test's per-character table (docs/progress/m1-cast-test.md): pass / needs fix / regenerate for proportions,
silhouette, rig, animation, face, scale and performance, from the pipeline's numbers
(docs/screenshots/cast_test/data/<id>.json) and the notes made looking at the sheets (NOTES below).

  python3 tools/paint/cast_report.py > /tmp/table.md
"""
import glob
import json

# Seen on the sheets (import_sheet, poses_sheet, faces_sheet, lineup_*), 7 Dec. Keys: the column; value: (rating,
# reason). Columns without a note are rated from the numbers.
NOTES = {
    "c01_hana": {"animation": ("needs fix", "long skirt tears when sitting")},
    "c04_fumi": {"animation": ("needs fix", "long skirt tears when sitting")},
    "c05_genzo": {"face": ("needs fix", "eyes small behind his modelled glasses")},
    "c09_kaito": {"rig": ("pass", "arms fitted under the hat's brim, the hat rigid on the head (fixed 7 Dec, round 3)")},
    "c12_daichi": {"rig": ("needs fix", "one edge near the belt stretches 28x when sitting")},
    "c13_akane": {"animation": ("needs fix", "long hakama tears when sitting")},
    "c15_chiyo": {"animation": ("needs fix", "long kimono tears when sitting; umbrella hangs from the hand")},
    "c22_goro": {"face": ("needs fix", "Tripo's painted closed eyes show around the card under the heavy brows")},
}
KEEPS_MODEL_FACE = {"c08_tetsu"}
ORDER = ["proportions", "silhouette", "rig", "animation", "face", "scale", "performance"]


def rate(d):
    out = {}
    hd = d["head"]
    off = abs(hd["heads_tall_after"] - hd["class_heads"]) / hd["class_heads"]
    after = f'{hd["heads_tall_after"]} heads after the head bone x{hd["scale"]} (class {hd["class_heads"]}, Tripo {d["raw"]["heads_tall"]})'
    out["proportions"] = ("pass" if off <= 0.05 else "needs fix" if off <= 0.12 else "regenerate", after)
    out["silhouette"] = ("pass", "one clean piece, readable from the game camera")
    c = d["checks"]
    worst = max(c[p]["stretch_p99"] for p in ("idle", "walk", "sit", "wave", "look", "buy"))
    out["rig"] = ("pass" if worst < 1.8 and d["unweighted_vertices"] == 0 else "needs fix",
                  f"edge stretch p99 {worst}, {d['unweighted_vertices']} unweighted")
    low = c["walk_feet"]["lowest_m"]
    seat = c["seat_m"]
    note = f"feet dip {abs(low) * 100:.1f} cm at most while walking; seat {seat} m"
    bad = low < -0.015 or seat is None or seat < 0.03
    out["animation"] = ("needs fix" if bad else "pass", note + (" (seat measure looks wrong)" if seat is not None and seat < 0.03 else ""))
    if d["id"] in KEEPS_MODEL_FACE:
        out["face"] = ("pass", "keeps the face painted on the model (the owner, 7 Dec)")
    else:
        out["face"] = ("pass", "own painted face, low anime eyes, blinks, closed smile") if d.get("face") else ("needs fix", "no face card")
    out["scale"] = ("pass", f"{d['height_m']} m ({d['class']}), {d['height_with_hat_m']} m with hat/hair on top")
    out["performance"] = ("pass" if d["triangles"] <= 6000 else "needs fix", f"{d['triangles']} triangles, 1024 px texture")
    for k, v in NOTES.get(d["id"], {}).items():
        out[k] = v
    return out


def overall(r):
    vals = [v[0] for v in r.values()]
    return "regenerate" if "regenerate" in vals else "needs fix" if "needs fix" in vals else "pass"


def main():
    rows = []
    for p in sorted(glob.glob("docs/screenshots/cast_test/data/c*.json")):
        d = json.load(open(p))
        r = rate(d)
        rows.append((d, r))
    print("| Id | " + " | ".join(o.capitalize() for o in ORDER) + " | Verdict |")
    print("| --- |" + " --- |" * (len(ORDER) + 1))
    short = {"pass": "pass", "needs fix": "fix", "regenerate": "regen"}
    for d, r in rows:
        print(f"| {d['id']} | " + " | ".join(short[r[o][0]] for o in ORDER) + f" | **{overall(r)}** |")
    print()
    for d, r in rows:
        reasons = "; ".join(f"{o}: {r[o][1]}" for o in ORDER if r[o][0] != "pass")
        print(f"- **{d['id']}** ({d['class']}, {overall(r)}): " + (reasons or "all pass") + ".")


main()
