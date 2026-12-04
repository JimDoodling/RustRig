"""Cut each painted animal into a body and its legs, so the game can walk them (art/world/wild -> art/world/wild_rig).

    python -I animal_rig.py <wild_dir> <out_dir> [--debug dbg_dir]

The animals are painted side-on, facing right, standing on their feet. For each one:
1. The belly line: going down the picture, the first row (in the lower part) where the painted width drops well
   below the body's: under it there are only legs.
2. The legs: the separate shapes under the belly line (each down to its foot). Each leg is cut a little above the
   belly line (a few rows of overlap) so it still reaches into the body when it swings; its pivot (the hip or
   shoulder) is the middle of its top edge, at the belly line.
3. The body: the whole picture minus what lies under the belly line (the legs). In the game the legs are drawn
   behind the body, so the overlap at the hips is hidden.
Each leg is tagged with a gait phase (0 or 0.5 of a stride): the legs alternate front to back, and in a pair at the
same end of the body the two are opposite, as in a trot (diagonal legs move together).
Animals with no legs to cut, or whose legs can't be cut cleanly from the painting, get a `mode` instead: 'slither'
(snake: the game waves the body in vertical slices), 'ripple' (many or tiny legs - beetle, scorpion, rat, lizard: the
band under the belly line is skewed to and fro in slices, so the legs paddle) or 'wings' (vulture: the part above
the shoulder line beats about it).

Writes <out_dir>/<name>_body.png, <name>_leg<i>.png and rig.json:
  {name: {"size": [w, h], "mode": "legs"|"slither"|"wings", "belly": y,
          "legs": [{"file", "x", "y", "w", "h", "px", "py", "phase", "far"}], "wing": {...}}}
(all in the source picture's pixels; the game scales by the animal's height).
"""
import json
import os
import sys

import cv2
import numpy as np
from PIL import Image

MODES = {"snake": "slither", "vulture": "wings", "lizard": "ripple", "rat": "ripple", "beetle": "ripple",
         "scorpion": "ripple"}
OVERLAP = 0.22        # legs start this share of the leg length above the belly line


def _feet(alpha, y):
    """the separate shapes in rows y.. that stand on the ground (reach the bottom few rows) and are narrow: legs"""
    h, w = alpha.shape
    sub = (alpha[y:] > 40).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(sub, connectivity=8)
    out = []
    for i in range(1, n):
        x, yy, ww, hh, area = st[i]
        if yy + hh >= sub.shape[0] - max(3, int(h * 0.04)) and ww < w * 0.3 and area > 20:
            out.append(i)
    return out


