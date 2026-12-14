"""Pip the beaver, v4: wiry, energetic, big buck teeth, scuffed hard hat, chewed stick,
real arms that hold the stick. Drawing frame 520 x 520, feet at (260, 520)."""
import math
from ink import *
from palette import *

SLUG = "pip-beaver"
FRAME = (520, 520)
TITLE = "Pip the beaver - v4"
FACE_BOX = (90, 20, 380, 310)
W = 16.0          # silhouette line (Pip is shown at 0.52)
WI = 7.0
CX = 235          # middle of the face

STICK_PIVOT = (235, 372)
STICK_DIR = (0.9972, -0.0751)          # along the stick, left end to right end
UPPER, FOREARM = 44.0, 44.0            # arm bone lengths
SHOULDER_L, SHOULDER_R = (178, 298), (290, 298)
GRIP_L, GRIP_R = (-70.0, 0.0), (70.0, 0.0)   # where the paws hold the stick (stick space)

PIVOT = {
    "shadow": (270, 505), "tail": (318, 445), "feet": (232, 490), "body": (232, 400),
    "head": (235, 280), "teeth": (235, 238), "mouth": (235, 232), "pupils": (235, 168),
    "lid_l": (195, 131), "lid_r": (275, 131), "brows": (235, 124), "eyes_happy": (235, 166),
    "eyes_wide": (235, 166), "hat": (235, 95), "stick": STICK_PIVOT, "chips": (360, 284),
    "arm_l": SHOULDER_L, "fore_l": (SHOULDER_L[0] + UPPER, SHOULDER_L[1]),
    "arm_r": SHOULDER_R, "fore_r": (SHOULDER_R[0] + UPPER, SHOULDER_R[1]),
}

EYE_L, EYE_R = (195, 166), (275, 166)
EYE_RX, EYE_RY = 29, 33


def sym(right_half, cx=CX):
    return right_half + mirror(right_half[1:-1], cx)


def stick_pt(t, s):
    ux, uy = STICK_DIR
    return (STICK_PIVOT[0] + ux * t - uy * s, STICK_PIVOT[1] + uy * t + ux * s)


# ---------- head ----------

def head():
    out = []
    # scruffy tuft sticking out from under the hat, behind the head
    tuft = [(318, 118), (356, 112, "c"), (344, 128), (372, 134, "c"), (346, 142), (360, 158, "c"), (330, 152)]
    out.append(shaded(tuft, PIP, W * 0.7, light=0, rim=False, shadow=0.05))
    for ex in (140, 330):
        ear = ellipse_pts(ex, 120, 27, 26)
        out.append(shaded(ear, PIP, W * 0.8, inner=fill(ellipse_pts(ex, 124, 14, 13), INNER_EAR)))
    shape = sym([(CX, 74), (284, 78), (326, 104), (348, 146), (352, 186),
                 (378, 200, "c"), (354, 214), (372, 236, "c"), (344, 240), (326, 266), (288, 286), (CX, 294)])
    inner = [blush(160, 228, 30, 18), blush(310, 228, 30, 18),
             brush([(318, 150), (330, 168), (328, 186)], 5, PIP[1], (0.3, 0.5), opacity=0.8),
             brush([(152, 150), (140, 168), (142, 186)], 5, PIP[1], (0.3, 0.5), opacity=0.8)]
    hi = transform(shape, 58, -50, 0.4, 0.3)
    out.append(shaded(shape, PIP, W, inner="\n".join(inner), hi_shape=hi, shadow=0.1))
    muzzle = sym([(CX, 196), (262, 196), (290, 210), (302, 236), (290, 260), (262, 272), (CX, 274)])
    out.append(shaded(muzzle, PIP_CREAM, WI, light=0.12, hi_size=0.5, var=0.6))
    # whiskers
    for dy, ln in ((0, 50), (12, 44)):
        out.append(brush([(196, 238 + dy), (172, 236 + dy * 1.4), (196 - ln, 236 + dy * 2.0)], 3, INK_SOFT, (0.1, 0.6), opacity=0.8))
        out.append(brush([(274, 238 + dy), (298, 236 + dy * 1.4), (274 + ln, 236 + dy * 2.0)], 3, INK_SOFT, (0.1, 0.6), opacity=0.8))
    nose = [(CX, 196), (252, 197), (260, 205), (252, 216), (CX, 221), (218, 216), (210, 205), (218, 197)]
    out.append(shaded(nose, NOSE, WI * 0.8, shadow=0, light=0, rim=False))
    out.append(fill(ellipse_pts(242, 202, 7, 3.5), NOSE[2], 0.9))
    for ex, ey in (EYE_L, EYE_R):
        out.append(shaded(ellipse_pts(ex, ey, EYE_RX, EYE_RY), EYE, WI, shadow=0.1, light=0, rim=False, var=0.7))
    # scruffy tuft poking out under the hat
    return "\n".join(out)


