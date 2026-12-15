"""Props: ball, honey pot, plank, Pip's tail springboard, the spring box, sparkles, hint glove.
Each keeps the size and footprint of the v3 file it replaces, so collisions still match."""
import math
from ink import *
from palette import *


def ball():
    """The pattern that rolls (stripes on red); ball_shine() sits on top and stays upright."""
    c = (50, 50)
    disc = ellipse_pts(50, 50, 44, 44, 16)
    cid = uid("c")
    stripes = [
        f'<clipPath id="{cid}"><path d="{path_d(disc)}"/></clipPath>',
        fill(disc, BALL[0]),
        f'<g clip-path="url(#{cid})">',
        brush([(4, 58), (30, 46), (50, 44), (70, 46), (96, 58)], 16, BALL_STRIPE, (0, 0), tension=1),
        brush([(4, 74), (30, 64), (50, 62), (70, 64), (96, 74)], 7, BALL_TEAL, (0, 0)),
        brush([(4, 34), (30, 26), (50, 25), (70, 26), (96, 34)], 7, BALL_TEAL, (0, 0)),
        "</g>",
    ]
    return svg("\n".join(stripes), (0, 0, 100, 100))


def ball_shine():
    disc = ellipse_pts(50, 50, 44, 44, 16)
    cid = uid("c")
    lit = transform(disc, 10, -10, 1.0, 1.0)
    out = [f'<clipPath id="{cid}"><path d="{path_d(disc)}"/></clipPath>', f'<g clip-path="url(#{cid})">']
    # shadow: everything outside the lit circle, half transparent so the stripes show
    out.append(f'<path d="{path_d(disc)} {path_d(list(reversed(lit)))}" fill="{BALL[1]}" opacity="0.55" fill-rule="evenodd"/>')
    out.append("</g>")
    out.append(fill(ellipse_pts(64, 30, 13, 8, rot=-0.6), "#ffffff", 0.85))
    out.append(fill(ellipse_pts(77, 44, 3.5, 3.5), "#ffffff", 0.8))
    out.append(rim_light(disc, "#ffffff", 3.5, reach=0.6))
    out.append(outline(disc, 8, 0.5))
    return svg("\n".join(out), (0, 0, 100, 100))


def honey_pot():
    body = [(30, 52), (18, 86), (16, 118), (30, 144), (56, 154), (104, 154), (130, 144), (144, 118), (142, 86), (130, 52)]
    inner = [
        # honey drips from under the lid
        shaded([(36, 52), (40, 72), (46, 80, "c"), (50, 66), (58, 60), (64, 84), (70, 94, "c"), (76, 80), (82, 62), (94, 70),
                (100, 86, "c"), (106, 70), (116, 58), (124, 66), (128, 52)], HONEY, 4, shadow=0.15, light=0.2, rim=False, var=0.2),
        # bee emblem: round body, stripes, two wings
        shaded(ellipse_pts(80, 116, 19, 14), HONEY, 4.5, shadow=0.15, light=0, rim=False, var=0.2,
               inner=brush([(74, 102), (74, 130)], 5, INK, (0, 0)) + brush([(86, 102), (86, 130)], 5, INK, (0, 0))),
        shaded(ellipse_pts(71, 98, 9, 6.5, rot=-0.4), (EYE[0], EYE[1], EYE[2]), 3.5, shadow=0, light=0, rim=False),
        shaded(ellipse_pts(89, 98, 9, 6.5, rot=0.4), (EYE[0], EYE[1], EYE[2]), 3.5, shadow=0, light=0, rim=False),
        brush([(30, 132), (56, 142), (90, 144)], 3, CLAY[1], (0.3, 0.3), opacity=0.8),
    ]
    out = [shaded(body, CLAY, 8, inner="\n".join(inner), shadow=0.14, light=0.12, hi_size=0.45)]
    # cloth lid, tied with string
    cloth = [(20, 50), (26, 30), (52, 20), (80, 18), (108, 20), (134, 30), (140, 50), (128, 58, "c"), (118, 52), (106, 60, "c"),
             (94, 52), (80, 60, "c"), (66, 52), (54, 60, "c"), (42, 52), (32, 58, "c")]
    out.append(shaded(cloth, CLOTH, 7, shadow=0.15, light=0.15, hi_size=0.5,
                      inner=brush([(46, 26), (52, 46)], 3, CLOTH[1], (0.3, 0.3)) + brush([(108, 26), (104, 46)], 3, CLOTH[1], (0.3, 0.3))))
    out.append(brush([(22, 44), (50, 49), (80, 50), (110, 49), (138, 44)], 7, STRING, (0.05, 0.05)))
    out.append(shaded([(76, 44), (62, 36), (60, 50), (76, 48), (84, 48), (100, 50), (98, 36), (84, 44)], (STRING, "#952f24", "#e2766a"), 3.5,
                      shadow=0.1, light=0, rim=False))
    out.append(brush([(78, 50), (70, 64), (66, 70)], 4, STRING, (0, 0.4)))
    out.append(brush([(82, 50), (90, 64), (96, 68)], 4, STRING, (0, 0.4)))
    return svg("\n".join(out), (0, 0, 160, 160))


def plank():
    board = [(6, 8, "c"), (394, 6, "c"), (396, 44, "c"), (4, 46, "c")]
    inner = [fill([(6, 8), (394, 6), (394, 16), (6, 18)], WOOD[2], 0.7),
             brush([(40, 24), (90, 22), (150, 25)], 3.5, GRAIN, (0.2, 0.2)),
             brush([(200, 34), (260, 32), (330, 35)], 3.5, GRAIN, (0.2, 0.2)),
             brush([(110, 36), (150, 35)], 3, GRAIN, (0.2, 0.2), opacity=0.7),
             outline(ellipse_pts(252, 22, 9, 5), 3, 0.2, GRAIN)]
    out = [shaded(board, WOOD, 7, inner="\n".join(inner), shadow=0.08, light=0.0, var=0.5)]
    for x in (22, 378):
        out.append(nail(x, 27))
    return svg("\n".join(out), (0, 0, 400, 50))


