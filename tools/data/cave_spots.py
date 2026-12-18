"""D1178 (the owner: "more caves in the forest and the mountain so the animals can escape; the animals appear near the
caves"): shared by forest_layout.py and mountain_layout.py. Picks cave places with room round them among a layout's
pieces, and animal spots in front of each cave (deterministic)."""
import math
import random


def _clear(x, z, pieces, extra):
    pts = [(p[2], p[3]) for p in pieces] + extra
    return min(math.hypot(x - a, z - b) for a, b in pts) if pts else 99.0


def pick_caves(pieces, bounds, n, keep_out, room=4.2, apart=30.0):
    """n cave places (x, z, yaw facing the middle) near the edges of bounds (x0, z0, w, d), room metres from every
    piece; keep_out(x, z) -> True where none may go (the path, the lake)."""
    x0, z0, w, d = bounds
    cands = []
    for i in range(0, int(w) + 1, 2):
        for j in range(0, int(d) + 1, 2):
            x, z = x0 + i, z0 + j
            edge = min(x - x0, x0 + w - x, z - z0, z0 + d - z)
            if edge < 7.0 or edge > 16.0 or keep_out(x, z):
                continue
            c = _clear(x, z, pieces, [])
            if c >= room:
                cands.append((c, x, z))
    cands.sort(key=lambda t: (-t[0], t[1], t[2]))
    out = []
    for c, x, z in cands:
        if all(math.hypot(x - a, z - b) >= apart for a, b, _y in out):
            out.append((x, z, round(math.degrees(math.atan2(-x, -z)), 1)))  # (its mouth towards the middle)
        if len(out) >= n:
            break
    return out


def spots_by(cave, k, pieces, taken, keep_out, seed):
    """k animal spots 4.5–9 m in front of a cave, 2.4 m from every piece and from each other."""
    rnd = random.Random(seed)
    x, z, yaw = cave
    face = math.radians(yaw)
    out = []
    for _ in range(3000):
        if len(out) >= k:
            break
        a = face + rnd.uniform(-1.1, 1.1)
        r = rnd.uniform(4.5, 9.0)
        px, pz = round(x + math.sin(a) * r, 2), round(z + math.cos(a) * r, 2)
        if keep_out(px, pz) or _clear(px, pz, pieces, taken + [(x, z)]) < 2.4:
            continue
        taken.append((px, pz))
        out.append((px, pz, round(rnd.uniform(0, 360), 1)))
    return out
