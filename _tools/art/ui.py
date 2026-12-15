"""UI: glossy round buttons (green, orange, grey), their icons, the reward star."""
import math
from ink import *
from palette import *

R = 100   # button radius in the SVG (the game scales it to the button's radius)


def button(tones):
    base, dark, lite = tones
    disc = ellipse_pts(110, 110, R - 4, R - 4, 16)
    top = ellipse_pts(110, 104, R - 16, R - 22, 16)
    cid = uid("c")
    gid = uid("g")
    out = [contact_shadow(116, 124, R + 6, R + 6, 0.25),
           fill(disc, dark),
           # the raised face: lighter towards the top, a bevel underneath
           f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{lite}"/>'
           f'<stop offset="0.45" stop-color="{base}"/><stop offset="1" stop-color="{base}"/></linearGradient>',
           f'<path d="{path_d(top)}" fill="url(#{gid})"/>',
           f'<clipPath id="{cid}"><path d="{path_d(top)}"/></clipPath>',
           # glossy shine across the top
           f'<g clip-path="url(#{cid})"><path d="{path_d(ellipse_pts(100, 52, 70, 34, 12))}" fill="#ffffff" opacity="0.45"/></g>',
           brush([(150, 50), (172, 74), (182, 100)], 8, "#ffffff", (0.3, 0.3), opacity=0.6),
           outline(disc, 11, 0.4)]
    return svg("\n".join(out), (0, 0, 230, 240))


def _icon(shape, w=9):
    white = ("#ffffff", "#dfe6ee", "#ffffff")
    return shaded(shape, white, w, shadow=0.1, light=0, rim=False, var=0.3)


def icon_play():
    return svg(_icon(rounded([(84, 58), (156, 110), (84, 162)], 16)), (0, 0, 220, 220))


def icon_next():
    arrow = rounded([(54, 92), (112, 92), (112, 60), (168, 110), (112, 160), (112, 128), (54, 128)], 8)
    return svg(_icon(arrow), (0, 0, 220, 220))


def icon_retry():
    pts = []
    for i in range(0, 23):
        a = math.radians(-50 + i * 12)
        pts.append((110 + 46 * math.cos(a), 110 + 46 * math.sin(a)))
    ring = brush(pts, 24, INK, (0, 0)) + brush(pts, 14, "#ffffff", (0, 0))
    a = math.radians(-50)
    tip = (110 + 46 * math.cos(a), 110 + 46 * math.sin(a))
    head = rounded([(tip[0] - 32, tip[1] - 18), (tip[0] + 30, tip[1] - 16), (tip[0] + 2, tip[1] + 32)], 8)
    return svg(ring + _icon(head), (0, 0, 220, 220))


def icon_home():
    house = rounded([(110, 50), (168, 104), (148, 104), (148, 160), (72, 160), (72, 104), (52, 104)], 7)
    door = rounded([(98, 124), (122, 124), (122, 160), (98, 160)], 6)
    return svg(_icon(house) + fill(door, INK_SOFT) + outline(door, 6, 0.2), (0, 0, 220, 220))


def _speaker():
    """A chunky speaker: box plus cone, pointing right."""
    return _icon(rounded([(52, 88), (82, 88), (118, 56), (118, 164), (82, 132), (52, 132)], 9))


def icon_sound_on():
    waves = ""
    for r, w in [(26, 13), (50, 13)]:
        pts = [(122 + r * math.cos(math.radians(a)), 110 + r * math.sin(math.radians(a))) for a in range(-48, 49, 12)]
        waves += brush(pts, w + 9, INK, (0, 0)) + brush(pts, w, "#ffffff", (0, 0))
    return svg(_speaker() + waves, (0, 0, 220, 220))


def icon_sound_off():
    cross = ""
    for a, b in [((134, 84), (178, 136)), ((178, 84), (134, 136))]:
        cross += brush([a, b], 30, INK, (0, 0)) + brush([a, b], 19, "#ffffff", (0, 0))
    return svg(_speaker() + cross, (0, 0, 220, 220))