def nail(x, y, r=5.0):
    return (fill(ellipse_pts(x, y, r + 1.5, r + 1.5), INK) + fill(ellipse_pts(x, y, r, r), METAL[0]) +
            fill(ellipse_pts(x + r * 0.3, y - r * 0.3, r * 0.45, r * 0.45), METAL[2]))


def spring_base():
    board = [(6, 8, "c"), (214, 8, "c"), (214, 44, "c"), (6, 44, "c")]
    inner = [fill([(6, 8), (214, 8), (214, 17), (6, 17)], WOOD[2], 0.7),
             brush([(30, 26), (90, 25)], 3.5, GRAIN, (0.2, 0.2)), brush([(130, 34), (190, 33)], 3.5, GRAIN, (0.2, 0.2))]
    return svg(shaded(board, WOOD, 7, inner="\n".join(inner), shadow=0.1, light=0) + nail(22, 27) + nail(198, 27), (0, 0, 220, 48))


def spring_coil():
    zig = [(60, 6), (100, 18), (20, 34), (100, 50), (20, 66), (100, 82), (60, 94)]
    d = "M" + " L".join(f"{x} {y}" for x, y in zig)
    return svg(f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="20" stroke-linejoin="round" stroke-linecap="round"/>'
               f'<path d="{d}" fill="none" stroke="{METAL[1]}" stroke-width="11" stroke-linejoin="round" stroke-linecap="round"/>'
               f'<path d="{d}" fill="none" stroke="{METAL[0]}" stroke-width="7" stroke-linejoin="round" stroke-linecap="round"/>'
               + "".join(brush([(a[0] + (b[0] - a[0]) * 0.25, a[1] + (b[1] - a[1]) * 0.25 - 2),
                                (a[0] + (b[0] - a[0]) * 0.7, a[1] + (b[1] - a[1]) * 0.7 - 2)], 3, METAL[2], (0.3, 0.3))
                         for a, b in zip(zig, zig[1:])),
               (0, 0, 120, 100))


def spring_tail():
    shape = [(14, 44), (24, 22), (70, 13), (125, 12), (180, 13), (226, 22), (236, 44), (226, 66), (180, 75), (125, 76), (70, 75), (24, 66)]
    inner = []
    for i in range(-4, 14):
        x = i * 20
        inner.append(brush([(x, 0), (x + 60, 90)], 3, PIP_TAIL[1], (0.1, 0.1), opacity=0.8))
        inner.append(brush([(x + 60, 0), (x, 90)], 3, PIP_TAIL[1], (0.1, 0.1), opacity=0.8))
    return svg(shaded(shape, PIP_TAIL, 8, inner="\n".join(inner), shadow=0.14, light=0.14, hi_size=0.5), (0, 0, 250, 100))


def sparkle():
    s = [(32, 3, "c"), (37, 25), (61, 32, "c"), (37, 39), (32, 61, "c"), (27, 39), (3, 32, "c"), (27, 25)]
    return svg(shaded(s, STAR, 3.5, shadow=0.15, light=0.15, hi_size=0.4, rim=False, var=0.3), (0, 0, 64, 64))


def hint_glove():
    """White cartoon glove, finger pointing up; the fingertip at (71, 6) is its origin."""
    finger = [(58, 96), (58, 20), (64, 6), (71, 3), (78, 6), (84, 20), (84, 96)]
    hand = [(40, 100), (46, 88), (58, 86), (84, 84), (88, 92), (94, 82), (108, 84), (110, 94), (116, 86), (128, 94),
            (128, 140), (120, 166), (96, 176), (66, 176), (44, 164), (36, 140)]
    thumb = [(44, 122), (26, 112), (10, 122), (14, 140), (32, 152), (48, 154)]
    cuff = [(46, 168, "c"), (130, 168, "c"), (128, 194, "c"), (48, 194, "c")]
    white = ("#ffffff", "#dfe6ee", "#ffffff")
    out = [shaded(finger, white, 7, shadow=0.12, light=0, rim=False),
           shaded(hand, white, 7, shadow=0.12, light=0, rim=False,
                  inner=brush([(86, 100), (86, 118)], 4, "#c9d3de", (0.3, 0.3)) + brush([(108, 102), (108, 120)], 4, "#c9d3de", (0.3, 0.3))
                  + "".join(brush([(x, 136), (x, 154)], 4, "#c9d3de", (0.3, 0.3)) for x in (74, 92, 110))),
           shaded(thumb, white, 7, shadow=0.12, light=0, rim=False),
           shaded(cuff, ("#eef3f8", "#c9d3de", "#ffffff"), 7, shadow=0.15, light=0, rim=False)]
    return svg("\n".join(out), (0, 0, 160, 200))


def crate():
    """Level 02's spring box, a wooden crate. Drawn in pusher.gd local units: block
    (-50, -70) to (-4, 0), at 4x so it stays crisp."""
    box = [(4, 4, "c"), (180, 4, "c"), (180, 276, "c"), (4, 276, "c")]
    inner = [fill([(4, 4), (180, 4), (180, 30), (4, 30)], WOOD[2], 0.6),
             brush([(24, 90), (90, 86), (160, 92)], 8, GRAIN, (0.2, 0.2)),
             brush([(20, 200), (100, 196), (150, 202)], 8, GRAIN, (0.2, 0.2)),
             brush([(4, 140), (180, 140)], 10, WOOD[1], (0, 0)),
             fill([(4, 132), (180, 132), (180, 140), (4, 140)], WOOD[2], 0.5)]
    out = [shaded(box, WOOD, 22, inner="\n".join(inner), shadow=0.08, light=0, var=0.4)]
    for x, y in ((28, 28), (156, 28), (28, 252), (156, 252)):
        out.append(nail(x, y, 12))
    return svg("\n".join(out), (0, 0, 184, 280))


