# Put the painted pieces on a pose (the ragdoll's 11 points, metres, y up) the way the game will, for a look.
import sys, json, math, os
from PIL import Image, ImageEnhance
HEAD, SHOULDER, HIP, ELBOW, HAND, KNEE, FOOT, ELBOW_FAR, HAND_FAR, KNEE_FAR, FOOT_FAR = range(11)
ORDER = [('upper_arm', SHOULDER, ELBOW_FAR, True), ('forearm', ELBOW_FAR, HAND_FAR, True),
         ('thigh', HIP, KNEE_FAR, True), ('shin', KNEE_FAR, FOOT_FAR, True),
         ('head', SHOULDER, HEAD, False), ('torso', SHOULDER, HIP, False),
         ('thigh', HIP, KNEE, False), ('shin', KNEE, FOOT, False),
         ('upper_arm', SHOULDER, ELBOW, False), ('forearm', ELBOW, HAND, False)]
def draw(canvas, d, pts, pxm, origin, size=1.0, far_dark=0.6):
    info = json.load(open(os.path.join(d, 'parts.json')))
    for name, a, b, far in ORDER:
        p = info['parts'][name]; im = Image.open(os.path.join(d, name + '.png')).convert('RGBA')
        if far:
            r, g, bl, al = im.split(); rgb = ImageEnhance.Brightness(Image.merge('RGB', (r, g, bl))).enhance(far_dark)
            im = Image.merge('RGBA', (*rgb.split(), al))
        A = p['from']; B = p['to']
        P = (origin[0] + pts[a][0] * pxm, origin[1] - pts[a][1] * pxm); Q = (origin[0] + pts[b][0] * pxm, origin[1] - pts[b][1] * pxm)
        s = math.hypot(Q[0] - P[0], Q[1] - P[1]) / math.hypot(B[0] - A[0], B[1] - A[1])
        rot = math.atan2(Q[1] - P[1], Q[0] - P[0]) - math.atan2(B[1] - A[1], B[0] - A[0])
        # inverse affine: canvas pixel -> sprite pixel
        c, sn = math.cos(rot), math.sin(rot)
        ia = c / s; ib = sn / s; id_ = -sn / s; ie = c / s
        ic = A[0] - (ia * P[0] + ib * P[1]); if_ = A[1] - (id_ * P[0] + ie * P[1])
        layer = im.transform(canvas.size, Image.AFFINE, (ia, ib, ic, id_, ie, if_), Image.BICUBIC)
        canvas.alpha_composite(layer)
if __name__ == '__main__':
    d, out = sys.argv[1], sys.argv[2]
    L = json.load(open(os.path.join(d, 'parts.json')))['lengths']
    hip = (0.0, L['shin'] + L['thigh']); sh = (0.0, hip[1] + L['spine'])
    stand = [(0.03, sh[1] + L['neck']), sh, hip, (0.02, sh[1] - L['upper_arm']), (0.04, sh[1] - L['upper_arm'] - L['forearm']),
             (0.0, L['shin']), (0.0, 0.0), (-0.02, sh[1] - L['upper_arm']), (-0.03, sh[1] - L['upper_arm'] - L['forearm']), (-0.01, L['shin']), (-0.02, 0.0)]
    # sitting at a wheel
    hp = (0.0, 0.5); shs = (-0.12, 0.5 + L['spine'] * 0.97)
    sit = [(shs[0] + 0.08, shs[1] + L['neck']), shs, hp, (shs[0] + 0.12, shs[1] - 0.24), (shs[0] + 0.45, shs[1] - 0.2),
           (0.29, 0.62), (0.40, 0.15), (shs[0] + 0.10, shs[1] - 0.24), (shs[0] + 0.43, shs[1] - 0.18), (0.28, 0.60), (0.37, 0.14)]
    pxm = 213.33
    cv = Image.new('RGBA', (900, 460), (112, 136, 104, 255))
    ref = Image.open('/home/claude/rr/rebuild/game/art/driver/idle_0.png').convert('RGBA')
    ref = ref.resize((int(256 * pxm / 106.67), int(256 * pxm / 106.67)), Image.BICUBIC)
    cv.alpha_composite(ref, (0, 460 - int(234.67 * pxm / 106.67) - 20))
    draw(cv, d, stand, pxm, (420, 440))
    draw(cv, d, sit, pxm, (650, 440))
    cv.save(out)
