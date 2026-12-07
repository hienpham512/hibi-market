"""Composes each cast face's layers the way face_layers.gdshader stacks them, on skin: one row per character
(neutral, blink, happy, surprised, worried, sleepy), saved to docs/screenshots/cast_test/faces_painted.png."""
import numpy as np
from PIL import Image

import glob
import os

IDS = sorted(os.path.basename(p)[5:-4] for p in glob.glob("assets/models/characters/*/face_c*.png"))
EYES = [1, 2, 3, 1, 11, 1, 1, 1]
MOUTHS = [5, 5, 6, 7, 5, 8, 6, 7]
LIFT = [0, 0, .015, .04, -.012, .025, 0, 0]
BLUSH = [.6, .6, 1, .7, .5, .4, .6, .6]
SHOW = [0, 1, 2, 3, 5, 4]


def over(b, a):
    al = a[..., 3:]
    return np.concatenate([a[..., :3] * al + b[..., :3] * (1 - al), np.maximum(b[..., 3:], al)], -1)


rows = []
for cid in IDS:
    A = np.asarray(Image.open(f"assets/models/characters/{cid}/face_{cid}.png").convert("RGBA")).astype(float) / 255
    n = A.shape[1] // 4
    cell = lambda i: A[(i // 4) * n:(i // 4 + 1) * n, (i % 4) * n:(i % 4 + 1) * n]
    row = []
    for e in SHOW:
        c = np.zeros((n, n, 4))
        c[..., :3] = np.array((240, 200, 170)) / 255
        c[..., 3] = 1
        b = cell(9).copy()
        b[..., 3] *= BLUSH[e]
        c = over(over(c, b), cell(10))
        if EYES[e] == 1:
            w = cell(0)
            ir = cell(1).copy()
            ir[..., 3] *= w[..., 3]
            c = over(over(over(c, w), ir), cell(12))
        else:
            c = over(c, cell(EYES[e]))
        c = over(over(c, np.roll(cell(4), -int(LIFT[e] * n), axis=0)), cell(MOUTHS[e]))
        row.append(c[int(n * 0.25):int(n * 0.78), :, :3])
    rows.append(np.concatenate(row, 1))
img = Image.fromarray((np.concatenate(rows, 0) * 255).astype(np.uint8))
img.save("docs/screenshots/cast_test/faces_painted.png")
print("wrote docs/screenshots/cast_test/faces_painted.png", img.size)