def glove_pad():
    """The red boxing-glove pad on the end of the spring (centre at its middle), at 4x."""
    glove = [(20, 100), (14, 60), (34, 24), (80, 10), (130, 20), (166, 56), (172, 104), (150, 150), (100, 172), (50, 164)]
    thumb = [(40, 120), (56, 96), (86, 104), (90, 132), (66, 148)]
    out = [shaded(glove, ("#e63946", "#b8232f", "#ff8a93"), 16, shadow=0.14, light=0.14, hi_size=0.45),
           shaded(thumb, ("#e63946", "#b8232f", "#ff8a93"), 10, shadow=0.1, light=0.1, rim=False),
           brush([(110, 40), (140, 70)], 10, "#ffffff", (0.3, 0.3), opacity=0.6)]
    return svg("\n".join(out), (0, 0, 186, 186))


def bumper():
    """Level 04's honey bumper (parts/honey-bumper.md), drawn to look solid: a fat red rubber
    ring shaded like a doughnut (dark rim, light band toward the sun, a glossy streak), a
    recessed honey dome in its middle with a cast shadow from the ring's lip, a honeycomb
    on the dome, a little brass cap, and a soft drop shadow to the lower left (the sun is
    upper right). 160 x 160, centre (80, 80); about 140 px across in the game."""
    c = 80
    g_ring, g_dome, g_cap, g_shadow, g_lip, clip = uid("g"), uid("g"), uid("g"), uid("g"), uid("g"), uid("c")
    ring = ellipse_pts(c, c, 70, 70, 20)
    hole = ellipse_pts(c, c, 46, 46, 18)
    # honeycomb on the dome: flat-top hexagon cells, a little smaller toward the edge
    hexes = []
    r = 8.5
    for col in range(-4, 5):
        for row in range(-4, 5):
            hx = c + col * 1.5 * r
            hy = c + row * math.sqrt(3) * r + (math.sqrt(3) * r / 2 if col % 2 else 0)
            d = math.hypot(hx - c, hy - c)
            if d > 50:
                continue
            k = 1.0 - 0.25 * (d / 50) ** 2
            pts = [(c + (hx - c) * 0.97 + r * k * math.cos(math.pi / 3 * i), c + (hy - c) * 0.97 + r * k * math.sin(math.pi / 3 * i))
                   for i in range(6)]
            hexes.append(outline(pts, 1.8, 0.15, HONEY[1]))
    out = [
        # gradients: the torus (dark inner edge, base, light band, dark outer edge), lit from upper right
        f'<radialGradient id="{g_ring}" cx="0.5" cy="0.5" r="0.5" fx="0.62" fy="0.38">'
        f'<stop offset="0.62" stop-color="{BALL[1]}"/><stop offset="0.72" stop-color="{BALL[0]}"/>'
        f'<stop offset="0.82" stop-color="{BALL[2]}"/><stop offset="0.9" stop-color="{BALL[0]}"/>'
        f'<stop offset="1" stop-color="#8f1a24"/></radialGradient>',
        # the dome: bright toward the sun, deep honey on the far side
        f'<radialGradient id="{g_dome}" cx="0.5" cy="0.5" r="0.55" fx="0.66" fy="0.32">'
        f'<stop offset="0" stop-color="#fff1b0"/><stop offset="0.35" stop-color="{HONEY[2]}"/>'
        f'<stop offset="0.7" stop-color="{HONEY[0]}"/><stop offset="1" stop-color="{HONEY[1]}"/></radialGradient>',
        f'<radialGradient id="{g_cap}" cx="0.5" cy="0.5" r="0.5" fx="0.65" fy="0.35">'
        f'<stop offset="0" stop-color="#fffbe0"/><stop offset="0.45" stop-color="{STAR[0]}"/>'
        f'<stop offset="1" stop-color="{STAR[1]}"/></radialGradient>',
        f'<radialGradient id="{g_shadow}"><stop offset="0" stop-color="{INK}" stop-opacity="0.32"/>'
        f'<stop offset="0.7" stop-color="{INK}" stop-opacity="0.12"/><stop offset="1" stop-color="{INK}" stop-opacity="0"/></radialGradient>',
        # the ring's lip shades the dome on the sun's side (it sits lower than the ring)
        f'<radialGradient id="{g_lip}" cx="0.5" cy="0.5" r="0.5" fx="0.5" fy="0.5">'
        f'<stop offset="0.72" stop-color="{INK}" stop-opacity="0"/><stop offset="1" stop-color="{INK}" stop-opacity="0.45"/></radialGradient>',
        f'<clipPath id="{clip}"><path d="{path_d(hole)}"/></clipPath>',
        # drop shadow, down and to the left, away from the sun
        f'<ellipse cx="{c - 12}" cy="{c + 14}" rx="76" ry="74" fill="url(#{g_shadow})"/>',
        # the rubber ring
        f'<path d="{path_d(ring)}" fill="url(#{g_ring})"/>',
        # the recessed honey dome
        f'<g clip-path="url(#{clip})">',
        f'<rect x="0" y="0" width="160" height="160" fill="url(#{g_dome})"/>',
        "".join(hexes),
        # lip shadow: a crescent on the upper right, inside the hole
        f'<ellipse cx="{c - 7}" cy="{c + 7}" rx="52" ry="52" fill="none" stroke="{INK}" stroke-opacity="0.28" stroke-width="16"/>',
        f'<circle cx="{c}" cy="{c}" r="46" fill="url(#{g_lip})"/>',
        "</g>",
        # the dark inner edge where the dome meets the ring
        outline(hole, 4.5, 0.3, INK_SOFT),
        # brass cap in the middle, with its own little shadow
        f'<ellipse cx="{c - 3}" cy="{c + 4}" rx="13" ry="12" fill="{INK}" opacity="0.25"/>',
        f'<circle cx="{c}" cy="{c}" r="12" fill="url(#{g_cap})"/>',
        outline(ellipse_pts(c, c, 12, 12, 12), 3.2, 0.25, INK),
        f'<ellipse cx="{c + 4}" cy="{c - 4}" rx="4" ry="3" fill="#ffffff" opacity="0.85"/>',
        # glossy streak on the rubber, upper right, and a softer one on the dome
        brush([(104, 22), (124, 34), (136, 52)], 8, "#ffffff", (0.35, 0.35), opacity=0.7),
        brush([(112, 28), (122, 35)], 3.5, "#ffffff", (0.2, 0.2), opacity=0.95),
        brush([(88, 48), (102, 54), (110, 66)], 6, "#ffffff", (0.4, 0.4), opacity=0.45),
        # a darker rim on the lower left of the rubber (the side away from the sun)
        brush([(24, 104), (40, 128), (66, 144)], 7, "#7a1520", (0.3, 0.3), opacity=0.35),
        # ink outline on top
        outline(ring, 8.5, 0.45, INK),
    ]
    return svg("\n".join(out), (0, 0, 160, 160))


