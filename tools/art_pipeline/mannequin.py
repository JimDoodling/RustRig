"""Draw a mannequin walk-cycle pose guide on magenta for an image model to dress a character over.

  python -I mannequin.py <out.png> [W=1920] [H=1080] [frames=10] [cols=5]

Why not a photo or a gray 3D model: from the side, the two halves of a walk have the same silhouette, so a model
can't tell which arm and leg are the near ones and paints the same limb forward in both halves (no switching). Here
the NEAR arm and leg are pale blue and the FAR arm and leg dark brown, so the swap is unmistakable.
Body: tapered limbs with round joints, a shaped torso and pelvis, hands, shoes and a head with a nose. Facing left.
Motion: a 10-frame walk (contact, down, passing, up, contact for each foot); the arms swing opposite the legs, the
body dips after each contact and rises at passing. The lowest foot always stands on one ground line.
"""
import math
import sys
from PIL import Image, ImageDraw

out = sys.argv[1]
W = int(sys.argv[2]) if len(sys.argv) > 2 else 1920
Hc = int(sys.argv[3]) if len(sys.argv) > 3 else 1080
N = int(sys.argv[4]) if len(sys.argv) > 4 else 10
COLS = int(sys.argv[5]) if len(sys.argv) > 5 else 5
ROWS = (N + COLS - 1) // COLS
cw, ch = W / COLS, Hc / ROWS
H = ch * .82                      # figure height
L = {"thigh": .25 * H, "shin": .24 * H, "torso": .29 * H, "neck": .035 * H, "head": .062 * H,
     "uarm": .17 * H, "farm": .15 * H, "foot": .1 * H}
NEAR = (150, 200, 245)            # pale blue
FAR = (95, 62, 40)                # dark brown
BODY = (178, 178, 178)
BG = (255, 0, 255)


def pose(i):
    p = i / N * 2 * math.pi
    def leg(q):
        q %= 2 * math.pi
        th = 24 * math.cos(q)                           # thigh angle, + forward
        swing = max(0.0, -math.sin(q))                  # the leg moving forward: lifted, knee bent
        load = 14 * math.sin(q) * (1 - q / math.pi) if q < math.pi else 0.0   # the knee gives a little after contact
        kn = 4 + 55 * swing ** 1.2 + load
        foot = -12 * swing + (8 if q < .6 else 0)       # toe up at contact, trailing toe down when lifted
        return th, kn, foot
    arm = lambda q: (-26 * math.cos(q), 14 + 22 * max(0.0, math.cos(q)))   # opposite the same-side leg
    return {"lean": 5, "legs": (leg(p), leg(p + math.pi)), "arms": (arm(p), arm(p + math.pi))}


def seg(a, ang, ln):
    r = math.radians(ang)          # from straight down, + forward (right)
    return (a[0] + ln * math.sin(r), a[1] + ln * math.cos(r))


def capsule(d, a, b, wa, wb, col):
    dx, dy = b[0] - a[0], b[1] - a[1]
    ln = math.hypot(dx, dy) or 1.0
    nx, ny = -dy / ln, dx / ln
    d.polygon([(a[0] + nx * wa / 2, a[1] + ny * wa / 2), (b[0] + nx * wb / 2, b[1] + ny * wb / 2),
               (b[0] - nx * wb / 2, b[1] - ny * wb / 2), (a[0] - nx * wa / 2, a[1] - ny * wa / 2)], fill=col)
    for c, w in ((a, wa), (b, wb)):
        d.ellipse((c[0] - w / 2, c[1] - w / 2, c[0] + w / 2, c[1] + w / 2), fill=col)


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


sheet = Image.new("RGB", (W, Hc), BG)
for i in range(N):
    P = pose(i)
    cell = Image.new("RGB", (int(cw), int(ch)), BG)
    d = ImageDraw.Draw(cell)
    cx = cw * .5
    ground = ch * .94
    legs = []
    for th, kn, ft in P["legs"]:
        knee = seg((0, 0), th, L["thigh"])
        ank = seg(knee, th - kn, L["shin"])
        legs.append((knee, ank, ft))
    low = max(a[1] + .03 * H for _, a, _ in legs)
    hip = (cx - .02 * H, ground - low)
    o = lambda q: (q[0] + hip[0], q[1] + hip[1])
    sh = seg(hip, 180 - P["lean"], L["torso"])
    neck = seg(sh, 180 - P["lean"], L["neck"])
    hc = seg(neck, 180 - P["lean"], L["head"] * 1.05)

    def draw_leg(k, col):
        knee, ank, ft = o(legs[k][0]), o(legs[k][1]), legs[k][2]
        capsule(d, hip, knee, .105 * H, .075 * H, col)
        capsule(d, knee, ank, .072 * H, .05 * H, col)
        toe = seg(ank, 90 + ft, L["foot"])
        heel = seg(ank, -90 + ft, .025 * H)
        capsule(d, heel, toe, .055 * H, .04 * H, shade(col, .8))

    def draw_arm(k, col):
        s, e = P["arms"][k]
        elb = seg(sh, s, L["uarm"])
        hand = seg(elb, s + e, L["farm"])
        capsule(d, sh, elb, .062 * H, .048 * H, col)
        capsule(d, elb, hand, .046 * H, .038 * H, col)
        hd = .03 * H
        d.ellipse((hand[0] - hd, hand[1] - hd, hand[0] + hd, hand[1] + hd * 1.3), fill=shade(col, .85))

    draw_arm(1, FAR)
    draw_leg(1, FAR)
    capsule(d, hip, sh, .15 * H, .17 * H, BODY)                     # torso, broader at the chest
    d.ellipse((hip[0] - .085 * H, hip[1] - .06 * H, hip[0] + .085 * H, hip[1] + .07 * H), fill=shade(BODY, .92))
    capsule(d, sh, neck, .05 * H, .045 * H, BODY)
    hr = L["head"]
    d.ellipse((hc[0] - hr, hc[1] - hr * 1.18, hc[0] + hr, hc[1] + hr * 1.1), fill=BODY)
    nose = seg(hc, 90 - P["lean"], hr * .95)
    d.ellipse((nose[0] - hr * .22, nose[1] - hr * .12, nose[0] + hr * .22, nose[1] + hr * .22), fill=BODY)
    draw_leg(0, NEAR)
    draw_arm(0, NEAR)
    r_, c_ = divmod(i, COLS)
    sheet.paste(cell.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (int(c_ * cw), int(r_ * ch)))   # face left
sheet.save(out)
print("saved", out)
