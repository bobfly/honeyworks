"""Moss the bear, v4: chubby, soft, sleepy. Drawing frame 520 x 600, feet at (260, 600).
Each part is drawn in the drawing frame; build.py crops it into its own SVG."""
from ink import *
from palette import *

SLUG = "moss-bear"
FRAME = (520, 600)
W = 13.0          # silhouette line (drawing units; Moss is shown at 0.69)
WI = 6.0          # inner lines

# pivots shared with game/characters/moss_bear.gd (written into parts.gd)
PIVOT = {
    "shadow": (260, 578), "foot_l": (178, 566), "foot_r": (342, 566),
    "body": (260, 420), "head": (260, 318), "leaf": (392, 56),
    "mouth": (260, 246), "pupils": (260, 170), "lid_l": (206, 131), "lid_r": (314, 131),
    "brows": (260, 118), "eyes_happy": (260, 168), "eyes_wide": (260, 168),
    "arm_l": (150, 352), "fore_l": (128, 432), "arm_r": (370, 352), "fore_r": (392, 432),
}

EYE_L, EYE_R = (206, 168), (314, 168)
EYE_RX, EYE_RY = 31, 35


def sym(right_half, cx=260):
    """A symmetric shape from its right half (top centre to bottom centre)."""
    return right_half + mirror(right_half[1:-1], cx)


def head():
    out = []
    # ears, behind the head
    for ex, sgn in ((128, -1), (392, 1)):
        ear = ellipse_pts(ex, 82, 50, 48)
        inner = ellipse_pts(ex + 4 * -sgn, 88, 27, 25)
        out.append(shaded(ear, MOSS, W, inner=fill(inner, INNER_EAR) + brush(
            [(ex - 18, 100), (ex, 108), (ex + 18, 100)], 4, MOSS[1], opacity=0.7)))
    shape = sym([(260, 44), (300, 46), (352, 62), (398, 104), (424, 158), (432, 194),
                 (464, 212, "c"), (436, 226), (458, 248, "c"), (424, 258), (398, 292), (352, 318),
                 (300, 330), (260, 332)])
    # head tuft: a few fur spikes, drawn behind the head so only the tips show
    top = [(222, 64), (234, 26, "c"), (250, 50), (266, 18, "c"), (276, 50), (294, 32, "c"), (302, 64), (262, 80)]
    inner = []
    # forehead fur strokes and a little shading under the hairline
    for pts in ([(222, 78), (232, 96), (230, 112)], [(298, 74), (292, 92), (296, 108)],
                [(150, 150), (142, 172), (146, 190)], [(372, 150), (380, 172), (376, 190)]):
        inner.append(brush(pts, 5, MOSS[1], (0.3, 0.5), opacity=0.8))
    inner.append(blush(160, 244, 40, 24))
    inner.append(blush(360, 244, 40, 24))
    out.append(shaded(top, MOSS, W * 0.8, light=0, rim=False))
    hi = transform(shape, 70, -62, 0.42, 0.34)
    out.append(shaded(shape, MOSS, W, inner="\n".join(inner), hi_shape=hi, shadow=0.1))
    # muzzle
    muzzle = sym([(260, 192), (300, 194), (334, 214), (346, 244), (330, 274), (296, 290), (260, 294)])
    out.append(shaded(muzzle, MOSS_CREAM, WI * 1.1, light=0.12, hi_size=0.5, var=0.6))
    # nose
    nose = [(260, 196), (282, 198), (290, 208), (280, 222), (260, 232), (240, 222), (230, 208), (238, 198)]
    out.append(shaded(nose, NOSE, WI * 0.9, shadow=0.0, light=0.0, rim=False))
    out.append(fill(ellipse_pts(270, 204, 9, 5), NOSE[2], 0.9))
    # eye whites
    for ex, ey in (EYE_L, EYE_R):
        e = ellipse_pts(ex, ey, EYE_RX, EYE_RY)
        out.append(shaded(e, EYE, WI, shadow=0.1, light=0.0, rim=False, var=0.7))
    return "\n".join(out)


def pupils():
    out = []
    for ex, ey in (EYE_L, EYE_R):
        out.append(fill(ellipse_pts(ex + 3, ey + 6, 17, 19), INK))
        out.append(fill(ellipse_pts(ex + 9, ey - 2, 6.5, 6.5), "#ffffff"))
        out.append(fill(ellipse_pts(ex - 2, ey + 14, 3.2, 3.2), "#ffffff"))
    return "\n".join(out)


def lid(side):
    ex, ey = EYE_L if side == "l" else EYE_R
    # top half of the eye (a little bigger, to cover its outline), bottom edge is the lash line
    top = []
    import math
    for i in range(9):
        a = math.pi + math.pi * i / 8
        top.append((ex + (EYE_RX + 4) * math.cos(a), ey + (EYE_RY + 4) * math.sin(a)))
    low = [(ex + EYE_RX + 4, ey - 2), (ex + 10, ey + 2), (ex - 10, ey + 2), (ex - EYE_RX - 4, ey - 2)]
    shape = top + low[1:3]
    out = [fill(shape, MOSS[0]), fill(transform(shape, 0, 0, 0.9, 0.55, about=(ex, ey - 20)), MOSS[2], 0.4)]
    out.append(brush(top, WI, INK, (0.05, 0.05)))
    out.append(brush([(ex - EYE_RX - 6, ey - 4), (ex - 12, ey + 3), (ex + 12, ey + 3), (ex + EYE_RX + 6, ey - 4)],
                     WI * 1.35, INK, (0.25, 0.25)))
    return "\n".join(out)