def bumper_flash():
    """The ring lighting up on a hit: a bright soft ring laid over the bumper."""
    return svg(f'<circle cx="80" cy="80" r="66" fill="none" stroke="{STAR[2]}" stroke-width="16" opacity="0.95"/>'
               f'<circle cx="80" cy="80" r="66" fill="none" stroke="#ffffff" stroke-width="6" opacity="0.9"/>',
               (0, 0, 160, 160))


def bumper_bee():
    """The little bee light on top of the bumper (blinks on a hit). 48 x 40, centre (24, 22)."""
    body = ellipse_pts(24, 24, 15, 12, 14)
    wing_l = ellipse_pts(16, 10, 7, 9, 10, rot=-0.5)
    wing_r = ellipse_pts(31, 10, 7, 9, 10, rot=0.5)
    stripes = brush([(20, 13), (19, 35)], 4.5, INK, (0, 0)) + brush([(29, 13), (30, 35)], 4.5, INK, (0, 0))
    out = [contact_shadow(20, 37, 14, 3.5, 0.3),
           shaded(wing_l, ("#ffffff", "#d9e9ef", "#ffffff"), 3, shadow=0.1, light=0, rim=False),
           shaded(wing_r, ("#ffffff", "#d9e9ef", "#ffffff"), 3, shadow=0.1, light=0, rim=False),
           shaded(body, STAR, 4, shadow=0.15, light=0.18, inner=stripes, hi_size=0.45),
           fill(ellipse_pts(35, 21, 2.2, 2.6), INK)]
    return svg("\n".join(out), (0, 0, 48, 40))


def slingshot():
    """Level 06's slingshot (parts/slingshot.md): a chunky Y-shaped branch with a leaf on
    one prong and a red grip wrap. The band and pouch are separate (they stretch).
    200 x 260, centre (100, 130); the band ties on at (47, 42) and (153, 42)."""
    branch = [(84, 256, "c"), (86, 178), (62, 124), (32, 58, "c"), (34, 36, "c"), (58, 36, "c"), (66, 58), (88, 112),
              (100, 128), (112, 112), (134, 58), (142, 36, "c"), (166, 36, "c"), (168, 58, "c"), (138, 124), (114, 178),
              (116, 256, "c")]
    inner = [brush([(96, 240), (94, 200)], 3, BARK[1], (0.2, 0.2), opacity=0.8),
             brush([(52, 70), (68, 104)], 3, BARK[1], (0.2, 0.2), opacity=0.8),
             brush([(150, 64), (140, 92)], 3, BARK[1], (0.2, 0.2), opacity=0.7),
             outline(ellipse_pts(104, 224, 5, 3.5), 2.5, 0.2, BARK[1])]
    # grip wrap
    for y in (188, 198, 208):
        inner.append(brush([(87, y), (100, y + 3), (114, y)], 6, STRING, (0.05, 0.05)))
    out = [contact_shadow(96, 256, 40, 6, 0.3),
           shaded(branch, BARK, 7, inner="\n".join(inner), shadow=0.18, light=0.14, var=0.4),
           # band ties at the prong tips
           shaded(ellipse_pts(47, 42, 9, 7), BALL, 3.5, shadow=0.15, light=0, rim=False),
           shaded(ellipse_pts(153, 42, 9, 7), BALL, 3.5, shadow=0.15, light=0, rim=False),
           # a leaf sprouting from the right prong
           brush([(164, 66), (176, 62)], 3, BARK[1], (0, 0.3)),
           shaded(ellipse_pts(188, 58, 14, 7, rot=-0.4), LEAF, 3.5, shadow=0.15, light=0.15, rim=False,
                  inner=brush([(176, 62), (198, 53)], 2, LEAF[1], (0.1, 0.3)))]
    return svg("\n".join(out), (0, 0, 210, 262))


def sling_pouch():
    """The slingshot's leather pouch: holds the ball while the band stretches. 80 x 44, centre (40, 22)."""
    pouch = [(4, 14, "c"), (40, 6), (76, 14, "c"), (70, 34, "c"), (40, 40), (10, 34, "c")]
    stitches = "".join(brush([(x, 12 + abs(x - 40) * 0.1), (x + 5, 12 + abs(x - 40) * 0.1)], 2, CLOTH[0], (0, 0)) for x in range(14, 66, 10))
    return svg(shaded(pouch, ("#8a5a34", "#68401f", "#b27b4a"), 5, inner=stitches, shadow=0.2, light=0.15, rim=False), (0, 0, 80, 44))