def pupils():
    out = []
    for ex, ey in (EYE_L, EYE_R):
        out.append(fill(ellipse_pts(ex + 2, ey + 4, 16, 18), INK))
        out.append(fill(ellipse_pts(ex + 8, ey - 3, 6, 6), "#ffffff"))
        out.append(fill(ellipse_pts(ex - 3, ey + 11, 3, 3), "#ffffff"))
    return "\n".join(out)


def lid(side):
    ex, ey = EYE_L if side == "l" else EYE_R
    top = []
    for i in range(9):
        a = math.pi + math.pi * i / 8
        top.append((ex + (EYE_RX + 4) * math.cos(a), ey + (EYE_RY + 4) * math.sin(a)))
    shape = top + [(ex + 10, ey + 2), (ex - 10, ey + 2)]
    out = [fill(shape, PIP[0]), fill(transform(shape, 0, 0, 0.9, 0.55, about=(ex, ey - 20)), PIP[2], 0.4),
           brush(top, WI, INK, (0.05, 0.05)),
           brush([(ex - EYE_RX - 6, ey - 4), (ex - 12, ey + 3), (ex + 12, ey + 3), (ex + EYE_RX + 6, ey - 4)],
                 WI * 1.3, INK, (0.25, 0.25))]
    return "\n".join(out)


def brows():
    return "\n".join([
        brush([(170, 128), (194, 118), (218, 124)], 9, INK_SOFT, (0.35, 0.45)),
        brush([(252, 124), (276, 118), (300, 128)], 9, INK_SOFT, (0.45, 0.35)),
    ])