def belly_line(alpha):
    """the highest row under which the legs are still separate shapes: scanning up from the feet, the last row
    before they join the body"""
    h, w = alpha.shape
    best = None
    for y in range(h - max(4, h // 20), int(h * 0.3), -2):
        k = len(_feet(alpha, y))
        if k >= 2:
            best = y
        elif best is not None:
            break
    return best if best is not None else int(h * 0.72)


def legs_of(alpha, yb):
    h, w = alpha.shape
    sub = (alpha[yb:] > 40).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(sub, connectivity=8)
    legs = []
    for i in range(1, n):
        x, y, ww, hh, area = st[i]
        if y + hh < sub.shape[0] - max(3, int(h * 0.04)) or ww > w * 0.3 or area < 20:
            continue                      # a tuft, a tail or a head: not a leg standing on the ground
        # only the columns that reach the ground are leg: a low tail or a belly fold joined to the leg stays body
        m = lab == i
        band = y + hh - max(4, int(hh * 0.3))      # a column is leg if it reaches the lowest third of the shape
        keep = m[band:].any(0)
        keep = cv2.dilate(keep.astype(np.uint8)[None, :], np.ones((1, 7), np.uint8))[0] > 0
        lab[m & ~keep[None, :]] = 0
        cols = np.where(keep & m.any(0))[0]
        if len(cols) == 0:
            continue
        legs.append((int(cols.min()), int(cols.max() - cols.min() + 1), i))
    # a pair painted touching (near and far leg overlapping at the top) comes out as one shape: split it at the
    # emptiest column between them, low down where the two legs are apart
    out = []
    nxt = n
    for (x, ww, i) in sorted(legs):
        m = lab == i
        hh = m.shape[0]
        low = m[int(hh * 0.45):]
        cov = low.sum(0)[x:x + ww].astype(np.float32)
        if ww > 12 and cov.max() > 0:
            a0, a1 = int(ww * 0.25), int(ww * 0.75)
            j = a0 + int(np.argmin(cov[a0:a1]))
            left_has, right_has = cov[:j].max() if j > 0 else 0, cov[j + 1:].max() if j + 1 < ww else 0
            if cov[j] <= cov.max() * 0.25 and left_has > 0 and right_has > 0:
                cut = x + j
                lab[(lab == i) & (np.arange(lab.shape[1])[None, :] > cut)] = nxt
                out.append((x, j, i))
                out.append((cut + 1, ww - j - 1, nxt))
                nxt += 1
                continue
        out.append((x, ww, i))
    out.sort()
    return out, lab


def main():
    src, out = sys.argv[1], sys.argv[2]
    dbg = sys.argv[sys.argv.index("--debug") + 1] if "--debug" in sys.argv else None
    os.makedirs(out, exist_ok=True)
    if dbg:
        os.makedirs(dbg, exist_ok=True)
    rig = {}
    for f in sorted(os.listdir(src)):
        if not f.endswith(".png"):
            continue
        name = f[:-4]
        im = np.asarray(Image.open(os.path.join(src, f)).convert("RGBA")).copy()
        h, w = im.shape[:2]
        a = im[..., 3]
        mode = MODES.get(name, "legs")
        entry = {"size": [w, h], "mode": mode, "legs": []}
        if mode == "legs":
            yb = belly_line(a)
            legs, lab = legs_of(a, yb)
            entry["belly"] = yb
            leg_len = h - yb
            ov = max(4, int(leg_len * OVERLAP))
            body = im.copy()
            mid = w * 0.5
            for k, (lx, lw, li) in enumerate(legs):
                m = np.zeros((h, w), bool)
                m[yb:] = lab == li
                # widen the leg's mask up into the body by `ov` rows over its own top span
                top_cols = np.where(m[yb])[0]
                if len(top_cols) == 0:
                    top_cols = np.arange(lx, lx + lw)
                c0, c1 = max(0, top_cols.min() - 2), min(w, top_cols.max() + 3)
                m[yb - ov: yb, c0:c1] = a[yb - ov: yb, c0:c1] > 40
                # take the leg's soft outline with it (the faint edge pixels under the alpha threshold)
                soft = cv2.dilate(m.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0
                soft[:yb] = False
                m = m | (soft & (a > 0) & (np.pad(lab, ((yb, 0), (0, 0))) == 0))
                ys, xs = np.where(m)
                x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
                piece = np.zeros((y1 - y0, x1 - x0, 4), np.uint8)
                sub = im[y0:y1, x0:x1]
                piece[m[y0:y1, x0:x1]] = sub[m[y0:y1, x0:x1]]
                fn = "%s_leg%d.png" % (name, k)
                Image.fromarray(piece, "RGBA").save(os.path.join(out, fn))
                px = float((c0 + c1) * 0.5)
                front = px > mid
                entry["legs"].append({"file": fn, "x": int(x0), "y": int(y0), "w": int(x1 - x0), "h": int(y1 - y0),
                                      "px": px, "py": float(yb), "front": bool(front)})
                body[yb:][m[yb:]] = 0
            # front or hind: split the legs at the widest gap between them (the belly), not at the picture's middle
            # (a big head or horns push the middle forward)
            ls = sorted(entry["legs"], key=lambda l: l["px"])
            if len(ls) >= 2:
                gaps = [ls[i + 1]["px"] - ls[i]["px"] for i in range(len(ls) - 1)]
                cut = int(np.argmax(gaps))
                for i, l in enumerate(ls):
                    l["front"] = i > cut
            # gait: at each end of the body the legs alternate; diagonal legs share a phase (a trot). With more legs
            # (beetle, scorpion) they simply alternate along the body (a ripple gait)
            back = [l for l in entry["legs"] if not l["front"]]
            frontl = [l for l in entry["legs"] if l["front"]]
            if len(entry["legs"]) <= 4:
                for i, l in enumerate(back):
                    l["phase"] = 0.0 if i % 2 == 0 else 0.5
                    l["far"] = i % 2 == 1
                for i, l in enumerate(frontl):
                    l["phase"] = 0.5 if i % 2 == 0 else 0.0
                    l["far"] = i % 2 == 0 and len(frontl) > 1
                if len(back) == 1:
                    back[0]["far"] = False
            else:
                for i, l in enumerate(entry["legs"]):
                    l["phase"] = 0.5 * (i % 2)
                    l["far"] = i % 2 == 1
            Image.fromarray(body, "RGBA").save(os.path.join(out, "%s_body.png" % name))
            entry["body"] = "%s_body.png" % name
        else:
            # no cut pieces: the game moves the painting itself (slices for ripple and slither, the top for wings)
            entry["body"] = ""
            if mode == "ripple":
                entry["belly"] = belly_line(a)
            if mode == "wings":
                # the wings: the painted part above the shoulder line (the top 45%), beating about the shoulder
                ys = np.where(a.max(1) > 40)[0]
                sh = int(ys[0] + (ys[-1] - ys[0]) * 0.45)
                cols = np.where(a[sh] > 40)[0]
                entry["wing"] = {"y": sh, "px": float(cols.mean()) if len(cols) else w * 0.5, "py": float(sh)}
        rig[name] = entry
        if dbg:
            vis = Image.new("RGBA", (w * 2 + 20, h), (120, 150, 190, 255))
            vis.alpha_composite(Image.fromarray(im, "RGBA"), (0, 0))
            if entry["body"]:
                vis.alpha_composite(Image.open(os.path.join(out, entry["body"])), (w + 20, 0))
            arr = np.asarray(vis).copy()
            if "belly" in entry:
                arr[entry["belly"], :w] = [255, 0, 0, 255]
            for l in entry["legs"]:
                lp = Image.open(os.path.join(out, l["file"]))
                t = Image.fromarray(arr, "RGBA")
                tinted = Image.fromarray(np.where(np.asarray(lp)[..., 3:4] > 0, [255, 220, 0, 200] if not l["far"] else [0, 220, 255, 200], 0).astype(np.uint8), "RGBA")
                t.alpha_composite(tinted, (w + 20 + l["x"], l["y"]))
                arr = np.asarray(t).copy()
                cy, cx = int(l["py"]), int(l["px"])
                arr[max(0, cy - 3):cy + 3, max(0, cx - 3):cx + 3] = [255, 0, 0, 255]
            Image.fromarray(arr, "RGBA").convert("RGB").save(os.path.join(dbg, name + ".png"))
        print(name, mode, "belly", entry.get("belly"), "legs", len(entry["legs"]))
    json.dump(rig, open(os.path.join(out, "rig.json"), "w"), indent=1)


if __name__ == "__main__":
    main()