def fan_stand():
    """Paddle fan (parts/paddle-fan.md): the wooden stand with the belt between the two
    axles. 200 x 280; the wheel's axle at (100, 200), the fan's at (100, 62)."""
    legs = [(52, 276, "c"), (88, 196), (112, 196), (148, 276, "c"), (130, 276, "c"), (100, 222), (70, 276, "c")]
    post = [(92, 60), (108, 60), (110, 206), (90, 206)]
    out = [contact_shadow(100, 276, 64, 7, 0.3),
           shaded(post, WOOD, 6, shadow=0.15, light=0.1, inner=brush([(100, 90), (100, 180)], 2.5, GRAIN, (0.2, 0.2))),
           shaded(legs, WOOD, 6, shadow=0.15, light=0.1),
           # the belt: two straps from the fan's pulley down to the wheel's
           brush([(92, 62), (84, 200)], 5, INK, (0, 0)), brush([(108, 62), (116, 200)], 5, INK, (0, 0)),
           brush([(92, 62), (84, 200)], 2.5, STRING, (0, 0)), brush([(108, 62), (116, 200)], 2.5, STRING, (0, 0))]
    return svg("\n".join(out), (0, 0, 200, 280))


def fan_wheel():
    """The paddle wheel: six wooden paddles round a hub. 160 x 160, centre (80, 80)."""
    out = [fill(ellipse_pts(80, 80, 56, 56, 24), INK, 0.25)]
    for i in range(6):
        a = math.pi / 3 * i
        ca, sa = math.cos(a), math.sin(a)
        def P(r, t):   # r along the spoke, t across it
            return (80 + ca * r - sa * t, 80 + sa * r + ca * t)
        paddle = [P(14, -6), P(66, -6), P(74, -14, ), P(76, 14), P(66, 8), P(14, 6)]
        paddle = [P(16, -7), P(58, -7), P(58, -16), P(76, -16, ), P(76, 16), P(58, 16), P(58, 7), P(16, 7)]
        out.append(shaded(paddle, WOOD, 4.5, shadow=0.12, light=0.1, rim=False, var=0.3))
    out.append(shaded(ellipse_pts(80, 80, 18, 18, 16), METAL, 4, shadow=0.15, light=0.2, rim=False))
    out.append(nail(80, 80, 5))
    return svg("\n".join(out), (0, 0, 160, 160))


def fan_blades():
    """The fan on top: three round petal blades, seen face on. 140 x 140, centre (70, 70)."""
    out = []
    for i in range(3):
        a = 2 * math.pi / 3 * i - math.pi / 2
        out.append(shaded(ellipse_pts(70 + math.cos(a) * 34, 70 + math.sin(a) * 34, 30, 17, 16, rot=a),
                          LEAF, 4.5, shadow=0.15, light=0.18, rim=False, var=0.3))
    out.append(shaded(ellipse_pts(70, 70, 14, 14, 14), STAR, 4, shadow=0.15, light=0.2, rim=False))
    return svg("\n".join(out), (0, 0, 140, 140))


def wind_puff():
    """One curly wind line (the fan blows these toward the boat). 120 x 50."""
    pts = [(6, 34), (40, 30), (70, 26), (92, 18), (100, 8), (90, 4), (84, 14), (94, 22)]
    return svg(brush(pts, 7, "#ffffff", (0.3, 0.1), opacity=0.9) + brush([(20, 44), (60, 42)], 5, "#ffffff", (0.3, 0.3), opacity=0.7),
               (0, 0, 120, 50))


def boat_hull():
    """The leaf boat's hull: a big green leaf curled up at both ends, with a twig mast.
    300 x 140; the deck line is y 86, the mast foot at (150, 90)."""
    hull = [(6, 54, "c"), (40, 84), (150, 92), (260, 84), (294, 50, "c"), (270, 108), (210, 128, "c"), (90, 128, "c"), (30, 108)]
    veins = [brush([(30, 100), (150, 112), (270, 100)], 3, LEAF[1], (0.2, 0.2))]
    for x in (70, 110, 150, 190, 230):
        veins.append(brush([(x, 110), (x + 16, 92)], 2.4, LEAF[1], (0.1, 0.3), opacity=0.8))
    out = [shaded(hull, LEAF, 6, inner="".join(veins), shadow=0.18, light=0.15, var=0.35)]
    return svg("\n".join(out), (0, 0, 300, 140))


def boat_sail():
    """The boat's sail on its twig mast: cloth tied to the mast. 160 x 200; the mast foot at (40, 196)."""
    mast = [(36, 196), (36, 8), (44, 8), (44, 196)]
    sail = [(46, 16), (110, 30), (146, 92), (120, 150), (46, 160)]
    patch = shaded(ellipse_pts(92, 90, 14, 12), CLOTH, 3, shadow=0.1, light=0, rim=False,
                   inner=brush([(84, 86), (100, 94)], 2, STRING, (0, 0)))
    out = [shaded(mast, BARK, 4.5, shadow=0.15, light=0.1, rim=False),
           shaded(sail, CLOTH, 5, shadow=0.15, light=0.18, inner=patch, var=0.35),
           brush([(46, 16), (36, 12)], 3, STRING, (0, 0)), brush([(46, 160), (40, 166)], 3, STRING, (0, 0))]
    return svg("\n".join(out), (0, 0, 160, 200))


def cart_body():
    """The sail cart's wooden box (levels 07, 09, 11, 14), 360 x 70: open at the top,
    planks along the sides; the wheels are separate pictures."""
    box = [(8, 6, "c"), (352, 6, "c"), (338, 64, "c"), (22, 64, "c")]
    planks = "".join(brush([(18 + (y - 6) * 0.2, y), (342 - (y - 6) * 0.2, y)], 2.4, GRAIN, (0.1, 0.1), opacity=0.55) for y in (26, 46))
    planks += "".join(nail(x, y, 4) for x in (34, 326) for y in (16, 54))
    out = [shaded(box, WOOD, 6, inner=planks, shadow=0.2, light=0.12, var=0.25),
           shaded([(2, 2), (358, 2), (358, 14), (2, 14)], WOOD, 4.5, shadow=0.12, light=0.2, rim=False)]
    return svg("\n".join(out), (0, 0, 360, 70))