def fur_patch(cx, cy, rx, ry, color):
    gid = uid("g")
    return (f'<radialGradient id="{gid}"><stop offset="0" stop-color="{color}"/><stop offset="0.87" stop-color="{color}"/>'
            f'<stop offset="1" stop-color="{color}" stop-opacity="0"/></radialGradient>'
            f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="url(#{gid})"/>')


def eyes_happy():
    out = []
    for ex, ey in (EYE_L, EYE_R):
        out.append(fur_patch(ex, ey, EYE_RX + 14, EYE_RY + 14, PIP[0]))
        out.append(brush([(ex - 24, ey + 8), (ex, ey - 14), (ex + 24, ey + 8)], 9, INK, (0.25, 0.25)))
    return "\n".join(out)


def eyes_wide():
    out = []
    for ex, ey in (EYE_L, EYE_R):
        out.append(shaded(ellipse_pts(ex, ey - 4, EYE_RX + 6, EYE_RY + 8), EYE, WI, shadow=0.08, light=0, rim=False))
        out.append(fill(ellipse_pts(ex, ey, 8, 9), INK))
        out.append(fill(ellipse_pts(ex + 3, ey - 3, 3, 3), "#ffffff"))
    return "\n".join(out)


def teeth():
    out = []
    for x0 in (218, 236):
        t = [(x0, 232, "c"), (x0 + 17, 232, "c"), (x0 + 17, 258), (x0 + 14, 265), (x0 + 3, 265), (x0, 258)]
        out.append(shaded(t, TEETH, WI * 0.8, shadow=0.15, light=0, rim=False, var=0.3))
    out.append(fill([(221, 238), (224, 236), (225, 254), (222, 256)], "#ffffff", 0.9))
    return "\n".join(out)


def mouth(kind):
    if kind == "smile":
        return brush([(204, 224), (220, 236), (CX, 232), (250, 236), (266, 224)], 6, INK, (0.25, 0.25))
    if kind == "open":
        shape = [(208, 230), (CX, 234), (262, 230), (268, 254), (252, 282), (CX, 288), (218, 282), (202, 254)]
        return shaded(shape, (MOUTH, MOUTH, MOUTH), WI, shadow=0, light=0, rim=False,
                      inner=fill([(216, 280), (CX, 266), (254, 280), (CX, 292)], TONGUE))
    if kind == "gulp":
        return (brush([(212, 230), (CX, 234), (258, 230)], 5, INK, (0.3, 0.3)) +
                shaded(ellipse_pts(CX, 284, 12, 13), (MOUTH, MOUTH, MOUTH), WI * 0.8, shadow=0, light=0, rim=False))
    if kind == "wince":
        return brush([(200, 240), (212, 230), (224, 240), (236, 230), (248, 240), (260, 230), (272, 240)], 6, INK,
                     (0.15, 0.15), tension=0.5)
    raise ValueError(kind)


# ---------- hat ----------

def hat():
    dome = sym([(CX, 30), (276, 34), (310, 54), (326, 84), (330, 108)], CX)
    dome = [p for p in dome if p[1] < 109] + [(CX, 108)]
    dome = [(CX, 30), (276, 34), (310, 54), (326, 84), (332, 108), (CX, 112), (138, 108), (144, 84), (160, 54), (194, 34)]
    ridge = [(224, 32), (246, 32), (252, 104), (218, 104)]
    star = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        r = 15 if i % 2 == 0 else 7
        star.append((186 + r * math.cos(a), 74 + r * math.sin(a), "c"))
    inner = [fill(ridge, HAT[2], 0.6), brush([(218, 104), (224, 32)], 4, HAT[1], (0.1, 0.1)),
             brush([(252, 104), (246, 32)], 4, HAT[1], (0.1, 0.1)),
             shaded(star, (STICKER, "#d65a4a", "#ffb0a6"), 4, shadow=0.1, light=0, rim=False, var=0.2),
             brush([(282, 58), (296, 66)], 3.5, HAT[1], (0.3, 0.3)), brush([(300, 88), (314, 84)], 3.5, HAT[1], (0.3, 0.3)),
             brush([(166, 92), (178, 86)], 3, HAT[1], (0.3, 0.3)), brush([(270, 92), (276, 98), (284, 96)], 3, HAT[1], (0.3, 0.3))]
    brim = [(112, 112), (140, 100), (CX, 98), (330, 100), (358, 112), (340, 124), (CX, 128), (130, 124)]
    return shaded(dome, HAT, W * 0.9, inner="\n".join(inner), light=0.14, hi_size=0.45) + "\n" + \
        shaded(brim, HAT, W * 0.8, shadow=0.25, light=0.1, hi_size=0.6)


# ---------- body ----------

def body():
    shape = sym([(232, 270), (270, 276), (302, 302), (322, 352), (330, 412), (322, 464), (298, 498), (232, 510)], 232)
    belly = sym([(232, 352), (246, 346, "c"), (252, 358), (266, 352, "c"), (272, 366), (290, 392), (294, 436),
                 (280, 478), (258, 498), (232, 502)], 232)
    inner = [shaded(belly, PIP_CREAM, WI, light=0.15, hi_size=0.55, var=0.6, rim=False)]
    return shaded(shape, PIP, W, inner="\n".join(inner), shadow=0.12, light=0.12, hi_size=0.5)


def feet():
    out = []
    for cx in (176, 290):
        f_ = [(cx - 50, 504), (cx - 38, 486), (cx, 480), (cx + 40, 486), (cx + 52, 504), (cx + 30, 516), (cx - 30, 516)]
        out.append(shaded(f_, PIP_TAIL, W * 0.8, light=0.1))
        for dx in (-18, 0, 18):
            out.append(brush([(cx + dx, 500), (cx + dx * 1.2, 514)], 3.5, INK_SOFT, (0.1, 0.5)))
    return "\n".join(out)


def tail():
    shape = [(306, 440), (344, 424), (404, 414), (454, 420), (486, 446), (478, 480), (436, 496), (372, 490), (330, 470), (308, 458)]
    inner = []
    for i in range(-6, 12):
        x = 300 + i * 22
        inner.append(brush([(x, 400), (x + 70, 510)], 3.2, PIP_TAIL[1], (0.1, 0.1), opacity=0.8))
        inner.append(brush([(x + 70, 400), (x, 510)], 3.2, PIP_TAIL[1], (0.1, 0.1), opacity=0.8))
    return shaded(shape, PIP_TAIL, W * 0.9, inner="\n".join(inner), light=0.12, hi_size=0.5)


def shadow():
    return contact_shadow(270, 508, 180, 20, 0.26)


# ---------- stick and arms ----------

def stick():
    top, bot = [], []
    for t in range(-150, 151, 30):
        bump = 1.5 * math.sin(t * 0.07)
        top.append(stick_pt(t, -10.5 + bump))
        bot.insert(0, stick_pt(t, 10.5 + bump * 0.5))
    # chewed ends: little bite notches
    right = [stick_pt(160, -9), stick_pt(169, -4, ), stick_pt(162, 0) + ("c",), stick_pt(170, 5), stick_pt(160, 10)]
    left = [stick_pt(-158, 10), stick_pt(-167, 6), stick_pt(-160, 1) + ("c",), stick_pt(-168, -4), stick_pt(-158, -10)]
    shape = top + right + bot + left
    inner = [brush([stick_pt(-120, -3), stick_pt(-60, -4), stick_pt(-20, -2)], 3, BARK[1], (0.2, 0.2)),
             brush([stick_pt(20, 4), stick_pt(90, 3), stick_pt(130, 4)], 3, BARK[1], (0.2, 0.2)),
             outline(ellipse_pts(*stick_pt(40, -2), 7, 4.5), 3.5, 0.2, BARK[1]),
             fill(ellipse_pts(*stick_pt(160, 0), 6, 9), "#e9c48f"), fill(ellipse_pts(*stick_pt(-158, 0), 6, 9), "#e9c48f")]
    return shaded(shape, BARK, WI * 1.3, inner="\n".join(inner), shadow=0.25, light=0.2, hi_size=0.6, var=0.3)


def _limb(x0, y, length, r0, r1):
    """A furry limb lying along +x from (x0, y): r0 thick at the root, r1 at the end."""
    return [(x0 - r0 * 0.6, y - r0 * 0.7), (x0 + length * 0.5, y - (r0 + r1) / 2), (x0 + length, y - r1),
            (x0 + length + r1 * 0.8, y), (x0 + length, y + r1), (x0 + length * 0.5, y + (r0 + r1) / 2),
            (x0 - r0 * 0.6, y + r0 * 0.7), (x0 - r0, y)]


def arm(side):
    sx, sy = SHOULDER_L if side == "l" else SHOULDER_R
    return shaded(_limb(sx, sy, UPPER, 22, 18), PIP, W * 0.8, shadow=0.1, light=0.1, hi_size=0.5)


def fore(side):
    sx, sy = SHOULDER_L if side == "l" else SHOULDER_R
    ex = sx + UPPER
    limb = _limb(ex, sy, FOREARM - 8, 18, 15)
    px = ex + FOREARM
    paw = ellipse_pts(px, sy, 21, 19)
    out = [shaded(limb, PIP, W * 0.8, shadow=0.1, light=0.1, hi_size=0.5, ink=False),
           outline(limb[:7], W * 0.8, 0.45, closed=False),
           shaded(paw, PIP, W * 0.75, shadow=0.15, light=0.1, hi_size=0.5)]
    for dy in (-8, 0, 8):
        out.append(brush([(px + 4, sy + dy), (px + 15, sy + dy * 1.15)], 3.5, INK_SOFT, (0.1, 0.4)))
    return "\n".join(out)


def chips():
    out = []
    for (x, y, r) in ((352, 280, 0.3), (372, 268, -0.5), (366, 296, 0.9)):
        c = transform([(x - 9, y - 4), (x + 8, y - 6), (x + 10, y + 3), (x - 7, y + 5)], rot=r)
        out.append(shaded(c, WOOD, 4, shadow=0.1, light=0, rim=False))
    return "\n".join(out)


def parts():
    return {
        "shadow": shadow(), "tail": tail(), "feet": feet(), "body": body(), "head": head(),
        "mouth_smile": mouth("smile"), "mouth_open": mouth("open"), "mouth_gulp": mouth("gulp"),
        "mouth_wince": mouth("wince"), "teeth": teeth(),
        "pupils": pupils(), "lid_l": lid("l"), "lid_r": lid("r"), "eyes_happy": eyes_happy(), "eyes_wide": eyes_wide(),
        "brows": brows(), "hat": hat(), "stick": stick(), "chips": chips(),
        "arm_l": arm("l"), "fore_l": fore("l"), "arm_r": arm("r"), "fore_r": fore("r"),
    }


def arm_pose():
    """IK for the sheet: rotations of upper and fore arm so the paws hold the stick."""
    poses = {}
    for side, sh, grip, bend in (("l", SHOULDER_L, GRIP_L, 1), ("r", SHOULDER_R, GRIP_R, -1)):
        tx, ty = stick_pt(*grip)
        dx, dy = tx - sh[0], ty - sh[1]
        d = min(math.hypot(dx, dy), UPPER + FOREARM - 0.01)
        base = math.atan2(dy, dx)
        a = math.acos(max(-1, min(1, (UPPER ** 2 + d ** 2 - FOREARM ** 2) / (2 * UPPER * d))))
        up = base + bend * a
        ex, ey = sh[0] + UPPER * math.cos(up), sh[1] + UPPER * math.sin(up)
        fo = math.atan2(ty - ey, tx - ex)
        poses[side] = (up, fo, (ex, ey))
    return poses


def posed_arms():
    """The arms placed by arm_pose(), as markup (used by the sheet)."""
    made = parts()
    out = []
    for side, sh in (("l", SHOULDER_L), ("r", SHOULDER_R)):
        up, fo, (ex, ey) = arm_pose()[side]
        out.append(f'<g transform="rotate({math.degrees(up):.2f} {sh[0]} {sh[1]})">{made["arm_" + side]}</g>')
        el = (sh[0] + UPPER, sh[1])
        out.append(f'<g transform="translate({ex - el[0]:.2f} {ey - el[1]:.2f}) rotate({math.degrees(fo):.2f} {el[0]} {el[1]})">'
                   f'{made["fore_" + side]}</g>')
    return "\n".join(out)


MAIN = ["shadow", "tail", "feet", "body", "head", "mouth_smile", "teeth", "pupils", "lid_l", "lid_r", "brows", "hat", "stick", "@arms"]
_F = ["head"]
_E = ["pupils", "lid_l", "lid_r", "brows", "hat"]
EXPRESSIONS = [
    ("smile", _F + ["mouth_smile", "teeth"] + _E, {"lid": 0.25}),
    ("open (cheer)", _F + ["mouth_open", "teeth"] + _E, {"lid": 0.25, "brows": (0, -6)}),
    ("gulp / O", _F + ["mouth_gulp", "teeth"] + _E, {"lid": 0.25}),
    ("wince (effort)", _F + ["mouth_wince", "teeth"] + _E, {"lid": 1.0, "brows": (0, 6)}),
    ("happy", _F + ["mouth_open", "teeth", "eyes_happy", "brows", "hat"], {"brows": (0, -6)}),
    ("surprised", _F + ["mouth_gulp", "teeth", "eyes_wide", "brows", "hat"], {"brows": (0, -14)}),
]
LID_REST = 0.25


def GD_CONSTANTS():
    gl = (stick_pt(*GRIP_L)[0] - STICK_PIVOT[0], stick_pt(*GRIP_L)[1] - STICK_PIVOT[1])
    gr = (stick_pt(*GRIP_R)[0] - STICK_PIVOT[0], stick_pt(*GRIP_R)[1] - STICK_PIVOT[1])
    return [f"const UPPER := {UPPER}", f"const FOREARM := {FOREARM}",
            f"const GRIP_L := Vector2({gl[0]:.2f}, {gl[1]:.2f})", f"const GRIP_R := Vector2({gr[0]:.2f}, {gr[1]:.2f})"]