def pill(tones, w=600, h=176):
    """A wide glossy menu button (icon on the left, a label beside it, added in game)."""
    base, dark, lite = tones
    r = h / 2 - 4
    x0, y0 = 10, 10
    face = rounded([(x0, y0), (x0 + w, y0), (x0 + w, y0 + h), (x0, y0 + h)], r, 8)
    top = rounded([(x0 + 10, y0 + 8), (x0 + w - 10, y0 + 8), (x0 + w - 10, y0 + h - 22), (x0 + 10, y0 + h - 22)], r - 12, 8)
    gloss = rounded([(x0 + 40, y0 + 18), (x0 + w - 60, y0 + 18), (x0 + w - 60, y0 + h * 0.42), (x0 + 40, y0 + h * 0.42)], h * 0.2, 6)
    cid, gid = uid("c"), uid("g")
    out = [contact_shadow(x0 + w / 2 + 6, y0 + h / 2 + 14, w / 2 + 10, h / 2 + 6, 0.25),
           fill(face, dark),
           f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{lite}"/>'
           f'<stop offset="0.45" stop-color="{base}"/><stop offset="1" stop-color="{base}"/></linearGradient>',
           f'<path d="{path_d(top)}" fill="url(#{gid})"/>',
           f'<clipPath id="{cid}"><path d="{path_d(top)}"/></clipPath>',
           f'<g clip-path="url(#{cid})"><path d="{path_d(gloss)}" fill="#ffffff" opacity="0.35"/></g>',
           # a darker round socket for the icon
           fill(ellipse_pts(x0 + h / 2 + 4, y0 + h / 2 - 6, h * 0.38, h * 0.38, 16), dark, 0.45),
           outline(face, 11, 0.4)]
    return svg("\n".join(out), (0, 0, w + 30, h + 34))


def panel(w=1000, h=640):
    """A cream storybook board for the settings and confirm screens."""
    pts = rounded([(20, 20), (20 + w, 20), (20 + w, 20 + h), (20, 20 + h)], 60, 8)
    inner = [brush([(70, 60 + h * 0.15), (70, 40 + h * 0.85)], 6, CREAM_PANEL[1], (0.3, 0.3), opacity=0.8)]
    out = [contact_shadow(30 + w / 2, 40 + h / 2, w / 2 + 20, h / 2 + 20, 0.3),
           shaded(pts, CREAM_PANEL, 12, inner="\n".join(inner), shadow=0.03, light=0.02, hi_size=0.9, var=0.35)]
    return svg("\n".join(out), (0, 0, w + 60, h + 70))


def _stroke_icon(lines, w=26):
    """White brush strokes with an ink edge, like the other icons."""
    ink = "".join(brush(l, w + 12, INK, (0, 0)) for l in lines)
    white = "".join(brush(l, w, "#ffffff", (0, 0)) for l in lines)
    return ink + white


def icon_gear():
    pts = []
    for i in range(8):
        a = i * math.pi / 4
        for da, r in [(-0.2, 54), (-0.13, 76), (0.13, 76), (0.2, 54)]:
            pts.append((110 + r * math.cos(a + da), 110 + r * math.sin(a + da), "c"))
    hole = ellipse_pts(110, 110, 22, 22, 14)
    return svg(_icon(pts) + fill(hole, INK) + outline(hole, 6, 0.2), (0, 0, 220, 220))


def icon_door():
    door = rounded([(66, 40), (154, 40), (154, 182), (66, 182)], 10)
    knob = fill(ellipse_pts(136, 116, 9, 9, 10), INK)
    step = rounded([(40, 182), (180, 182), (180, 196), (40, 196)], 5)
    return svg(_icon(step) + _icon(door) + knob +
               brush([(80, 58), (80, 168)], 5, INK_SOFT, (0.2, 0.2), opacity=0.5), (0, 0, 220, 220))


def icon_check():
    return svg(_stroke_icon([[(52, 112, "c"), (92, 152, "c"), (170, 66, "c")]], 34), (0, 0, 220, 220))


def icon_cross():
    return svg(_stroke_icon([[(62, 62), (158, 158)], [(158, 62), (62, 158)]], 34), (0, 0, 220, 220))


def icon_note():
    head1 = ellipse_pts(74, 152, 26, 20, 14, rot=-0.35)
    head2 = ellipse_pts(150, 134, 26, 20, 14, rot=-0.35)
    stems = [[(96, 146), (96, 60)], [(172, 128), (172, 44)]]
    beam = rounded([(92, 52), (176, 34), (176, 62), (92, 80)], 6)
    return svg(_stroke_icon(stems, 12) + _icon(beam) + _icon(head1) + _icon(head2), (0, 0, 220, 220))