def cart_stopper():
    """The cart track's end stop: a short thick wooden post with a red rubber bumper on
    its left face, 60 x 80; it stands on the shelf at its bottom edge."""
    post = [(18, 10, "c"), (52, 10, "c"), (54, 80), (16, 80)]
    grain = brush([(36, 18), (37, 72)], 2.2, GRAIN, (0.2, 0.2), opacity=0.5) + nail(35, 22, 4) + nail(35, 66, 4)
    pad = [(4, 26, "c"), (20, 24), (20, 64), (4, 62, "c")]
    out = [shaded(post, WOOD, 5, inner=grain, shadow=0.2, light=0.12, var=0.25),
           shaded(pad, ("#d9493b", "#a8302a", "#f07a68"), 4.5, shadow=0.15, light=0.2)]
    return svg("\n".join(out), (0, 0, 60, 84))


def cart_wheel():
    """A cart wheel with six spokes, 80 x 80, centre (40, 40)."""
    out = [shaded(ellipse_pts(40, 40, 36, 36, 24), WOOD, 5, shadow=0.2, light=0.12, var=0.25),
           fill(ellipse_pts(40, 40, 25, 25, 20), WOOD[1], 1.0)]
    for i in range(6):
        a = math.pi / 3 * i
        out.append(brush([(40 + math.cos(a) * 6, 40 + math.sin(a) * 6), (40 + math.cos(a) * 26, 40 + math.sin(a) * 26)], 5, WOOD[0], (0, 0)))
    out.append(shaded(ellipse_pts(40, 40, 9, 9, 12), METAL, 3, shadow=0.15, light=0.2, rim=False))
    return svg("\n".join(out), (0, 0, 80, 80))


def block(dot):
    """A tall wooden domino block (parts/block.md), 56 x 168, with a painted dot near the top."""
    body = [(8, 14, "c"), (14, 6), (42, 6), (48, 14, "c"), (48, 154, "c"), (42, 162), (14, 162), (8, 154, "c")]
    grain = "".join(brush([(x, 26), (x + 2, 80), (x - 1, 146)], 2.2, GRAIN, (0.2, 0.2), opacity=0.55) for x in (18, 36))
    dot_ = shaded(ellipse_pts(28, 36, 11, 11, 12), dot, 3.5, shadow=0.15, light=0.25, rim=False)
    out = [shaded(body, WOOD, 5.5, inner=grain + dot_, shadow=0.2, light=0.14, var=0.25)]
    return svg("\n".join(out), (0, 0, 56, 168))


def hedge():
    """Level 09: a tall leafy hedge, 240 x 420, standing on the grass at its bottom:
    a stack of overlapping leafy lumps, each inked, drawn from the top down."""
    import random
    rng = random.Random(9)
    out = [contact_shadow(120, 412, 110, 10, 0.3)]
    rows = [(70, [120]), (120, [78, 162]), (180, [58, 120, 182]), (245, [62, 122, 180]), (310, [58, 120, 182]), (372, [64, 120, 176])]
    lumps = []
    for y, xs in rows:
        for x in xs:
            r = rng.uniform(44, 52)
            lumps.append((x + rng.uniform(-5, 5), y + rng.uniform(-5, 5), r, rng.uniform(0, 1)))
    out.append(fill(ellipse_pts(120, 300, 92, 120, 16), INK, 1.0))
    for x, y, r, rot in lumps:                        # one inked silhouette round them all
        out.append(fill(ellipse_pts(x, y, r + 5, r * 0.9 + 5, 14, rot=rot), INK, 1.0))
    out.append(fill(ellipse_pts(120, 300, 88, 116, 16), GRASS[1], 1.0))
    for x, y, r, rot in lumps:
        lump = ellipse_pts(x, y, r, r * 0.9, 14, rot=rot)
        shade = brush([(x - r * 0.8, y + r * 0.35), (x, y + r * 0.85), (x + r * 0.8, y + r * 0.35)], 4, GRASS[1], (0.2, 0.2), opacity=0.9)
        vein = brush([(x - r * 0.35, y + r * 0.1), (x, y - r * 0.2), (x + r * 0.3, y + r * 0.05)], 3, GRASS[1], (0.2, 0.2), opacity=0.6)
        out.append(shaded(lump, GRASS, 0, inner=shade + vein, shadow=0.2, light=0.16, rim=False, var=0.35))
    return svg("\n".join(out), (0, 0, 240, 420))


def bird():
    """Level 09: a little round bird that pops out of the hedge, facing right. 100 x 90."""
    body = ellipse_pts(48, 52, 34, 30, 14)
    out = [shaded(body, TEAL, 5, shadow=0.18, light=0.2, var=0.3,
                  inner=fill(ellipse_pts(56, 64, 18, 14, 10), CLOTH[0], 0.95)),
           shaded([(78, 44), (98, 50), (78, 58)], HAT, 3.5, shadow=0.1, light=0.1, rim=False),
           fill(ellipse_pts(66, 40, 9, 10, 10), EYE[0], 1.0), fill(ellipse_pts(69, 41, 4.5, 5.5, 8), INK, 1.0),
           fill(ellipse_pts(70.5, 39, 1.6, 1.6, 6), "#ffffff", 1.0),
           brush([(34, 22), (40, 10), (46, 22)], 4, TEAL[1], (0.2, 0.2))]
    return svg("\n".join(out), (0, 0, 100, 90))