def brows():
    return "\n".join([
        brush([(176, 122), (204, 112), (236, 118)], 9, INK_SOFT, (0.35, 0.45)),
        brush([(284, 118), (316, 112), (344, 122)], 9, INK_SOFT, (0.45, 0.35)),
    ])


def fur_patch(cx, cy, rx, ry, color):
    """Covers the open eye with fur that fades out at its edge (no visible patch)."""
    gid = uid("g")
    return (f'<radialGradient id="{gid}"><stop offset="0" stop-color="{color}"/><stop offset="0.87" stop-color="{color}"/>'
            f'<stop offset="1" stop-color="{color}" stop-opacity="0"/></radialGradient>'
            f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="url(#{gid})"/>')


def eyes_happy():
    out = []
    for ex, ey in (EYE_L, EYE_R):
        out.append(fur_patch(ex, ey, EYE_RX + 14, EYE_RY + 14, MOSS[0]))
        out.append(brush([(ex - 26, ey + 8), (ex, ey - 14), (ex + 26, ey + 8)], 9, INK, (0.25, 0.25)))
    out.append(blush(162, 222, 34, 18, opacity=0.7))
    out.append(blush(358, 222, 34, 18, opacity=0.7))
    return "\n".join(out)


def eyes_wide():
    out = []
    for ex, ey in (EYE_L, EYE_R):
        e = ellipse_pts(ex, ey - 4, EYE_RX + 6, EYE_RY + 8)
        out.append(shaded(e, EYE, WI, shadow=0.08, light=0, rim=False))
        out.append(fill(ellipse_pts(ex, ey, 9, 10), INK))
        out.append(fill(ellipse_pts(ex + 3, ey - 3, 3, 3), "#ffffff"))
    return "\n".join(out)


def mouth(kind):
    cx = 260
    stem = brush([(cx, 230), (cx, 244)], 5, INK, (0.0, 0.3))
    if kind == "smile":
        return stem + brush([(cx - 30, 240), (cx - 14, 254), (cx, 248), (cx + 14, 254), (cx + 30, 240)], 6, INK, (0.25, 0.25))
    if kind == "open":
        shape = [(cx - 32, 244), (cx, 250), (cx + 32, 244), (cx + 22, 272), (cx, 280), (cx - 22, 272)]
        tongue = [(cx - 16, 272), (cx, 262), (cx + 16, 272), (cx, 282)]
        return stem + shaded(shape, (MOUTH, MOUTH, MOUTH), WI, shadow=0, light=0, rim=False,
                             inner=fill(tongue, TONGUE))
    if kind == "gulp":
        o = ellipse_pts(cx, 262, 15, 17)
        return stem + shaded(o, (MOUTH, MOUTH, MOUTH), WI, shadow=0, light=0, rim=False)
    if kind == "wince":
        return stem + brush([(cx - 30, 254), (cx - 18, 246), (cx - 6, 256), (cx + 6, 246), (cx + 18, 256), (cx + 30, 248)],
                            6, INK, (0.2, 0.2), tension=0.6)
    raise ValueError(kind)


def leaf():
    shape = [(392, 56, "c"), (406, 36), (432, 18), (464, 12, "c"), (458, 40), (436, 58), (410, 62)]
    return "\n".join([
        shaded(shape, LEAF, WI * 1.1, light=0.1),
        brush([(396, 54), (424, 38), (454, 18)], 3.5, LEAF[1], (0.1, 0.4)),
    ])


def body():
    shape = sym([(260, 286), (318, 292), (374, 322), (414, 380), (434, 450), (432, 520),
                 (408, 566), (350, 588), (260, 594)])
    belly = sym([(260, 372), (282, 366, "c"), (290, 380), (312, 372, "c"), (320, 388), (346, 398), (366, 440),
                 (364, 500), (340, 552), (300, 576), (260, 580)])
    inner = [shaded(belly, MOSS_CREAM, WI, light=0.15, hi_size=0.55, var=0.6, rim=False),
             brush([(252, 470), (260, 482), (268, 470)], 4, MOSS_CREAM[1], (0.3, 0.3)),
             brush([(118, 430), (112, 460), (116, 486)], 5, MOSS[1], (0.4, 0.4), opacity=0.8),
             brush([(402, 430), (408, 460), (404, 486)], 5, MOSS[1], (0.4, 0.4), opacity=0.8)]
    return shaded(shape, MOSS, W, inner="\n".join(inner), shadow=0.12, light=0.12, hi_size=0.5)


def foot(side):
    cx = 178 if side == "l" else 342
    shape = [(cx - 64, 572), (cx - 52, 540), (cx - 10, 528), (cx + 40, 534), (cx + 64, 560), (cx + 52, 588), (cx, 594), (cx - 50, 590)]
    pads = [fill(ellipse_pts(cx + dx, 578 + dy, 10, 8), MOSS_CREAM[0]) for dx, dy in ((-28, 0), (0, 4), (28, 0))]
    pads += [outline(ellipse_pts(cx + dx, 578 + dy, 10, 8), 4, 0.3, INK_SOFT) for dx, dy in ((-28, 0), (0, 4), (28, 0))]
    return shaded(shape, MOSS, W, light=0.1) + "\n" + "\n".join(pads)


def arm(side):
    """Upper arm, shoulder to elbow (pivot at the shoulder). The forearm covers its lower end."""
    up = [(150, 322), (178, 338), (172, 392), (156, 438), (124, 456), (100, 440), (102, 392), (118, 344)]
    tuft = [(104, 420), (84, 430, "c"), (100, 444), (88, 456, "c"), (110, 454)]
    if side == "r":
        up, tuft = mirror(up, 260), mirror(tuft, 260)
    return shaded(tuft, MOSS, W * 0.8, light=0, rim=False) + "\n" + shaded(up, MOSS, W, light=0.1, hi_size=0.4)


def fore(side, honey=False):
    """Forearm and paw, elbow to the paw resting on the belly (pivot at the elbow).
    No ink across the elbow end, so the two pieces read as one arm."""
    # starts on the inside of the elbow, runs down to the paw and back up the outside
    pts = [(160, 418), (176, 440), (206, 466), (232, 486), (228, 514), (198, 522),
           (164, 506), (128, 476), (106, 446), (112, 420), (136, 408)]
    ink_pts = pts[:-2]
    pads = [(218, 500), (206, 512), (190, 514)]
    if side == "r":
        pts, ink_pts = mirror(pts, 260), mirror(ink_pts, 260)
        pads = [(520 - x, y) for x, y in pads]
    out = [shaded(pts, MOSS, W, light=0.1, hi_size=0.4, ink=False),
           outline(ink_pts, W, 0.45, closed=False),
           brush([pads[0], pads[1]], 4, INK_SOFT, (0.3, 0.3)),
           brush([pads[1], pads[2]], 4, INK_SOFT, (0.3, 0.3))]
    if honey:
        hx, hy = (308, 496) if side == "r" else (212, 496)
        smear = [(hx - 18, hy - 8), (hx + 4, hy - 16), (hx + 20, hy - 6), (hx + 12, hy + 10), (hx + 6, hy + 26, "c"),
                 (hx - 2, hy + 12), (hx - 14, hy + 8)]
        out.append(shaded(smear, HONEY, WI * 0.8, light=0.2, hi_size=0.4, rim=False))
    return "\n".join(out)


def shadow():
    return contact_shadow(260, 584, 200, 24, 0.26)


def parts():
    """name -> markup, in draw order (the rig chooses its own order)."""
    return {
        "shadow": shadow(),
        "foot_l": foot("l"), "foot_r": foot("r"),
        "body": body(),
        "head": head(),
        "leaf": leaf(),
        "mouth_smile": mouth("smile"), "mouth_open": mouth("open"),
        "mouth_gulp": mouth("gulp"), "mouth_wince": mouth("wince"),
        "pupils": pupils(), "lid_l": lid("l"), "lid_r": lid("r"),
        "eyes_happy": eyes_happy(), "eyes_wide": eyes_wide(),
        "brows": brows(),
        "arm_l": arm("l"), "fore_l": fore("l"),
        "arm_r": arm("r"), "fore_r": fore("r", honey=True),
    }


MAIN = ["shadow", "body", "foot_l", "foot_r", "head", "leaf", "mouth_smile", "pupils", "lid_l", "lid_r", "brows",
        "arm_l", "fore_l", "arm_r", "fore_r"]
FACE = ["head", "leaf", "pupils", "lid_l", "lid_r", "brows"]
EXPRESSIONS = [
    ("sleepy smile", FACE[:2] + ["mouth_smile", "pupils", "lid_l", "lid_r", "brows"], {}),
    ("open (yawn)", FACE[:2] + ["mouth_open", "pupils", "lid_l", "lid_r", "brows"], {"lid": 1.5}),
    ("gulp", FACE[:2] + ["mouth_gulp", "pupils", "lid_l", "lid_r", "brows"], {"lid": 0.5}),
    ("wince", FACE[:2] + ["mouth_wince", "pupils", "lid_l", "lid_r", "brows"], {"brows": (0, -10)}),
    ("happy", FACE[:2] + ["mouth_open", "eyes_happy", "brows"], {"brows": (0, -8)}),
    ("surprised", FACE[:2] + ["mouth_gulp", "eyes_wide", "brows"], {"brows": (0, -16)}),
]

TITLE = "Moss the bear - v4"
FACE_BOX = (60, 0, 470, 340)
LID_REST = 1.0