def icon_back():
    arrow = rounded([(166, 92), (108, 92), (108, 60), (52, 110), (108, 160), (108, 128), (166, 128)], 8)
    return svg(_icon(arrow), (0, 0, 220, 220))


def icon_continue():
    """A bold, friendly 'carry on' arrow pointing right: a rounded shaft and a wide,
    symmetric head with rounded corners (the back arrow's twin, a little chunkier)."""
    arrow = rounded([(48, 90), (112, 90), (112, 52), (176, 110), (112, 168), (112, 130), (48, 130)], 10)
    return svg(_icon(arrow), (0, 0, 220, 220))


def icon_hint():
    """The hint button: a big four-point twinkle (the same shape as the hint sparkle)
    with a little one beside it."""
    def twinkle(cx, cy, r, w):
        pts = []
        for i in range(8):
            rr = r if i % 2 == 0 else r * 0.3
            a = -math.pi / 2 + i * math.pi / 4
            pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a), "c" if i % 2 else None))
        pts = [(x, y, c) if c else (x, y) for x, y, c in pts]
        return _icon(pts, w)
    return svg(twinkle(100, 118, 70, 9) + twinkle(160, 62, 28, 7), (0, 0, 220, 220))


def icon_dice():
    """The dice button: a chunky white die, a little tilted, showing five ink pips."""
    a = math.radians(-10)
    def rot(x, y):
        x, y = x - 110, y - 110
        return (110 + x * math.cos(a) - y * math.sin(a), 110 + x * math.sin(a) + y * math.cos(a))
    body = rounded([rot(46, 46), rot(174, 46), rot(174, 174), rot(46, 174)], 26)
    pips = ""
    for px, py in [(80, 80), (140, 80), (110, 110), (80, 140), (140, 140)]:
        c = rot(px, py)
        pips += fill(ellipse_pts(c[0], c[1], 14, 14, 12), INK)
    return svg(_icon(body) + pips, (0, 0, 220, 220))


def star():
    pts = []
    for i in range(10):
        r = 150 if i % 2 == 0 else 70
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((170 + r * math.cos(a), 170 + r * math.sin(a), "c"))
    face = [fill(ellipse_pts(146, 166, 10, 13), INK), fill(ellipse_pts(194, 166, 10, 13), INK),
            fill(ellipse_pts(149, 161, 3.5, 3.5), "#ffffff"), fill(ellipse_pts(197, 161, 3.5, 3.5), "#ffffff"),
            brush([(148, 192), (170, 206), (192, 192)], 7, INK, (0.2, 0.2)),
            blush(126, 196, 16, 10, opacity=0.6), blush(214, 196, 16, 10, opacity=0.6)]
    out = [contact_shadow(178, 186, 150, 150, 0.18),
           shaded(pts, STAR, 12, inner="\n".join(face), shadow=0.12, light=0.14, hi_size=0.45)]
    return svg("\n".join(out), (0, 0, 340, 340))


def files():
    reset_ids()
    return {
        "ui/button-green.svg": button(GREEN), "ui/button-orange.svg": button(ORANGE), "ui/button-grey.svg": button(GREY),
        "ui/icon-play.svg": icon_play(), "ui/icon-next.svg": icon_next(), "ui/icon-retry.svg": icon_retry(),
        "ui/icon-home.svg": icon_home(), "ui/star.svg": star(),
        "ui/icon-sound-on.svg": icon_sound_on(), "ui/icon-sound-off.svg": icon_sound_off(),
        "ui/button-red.svg": button(RED), "ui/button-teal.svg": button(TEAL), "ui/button-purple.svg": button(PURPLE),
        "ui/pill-green.svg": pill(GREEN), "ui/pill-orange.svg": pill(ORANGE), "ui/pill-teal.svg": pill(TEAL),
        "ui/pill-red.svg": pill(RED), "ui/panel.svg": panel(),
        "ui/icon-gear.svg": icon_gear(), "ui/icon-door.svg": icon_door(), "ui/icon-check.svg": icon_check(),
        "ui/icon-cross.svg": icon_cross(), "ui/icon-note.svg": icon_note(), "ui/icon-back.svg": icon_back(),
        "ui/icon-continue.svg": icon_continue(), "ui/icon-hint.svg": icon_hint(), "ui/icon-dice.svg": icon_dice(),
    }