def pulley_wheel():
    """Level 15: the pulley's grooved wooden wheel with four spokes, 180 x 180, centre (90, 90)."""
    out = [shaded(ellipse_pts(90, 90, 84, 84, 28), WOOD, 6, shadow=0.2, light=0.12, var=0.25),
           fill(ellipse_pts(90, 90, 66, 66, 24), WOOD[1], 1.0),
           shaded(ellipse_pts(90, 90, 60, 60, 24), WOOD, 3.5, shadow=0.12, light=0.1, rim=False)]
    for i in range(4):
        a = math.pi / 4 + math.pi / 2 * i
        ca, sa = math.cos(a), math.sin(a)
        spoke = [(90 + ca * 14 - sa * 7, 90 + sa * 14 + ca * 7), (90 + ca * 58 - sa * 7, 90 + sa * 58 + ca * 7),
                 (90 + ca * 58 + sa * 7, 90 + sa * 58 - ca * 7), (90 + ca * 14 + sa * 7, 90 + sa * 14 - ca * 7)]
        out.append(fill(spoke, WOOD[1], 0.8))
    out.append(shaded(ellipse_pts(90, 90, 20, 20, 14), METAL, 4, shadow=0.15, light=0.2, rim=False))
    out.append(nail(90, 90, 6))
    return svg("\n".join(out), (0, 0, 180, 180))


def pulley_hook():
    """Level 15: the metal hook and strap the pulley wheel hangs from, 60 x 130; the axle at (30, 112)."""
    strap = [(22, 30), (38, 30), (38, 118), (22, 118)]
    hook = brush([(30, 30), (30, 10), (44, 4), (52, 14)], 9, INK, (0, 0))
    hook += brush([(30, 30), (30, 10), (44, 4), (52, 14)], 5, METAL[1], (0, 0))
    return svg(hook + shaded(strap, METAL, 4, shadow=0.15, light=0.2, rim=False), (0, 0, 60, 130))


def bucket():
    """Level 15: a wooden bucket with metal hoops and a rope handle, 120 x 130; the handle top at (60, 6)."""
    body = [(14, 40), (106, 40), (96, 124, "c"), (24, 124, "c")]
    staves = "".join(brush([(x, 46), (x + (x - 60) * -0.1, 118)], 2.2, GRAIN, (0.2, 0.2), opacity=0.5) for x in (36, 60, 84))
    hoops = "".join(shaded([(14 + (y - 40) * 0.12, y - 5), (106 - (y - 40) * 0.12, y - 5), (106 - (y - 40) * 0.12, y + 5), (14 + (y - 40) * 0.12, y + 5)],
                           METAL, 3, shadow=0.1, light=0.2, rim=False) for y in (56, 106))
    out = [brush([(16, 42), (30, 10), (60, 6), (90, 10), (104, 42)], 7, INK, (0, 0)),
           brush([(16, 42), (30, 10), (60, 6), (90, 10), (104, 42)], 4, STRING, (0, 0)),
           shaded(body, WOOD, 6, inner=staves + hoops, shadow=0.2, light=0.12, var=0.25),
           fill(ellipse_pts(60, 40, 46, 9, 16), INK, 0.85)]
    return svg("\n".join(out), (0, 0, 120, 130))


def pipe():
    """Levels 17, 18, 20: a fat bent wooden pipe, a U on its side with both mouths facing
    right (the game mirrors it to face left). 310 x 336; the tube's middle line runs
    along y 62 (top arm) and y 272 (bottom arm), round a bend centred on (165, 167)."""
    cx, cy, rm, half = 165, 167, 105, 56
    def arc(r, a0, a1, n=14):
        return [(cx + r * math.cos(a0 + (a1 - a0) * i / n), cy + r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]
    outer = [(288, cy - rm - half)] + arc(rm + half, -math.pi / 2, -3 * math.pi / 2)[0:] + [(288, cy + rm + half)]
    inner = [(288, cy + rm - half)] + arc(rm - half, math.pi / 2, 3 * math.pi / 2) + [(288, cy - rm + half)]
    body = outer + inner
    mid = [(270, cy - rm)] + arc(rm, -math.pi / 2, -3 * math.pi / 2) + [(270, cy + rm)]
    grain = (brush([(p[0], p[1] - 22) if False else p for p in arc(rm + 28, -math.pi / 2, -3 * math.pi / 2)], 2.4, GRAIN, (0.2, 0.2), opacity=0.5)
             + brush(arc(rm - 26, -math.pi / 2, -3 * math.pi / 2), 2.4, GRAIN, (0.2, 0.2), opacity=0.5)
             + brush(mid, 26, "#ffffff", (0.3, 0.3), opacity=0.12))
    hoops = "".join(shaded([(234, y - half - 2), (252, y - half - 2), (252, y + half + 2), (234, y + half + 2)],
                           METAL, 3, shadow=0.1, light=0.2, rim=False) for y in (cy - rm, cy + rm))
    mouths = "".join(fill(ellipse_pts(286, y, 15, half - 6, 16), INK, 0.9) + outline(ellipse_pts(286, y, 15, half - 6, 16), 4, 0.3)
                     for y in (cy - rm, cy + rm))
    out = [contact_shadow(160, 330, 110, 10, 0.15),
           shaded(body, WOOD, 7, inner=grain + hoops, shadow=0.22, light=0.14, var=0.3),
           mouths]
    return svg("\n".join(out), (0, 0, 310, 336))



def lever_base():
    """Medium levels' lever (parts/lever.md): a low wooden foot with a metal pivot, 120 x 56;
    it stands on the shelf at its bottom edge, the pivot at (30, 22)."""
    foot = [(6, 30, "c"), (20, 14, "c"), (44, 14, "c"), (114, 40, "c"), (116, 54), (4, 54)]
    grain = brush([(14, 44), (104, 46)], 2.2, GRAIN, (0.2, 0.2), opacity=0.5) + nail(96, 46, 4)
    out = [shaded(foot, WOOD, 5, inner=grain, shadow=0.2, light=0.12, var=0.25),
           shaded(ellipse_pts(30, 22, 11, 11, 12), METAL, 3.5, shadow=0.15, light=0.25, rim=False)]
    return svg("\n".join(out), (0, 0, 120, 58))


def lever_arm():
    """The lever's arm: a wooden paddle with a red knob on its free end, 170 x 44;
    it turns round its pivot hole at (22, 22)."""
    arm = [(8, 14, "c"), (24, 10), (144, 14), (150, 30), (24, 34), (8, 30, "c")]
    grain = brush([(36, 22), (136, 23)], 2.2, GRAIN, (0.2, 0.2), opacity=0.5)
    knob = shaded(ellipse_pts(150, 22, 18, 18, 14), ("#d9493b", "#a8302a", "#f07a68"), 4.5, shadow=0.15, light=0.25)
    out = [shaded(arm, WOOD, 5, inner=grain, shadow=0.2, light=0.12, var=0.25), knob,
           shaded(ellipse_pts(22, 22, 7, 7, 10), METAL, 3, shadow=0.15, light=0.25, rim=False)]
    return svg("\n".join(out), (0, 0, 172, 44))


def gate():
    """Medium levels' little gate (parts/lever.md): two wooden slats and a cross bar, hung
    from a metal hinge at its top, 90 x 170; the hinge at (45, 12)."""
    out = []
    for x in (14, 50):
        slat = [(x, 24, "c"), (x + 8, 14), (x + 18, 14), (x + 26, 24, "c"), (x + 26, 162, "c"), (x, 162, "c")]
        grain = brush([(x + 13, 30), (x + 14, 150)], 2.0, GRAIN, (0.2, 0.2), opacity=0.5)
        out.append(shaded(slat, WOOD, 5, inner=grain, shadow=0.2, light=0.12, var=0.25))
    bar = [(6, 70, "c"), (84, 62, "c"), (84, 84, "c"), (6, 92, "c")]
    out.append(shaded(bar, WOOD, 4.5, inner=nail(26, 80, 4) + nail(64, 74, 4), shadow=0.15, light=0.15, var=0.2))
    out.append(shaded([(20, 4, "c"), (70, 4, "c"), (70, 20, "c"), (20, 20, "c")], METAL, 3.5, shadow=0.15, light=0.25, rim=False))
    out.append(shaded(ellipse_pts(45, 12, 6, 6, 10), METAL, 2.5, shadow=0.2, light=0.2, rim=False))
    return svg("\n".join(out), (0, 0, 90, 172))

BELT = ("#4d515b", "#33363d", "#717684")


def belt():
    """Hard levels' conveyor belt (parts/belt.md): a dark rubber belt round two metal
    rollers on a wooden rail with a big yellow arrow, 360 x 92. The belt's top is y 6,
    the rollers at (30, 27) and (330, 27); the moving tread marks are drawn in the game."""
    rail = [(14, 46, "c"), (346, 46, "c"), (350, 86, "c"), (10, 86, "c")]
    grain = brush([(60, 76), (150, 74)], 2.6, GRAIN, (0.2, 0.2), opacity=0.5) + brush([(220, 78), (300, 76)], 2.6, GRAIN, (0.2, 0.2), opacity=0.5)
    arrow = [(120, 59, "c"), (204, 59), (204, 50, "c"), (242, 67, "c"), (204, 84, "c"), (204, 75), (120, 75, "c")]
    band = rounded([(8, 6), (352, 6), (352, 48), (8, 48)], 20, 5)
    out = [shaded(rail, WOOD, 6, inner=grain + nail(30, 66) + nail(330, 66), shadow=0.15, light=0.1, var=0.3),
           shaded(arrow, STAR, 4.5, shadow=0.15, light=0.2),
           shaded(band, BELT, 6, shadow=0.2, light=0.12, rim=False)]
    for x in (30, 330):
        out.append(shaded(ellipse_pts(x, 27, 16, 16, 14), METAL, 4, shadow=0.15, light=0.25, rim=False))
        out.append(fill(ellipse_pts(x, 27, 5, 5, 10), INK, 0.8))
    return svg("\n".join(out), (0, 0, 360, 92))

def files():
    reset_ids()
    return {
        "ball.svg": ball(), "ball-shine.svg": ball_shine(), "honey-pot.svg": honey_pot(), "plank.svg": plank(),
        "tail-spring/base.svg": spring_base(), "tail-spring/coil.svg": spring_coil(), "tail-spring/tail.svg": spring_tail(),
        "sparkle.svg": sparkle(), "hand.svg": hint_glove(), "crate.svg": crate(), "glove-pad.svg": glove_pad(),
        "bumper/bumper.svg": bumper(), "bumper/flash.svg": bumper_flash(), "bumper/bee.svg": bumper_bee(),
        "slingshot/branch.svg": slingshot(), "slingshot/pouch.svg": sling_pouch(),
        "fan/stand.svg": fan_stand(), "fan/wheel.svg": fan_wheel(), "fan/blades.svg": fan_blades(), "fan/wind.svg": wind_puff(),
        "boat/hull.svg": boat_hull(),
        "cart/body.svg": cart_body(), "cart/wheel.svg": cart_wheel(), "cart/stopper.svg": cart_stopper(),
        "pulley/wheel.svg": pulley_wheel(), "pulley/hook.svg": pulley_hook(), "pulley/bucket.svg": bucket(), "pipe/pipe.svg": pipe(),
        "lever/base.svg": lever_base(), "lever/arm.svg": lever_arm(), "lever/gate.svg": gate(),
        "hedge/hedge.svg": hedge(), "hedge/bird.svg": bird(),
        "block/red.svg": block(BALL), "block/yellow.svg": block(STAR), "block/green.svg": block(LEAF), "boat/sail.svg": boat_sail(),
        "belt/belt.svg": belt(),
    }
