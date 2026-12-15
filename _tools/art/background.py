"""Each level's still picture, baked into one 1920 x 1200 texture: sky, sun, clouds,
far hills, tree line, near hills, meadow with grass tufts and flowers, the wooden
shelves and posts, and the toolbox tray. Shelf, post and tray shapes come from the
level itself (godot ... --autotest=dumpN), so the picture always matches the physics."""
import json, math, pathlib, random, subprocess
from ink import *
from palette import *

ROOT = pathlib.Path(__file__).resolve().parents[2]
W, H = 1920, 1200

SCENERY = {
    1: {"clouds": [(420, 170, 1.0), (1420, 120, 0.9), (980, 260, 0.75)],
        "hills": [((300, 1180), 360), ((1250, 1250), 420)], "far": [((800, 1120), 520), ((1700, 1150), 420)]},
    2: {"clouds": [(560, 150, 0.95), (1000, 270, 0.75), (1560, 110, 0.9)],
        "hills": [((420, 1200), 380), ((1500, 1260), 440)], "far": [((150, 1130), 430), ((1050, 1110), 500)]},
    3: {"clouds": [(300, 130, 0.85), (880, 220, 1.0), (1380, 140, 0.7)],
        "hills": [((200, 1240), 420), ((1250, 1220), 380)], "far": [((700, 1120), 480), ((1600, 1140), 460)]},
    4: {"clouds": [(330, 120, 0.8), (1050, 250, 0.9), (1500, 110, 0.75)],
        "hills": [((600, 1230), 400), ((1700, 1250), 420)], "far": [((250, 1130), 450), ((1250, 1120), 500)]},
    5: {"clouds": [(250, 110, 0.75), (820, 90, 0.8), (1700, 300, 0.7)],
        "hills": [((350, 1220), 380), ((1450, 1240), 440)], "far": [((900, 1120), 500), ((1800, 1130), 420)]},
    6: {"clouds": [(700, 120, 0.85), (1150, 230, 0.7), (1550, 100, 0.8)],
        "hills": [((500, 1250), 420), ((1600, 1220), 380)], "far": [((100, 1120), 460), ((1200, 1130), 500)]},
    7: {"clouds": [(500, 140, 0.9), (1100, 110, 0.75), (1450, 250, 0.85)],
        "hills": [((300, 1230), 420), ((1300, 1250), 400)], "far": [((850, 1120), 480), ((1750, 1140), 440)]},
    8: {"clouds": [(380, 120, 0.8), (950, 210, 0.9), (1600, 130, 0.7)],
        "hills": [((700, 1240), 400), ((1650, 1230), 420)], "far": [((200, 1120), 470), ((1150, 1130), 480)]},
    9: {"clouds": [(250, 150, 0.85), (800, 100, 0.8), (1350, 200, 0.9)],
        "hills": [((450, 1220), 380), ((1500, 1250), 440)], "far": [((1000, 1120), 500), ((1850, 1130), 430)]},
    10: {"clouds": [(620, 120, 0.9), (1200, 160, 0.75), (1700, 280, 0.7)],
         "hills": [((250, 1240), 410), ((1200, 1230), 400)], "far": [((700, 1130), 470), ((1600, 1120), 480)]},
    11: {"clouds": [(400, 130, 0.75), (1000, 250, 0.85), (1500, 120, 0.9)],
         "hills": [((550, 1250), 430), ((1750, 1230), 390)], "far": [((150, 1120), 450), ((1100, 1130), 500)]},
    12: {"clouds": [(300, 100, 0.9), (900, 170, 0.8), (1300, 90, 0.7)],
         "hills": [((400, 1230), 400), ((1400, 1240), 420)], "far": [((900, 1120), 490), ((1800, 1140), 440)]},
    13: {"clouds": [(550, 160, 0.8), (1050, 100, 0.9), (1650, 260, 0.75)],
         "hills": [((200, 1250), 420), ((1300, 1220), 390)], "far": [((750, 1130), 470), ((1650, 1120), 490)]},
    14: {"clouds": [(350, 110, 0.85), (1150, 140, 0.9), (1550, 280, 0.7)],
         "hills": [((650, 1240), 410), ((1700, 1250), 400)], "far": [((250, 1120), 480), ((1250, 1130), 500)]},
    15: {"clouds": [(450, 150, 0.8), (900, 90, 0.75), (1400, 180, 0.85)],
         "hills": [((350, 1230), 400), ((1450, 1240), 430)], "far": [((950, 1120), 480), ((1800, 1130), 450)]},
    16: {"clouds": [(520, 120, 0.85), (980, 230, 0.75), (1450, 110, 0.8)],
         "hills": [((500, 1240), 410), ((1600, 1230), 420)], "far": [((150, 1120), 470), ((1100, 1130), 490)]},
    17: {"clouds": [(380, 140, 0.8), (760, 250, 0.7), (1250, 120, 0.9)],
         "hills": [((300, 1230), 400), ((1350, 1250), 430)], "far": [((800, 1120), 480), ((1700, 1130), 460)]},
    18: {"clouds": [(300, 120, 0.85), (700, 240, 0.7), (1150, 130, 0.8)],
         "hills": [((600, 1240), 420), ((1650, 1230), 400)], "far": [((200, 1130), 470), ((1150, 1120), 500)]},
    19: {"clouds": [(330, 150, 0.8), (1000, 120, 0.75), (1350, 250, 0.7)],
         "hills": [((400, 1230), 400), ((1500, 1250), 430)], "far": [((900, 1130), 480), ((1750, 1120), 460)]},
    20: {"clouds": [(560, 130, 0.8), (1120, 200, 0.75), (1600, 120, 0.7)],
         "hills": [((300, 1240), 420), ((1300, 1230), 440)], "far": [((800, 1120), 500), ((1700, 1130), 460)]},
}

# Medium and hard levels (21 to 60): the same meadow, clouds and hills shuffled a
# little per level (fixed per level, so a rebake gives the same picture).
def _scenery(n):
    import random
    r = random.Random(n * 7919)
    clouds = [(r.randint(300, 600), r.randint(110, 200), 0.8 + r.random() * 0.2),
              (r.randint(850, 1150), r.randint(150, 280), 0.7 + r.random() * 0.15),
              (r.randint(1350, 1650), r.randint(100, 220), 0.75 + r.random() * 0.2)]
    hills = [((r.randint(250, 650), r.randint(1180, 1250)), r.randint(360, 430)),
             ((r.randint(1200, 1650), r.randint(1200, 1250)), r.randint(380, 440))]
    far = [((r.randint(700, 1000), r.randint(1110, 1140)), r.randint(460, 520)),
           ((r.randint(1600, 1800), r.randint(1110, 1150)), r.randint(420, 480))]
    return {"clouds": clouds, "hills": hills, "far": far}

for _n in range(21, 61):
    SCENERY.setdefault(_n, _scenery(_n))


def geometry(level):
    out = subprocess.run(["godot", "--headless", "--path", str(ROOT / "game"), "--", f"--autotest=dump{level}"],
                         capture_output=True, text=True).stdout
    line = next(l for l in out.splitlines() if l.startswith("GEOMETRY "))
    return json.loads(line[len("GEOMETRY "):])


def sky(ground):
    gid, sid = uid("g"), uid("g")
    return (f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{SKY_TOP}"/>'
            f'<stop offset="1" stop-color="{SKY_LOW}"/></linearGradient>'
            f'<rect x="0" y="0" width="{W}" height="{ground}" fill="url(#{gid})"/>'
            f'<radialGradient id="{sid}"><stop offset="0" stop-color="#fff8d8" stop-opacity="0.75"/>'
            f'<stop offset="1" stop-color="#fff8d8" stop-opacity="0"/></radialGradient>'
            f'<circle cx="{SUN[0]}" cy="{SUN[1]}" r="330" fill="url(#{sid})"/>')


SUN = (1730, 232)   # clear of the speaker and house buttons in the top-right corner


def sun():
    disc = ellipse_pts(SUN[0], SUN[1], 68, 68, 16)
    return shaded(disc, ("#ffe066", "#f7c844", "#fff6b0"), 7, shadow=0.08, light=0.12, hi_size=0.5, var=0.3,
                  rim=False).replace(INK, INK_SOFT)


def cloud(cx, cy, k):
    bumps = [(-92, 18, 44), (-44, -10, 58), (16, -30, 66), (76, -4, 54), (118, 22, 40), (10, 26, 60), (-40, 30, 46), (70, 30, 46)]
    bumps = [(cx + dx * k, cy + dy * k, r * k) for dx, dy, r in bumps]
    out = []
    for x, y, r in bumps:   # soft ink around the whole cloud
        out.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r + 5)}" fill="{INK_SOFT}" opacity="0.55"/>')
    for x, y, r in bumps:
        out.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="{CLOUD[1]}"/>')
    for x, y, r in bumps:   # lit tops, towards the sun
        out.append(f'<circle cx="{f(x + r * 0.12)}" cy="{f(y - r * 0.16)}" r="{f(r * 0.9)}" fill="{CLOUD[0]}"/>')
    x, y, r = bumps[2]
    out.append(brush([(x - r * 0.2, y - r * 0.55), (x + r * 0.25, y - r * 0.62), (x + r * 0.55, y - r * 0.4)], 6 * k, "#ffffff", (0.3, 0.3)))
    return "\n".join(out)


def hill(cx, cy, r, tones, opacity=1.0, line=0.35, rng=None):
    pts = ellipse_pts(cx, cy, r * 1.4, r, 14)
    gid = uid("g")
    g = (f'<linearGradient id="{gid}" x1="0" y1="0" x2="0.3" y2="1"><stop offset="0" stop-color="{tones[2]}"/>'
         f'<stop offset="0.35" stop-color="{tones[0]}"/><stop offset="1" stop-color="{tones[1]}"/></linearGradient>')
    out = [g, f'<path d="{path_d(pts)}" fill="url(#{gid})" opacity="{opacity}"/>']
    if rng:   # a hint of texture: a few soft grass marks
        for _ in range(int(r / 30)):
            a = rng.uniform(-2.6, -0.5)
            rr = rng.uniform(0.35, 0.85)
            x, y = cx + math.cos(a) * r * 1.4 * rr, cy + math.sin(a) * r * rr
            out.append(brush([(x - 9, y + 4), (x, y - 5), (x + 9, y + 4)], 3, tones[1], (0.3, 0.3), opacity=0.5))
    out.append(f'<path d="{path_d(pts)}" fill="none" stroke="{INK_SOFT}" stroke-width="5" opacity="{line}"/>')
    return "\n".join(out)


def tree_line(rng, ground):
    pts = [(-20, ground + 10)]
    x = -20
    while x < W + 40:
        h = rng.uniform(40, 85)
        w = rng.uniform(60, 110)
        pts += [(x + w * 0.15, ground - h * 0.7), (x + w * 0.5, ground - h), (x + w * 0.85, ground - h * 0.75)]
        x += w * 0.8
    pts += [(W + 40, ground + 10)]
    shape = pts
    gid = uid("g")
    return (f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{TREES[2]}"/>'
            f'<stop offset="0.4" stop-color="{TREES[0]}"/><stop offset="1" stop-color="{TREES[1]}"/></linearGradient>'
            f'<path d="{path_d(shape, tension=0.8)}" fill="url(#{gid})"/>'
            f'<path d="{path_d(shape, tension=0.8)}" fill="none" stroke="{INK_SOFT}" stroke-width="4" opacity="0.3"/>')


def meadow(ground, rng, keep_clear):
    gid = uid("g")
    out = [f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{GRASS[2]}"/>'
           f'<stop offset="0.12" stop-color="{GRASS[0]}"/><stop offset="1" stop-color="{GRASS[1]}"/></linearGradient>',
           f'<rect x="0" y="{ground}" width="{W}" height="{H - ground}" fill="url(#{gid})"/>']
    # soft grass marks in the meadow
    for _ in range(46):
        x, y = rng.uniform(0, W), rng.uniform(ground + 30, H - 10)
        out.append(brush([(x - 10, y + 5), (x, y - 6), (x + 10, y + 5)], 3.5, GRASS[1], (0.3, 0.3), opacity=0.55))
    # the ground line
    out.append(brush([(-10, ground + 1), (W / 2, ground), (W + 10, ground + 1)], 7, INK, (0, 0)))
    # grass tufts breaking the ground line
    x = 10
    while x < W:
        if not any(a <= x <= b for a, b in keep_clear):
            k = rng.uniform(0.7, 1.2)
            for dx, h, lean in ((-8, 18, -6), (0, 26, 2), (8, 17, 7)):
                out.append(brush([(x + dx * k, ground + 6), (x + dx * k + lean * 0.4 * k, ground - h * 0.5 * k),
                                  (x + dx * k + lean * k, ground - h * k)], 6 * k, GRASS[1], (0.0, 0.7)))
                out.append(brush([(x + dx * k, ground + 6), (x + dx * k + lean * 0.4 * k, ground - h * 0.5 * k),
                                  (x + dx * k + lean * k, ground - h * k)], 3 * k, GRASS[2], (0.0, 0.7), opacity=0.8))
        x += rng.uniform(38, 80)
    # flowers
    placed = 0
    tries = 0
    while placed < 9 and tries < 200:
        tries += 1
        x = rng.uniform(60, W - 60)
        if any(a - 30 <= x <= b + 30 for a, b in keep_clear):
            continue
        y = ground + rng.uniform(-6, 26)
        out.append(flower(x, y, rng.choice([PETAL, PETAL, PETAL_PINK]), rng.uniform(0.8, 1.15)))
        placed += 1
    return "\n".join(out)


def flower(x, y, petal, k):
    out = [brush([(x, y + 22 * k), (x - 2 * k, y + 8 * k), (x, y)], 4 * k, GRASS[1], (0, 0.2))]
    for i in range(5):
        a = -math.pi / 2 + i * 2 * math.pi / 5
        px, py = x + math.cos(a) * 9 * k, y + math.sin(a) * 9 * k
        p = ellipse_pts(px, py, 7 * k, 5.5 * k, 8, rot=a)
        out.append(fill(p, petal) + outline(p, 2.6 * k, 0.2, INK_SOFT))
    out.append(fill(ellipse_pts(x, y, 5 * k, 5 * k), FLOWER_MID) + outline(ellipse_pts(x, y, 5 * k, 5 * k), 2.4 * k, 0.2, INK_SOFT))
    return "\n".join(out)


def nail(x, y, r=4.5):
    return (fill(ellipse_pts(x, y, r + 1.6, r + 1.6), INK) + fill(ellipse_pts(x, y, r, r), METAL[0]) +
            fill(ellipse_pts(x + r * 0.3, y - r * 0.3, r * 0.45, r * 0.45), METAL[2]))


def post(x, y, w, h, ground):
    pts = [(x, y, "c"), (x + w, y, "c"), (x + w, y + h, "c"), (x, y + h, "c")]
    inner = [brush([(x + w * 0.35, y + 30), (x + w * 0.4, y + h * 0.4), (x + w * 0.32, y + h * 0.7)], 2.6, GRAIN, (0.2, 0.2), opacity=0.8),
             brush([(x + w * 0.7, y + h * 0.45), (x + w * 0.66, y + h - 30)], 2.4, GRAIN, (0.2, 0.2), opacity=0.7)]
    out = [contact_shadow(x + w / 2 + 4, ground + 4, w * 2.2, 9, 0.3),
           shaded(pts, (WOOD[1], "#7a4c26", WOOD[0]), 6, inner="\n".join(inner), shadow=0.25, light=0.0, var=0.4)]
    return "\n".join(out)


def bracket(x, y, w):
    """A metal plate where a post meets its shelf."""
    plate = [(x - 8, y - 2, "c"), (x + w + 8, y - 2, "c"), (x + w + 8, y + 26, "c"), (x - 8, y + 26, "c")]
    return shaded(plate, METAL, 4.5, shadow=0.2, light=0, var=0.3) + nail(x + 2, y + 12, 3.2) + nail(x + w - 2, y + 12, 3.2)


def shelf(x0, y0, x1, y1, t, posts):
    d = t
    board = [(x0, y0, "c"), (x1, y1, "c"), (x1, y1 + d, "c"), (x0, y0 + d, "c")]
    slope = (y1 - y0) / (x1 - x0)

    def at(x, dy):
        return (x, y0 + (x - x0) * slope + dy)
    inner = [f'<path d="{poly_d([at(x0, 0), at(x1, 0), at(x1, 9), at(x0, 9)])}" fill="{WOOD[2]}" opacity="0.8"/>',
             brush([at(x0 + 4, 9), at(x1 - 4, 9)], 2.5, WOOD[1], (0.05, 0.05), opacity=0.7)]
    rng = random.Random(int(x0 * 7 + y0))
    x = x0 + 30
    while x < x1 - 80:
        ln = rng.uniform(50, 120)
        dy = rng.uniform(14, d - 6)
        inner.append(brush([at(x, dy), at(x + ln * 0.5, dy - 1.5), at(x + ln, dy)], 2.8, GRAIN, (0.25, 0.25), opacity=0.85))
        x += ln + rng.uniform(30, 90)
    shadow = [at(x0 + 10, d), at(x1 - 6, d), at(x1 - 6, d + 16), at(x0 + 10, d + 16)]
    out = [f'<path d="{poly_d(shadow)}" fill="{INK}" opacity="0.13"/>',
           shaded(board, WOOD, 8, inner="\n".join(inner), shadow=0.0, light=0.0, var=0.5)]
    for nx in [x0 + 16, x1 - 16] + [px + pw / 2 for px, py, pw, ph in posts if x0 < px + pw / 2 < x1]:
        out.append(nail(*at(nx, d * 0.6)))
    return "\n".join(out)


def rock(cx, hw, h, ground):
    """A round, friendly grey boulder half sunk in the grass (a seesaw's pivot)."""
    pts = []
    for i in range(17):
        a = math.pi * i / 16
        # a little lumpy, flatter on top where the plank rests
        k = 1.0 + 0.04 * math.sin(i * 1.7)
        pts.append((cx - math.cos(a) * hw * k, ground + 4 - math.sin(a) ** 0.8 * (h + 4)))
    pts = rounded(pts, 6)
    inner = [brush([(cx - hw * 0.45, ground - h * 0.35), (cx - hw * 0.2, ground - h * 0.5), (cx + hw * 0.05, ground - h * 0.42)],
                   2.8, STONE[1], (0.2, 0.2), opacity=0.8),
             brush([(cx + hw * 0.3, ground - h * 0.2), (cx + hw * 0.5, ground - h * 0.3)], 2.4, STONE[1], (0.2, 0.2), opacity=0.7),
             fill(ellipse_pts(cx - hw * 0.5, ground - h * 0.15, 6, 4), STONE[1], 0.6),
             fill(ellipse_pts(cx + hw * 0.15, ground - h * 0.6, 4, 3), STONE[1], 0.5)]
    return (contact_shadow(cx + 6, ground + 4, hw * 1.15, 10, 0.3)
            + shaded(pts, STONE, 8, shadow=0.24, light=0.14, inner="".join(inner), var=0.35))


def peg(post_x, y, tip_x):
    """A round wooden arm sticking out of a post, with a knob at its tip (a bumper hangs there)."""
    x0, x1 = (post_x, tip_x) if tip_x > post_x else (tip_x, post_x)
    arm = [(x0, y - 9, "c"), (x1, y - 9, "c"), (x1, y + 9, "c"), (x0, y + 9, "c")]
    out = [shaded(arm, WOOD, 6, shadow=0.2, light=0, var=0.3,
                  inner=brush([(x0 + 10, y - 2), (x1 - 10, y - 3)], 2.4, GRAIN, (0.2, 0.2), opacity=0.7))]
    out.append(shaded(ellipse_pts(tip_x, y, 16, 16, 12), WOOD, 6, shadow=0.2, light=0.15, var=0.3))
    out.append(nail(post_x + (13 if tip_x > post_x else -13), y))
    return "".join(out)


TRAY_WOOD = ("#6e4424", "#52301a", "#8a5a33")


def tray(x, y, w, h):
    """An open wooden toolbox: back wall inside, a lower front board with nails."""
    back = [(x, y, "c"), (x + w, y, "c"), (x + w, y + h, "c"), (x, y + h, "c")]
    front_top = y + h * 0.58
    front = [(x - 6, front_top, "c"), (x + w + 6, front_top, "c"), (x + w + 6, y + h + 4, "c"), (x - 6, y + h + 4, "c")]
    inner_back = [f'<rect x="{x}" y="{y}" width="{w}" height="{h * 0.25}" fill="{INK}" opacity="0.12"/>',
                  brush([(x + 30, y + 30), (x + w * 0.4, y + 28)], 2.5, "#2e1a0c", (0.2, 0.2), opacity=0.7),
                  brush([(x + w * 0.55, y + 52), (x + w - 30, y + 50)], 2.5, "#2e1a0c", (0.2, 0.2), opacity=0.7)]
    inner_front = [fill([(x - 6, front_top), (x + w + 6, front_top), (x + w + 6, front_top + 8), (x - 6, front_top + 8)], TRAY_WOOD[2], 0.8),
                   brush([(x + 40, front_top + 26), (x + w * 0.35, front_top + 24)], 2.8, GRAIN, (0.2, 0.2)),
                   brush([(x + w * 0.5, front_top + 34), (x + w - 50, front_top + 32)], 2.8, GRAIN, (0.2, 0.2))]
    out = [contact_shadow(x + w / 2 + 6, y + h + 6, w * 0.6, 14, 0.3),
           # dark walnut (2026-12-15, Bob): the light pieces stand out, and an empty tray reads as empty
           shaded(back, ("#4a2c17", "#3a2111", "#5c3a20"), 9, inner="\n".join(inner_back), shadow=0.0, light=0, var=0.4),
           shaded(front, TRAY_WOOD, 9, inner="\n".join(inner_front), shadow=0.12, light=0, var=0.4)]
    for nx in (x + 12, x + w - 12):
        out.append(nail(nx, front_top + 26))
    return "\n".join(out)


def scenery_svg(sc, ground, rng, keep):
    """Sky, sun, clouds, hills, tree line and meadow: everything but the wood and the tray."""
    out = [sky(ground), sun()]
    for c in sc["clouds"]:
        out.append(cloud(*c))
    for (cx, cy), r in sc["far"]:
        out.append(hill(cx, cy, r, (HILLS[2], HILLS[0], "#e3efd0"), 0.9, 0.2))
    for (cx, cy), r in sc["hills"]:
        out.append(hill(cx, cy, r, HILLS, 1.0, 0.35, rng))
    out.append(tree_line(rng, ground))
    out.append(meadow(ground, rng, keep))
    return out


# The levels made from data files (the level maker) share a few backdrops: the
# meadow and the toolbox, with no wood. The game draws their shelves and posts itself.
BACKDROPS = 4
DATA_TRAY = (40, 1060, 790, 126)
DATA_GO = (1790, 1090)


def backdrop_svg(k):
    reset_ids()
    ground = 1040.0
    tx, ty, tw, th = DATA_TRAY
    keep = [(tx - 10, tx + tw + 10), (DATA_GO[0] - 120, DATA_GO[0] + 120)]
    out = scenery_svg(_scenery(1000 + k), ground, random.Random(1000 + k * 101), keep)
    out.append(tray(tx, ty, tw, th))
    return svg("\n".join(out), (0, 0, W, H))


def level_svg(level):
    reset_ids()
    g = geometry(level)
    sc = SCENERY[level]
    ground = g["ground_y"]
    rng = random.Random(level * 101)
    tx, ty, tw, th = g["tray"]
    keep = [(tx - 10, tx + tw + 10), (g["go"][0] - 120, g["go"][0] + 120)]
    out = scenery_svg(sc, ground, rng, keep)
    for px, py, pw, ph in g["posts"]:
        out.append(post(px, py, pw, ph, ground))
    for s in g["shelves"]:
        out.append(shelf(*s, g["posts"]))
    for peg_x, peg_y, tip_x in g.get("pegs", []):
        out.append(peg(peg_x, peg_y, tip_x))
    for cx, hw, h in g.get("rocks", []):
        out.append(rock(cx, hw, h, ground))
    for px, py, pw, ph in g["posts"]:
        # the plate sits where the post goes under the board
        for x0, y0, x1, y1, t in g["shelves"]:
            if x0 <= px + pw / 2 <= x1:
                top = y0 + (px + pw / 2 - x0) * (y1 - y0) / (x1 - x0) + t
                if abs(top - py) < 40:
                    out.append(bracket(px, top - 2, pw))
    out.append(tray(tx, ty, tw, th))
    return svg("\n".join(out), (0, 0, W, H))


def title_svg():
    """The title screen: the same meadow with no shelves, posts or tray."""
    reset_ids()
    ground = 1040
    rng = random.Random(7)
    out = [sky(ground), sun()]
    for c in [(250, 150, 0.9), (1560, 300, 0.8), (1150, 90, 0.6)]:
        out.append(cloud(*c))
    for (cx, cy), r in [((350, 1110), 480), ((1550, 1130), 500)]:
        out.append(hill(cx, cy, r, (HILLS[2], HILLS[0], "#e3efd0"), 0.9, 0.2))
    for (cx, cy), r in [((-40, 1220), 400), ((960, 1300), 460), ((1980, 1230), 400)]:
        out.append(hill(cx, cy, r, HILLS, 1.0, 0.35, rng))
    out.append(tree_line(rng, ground))
    out.append(meadow(ground, rng, []))
    return svg("\n".join(out), (0, 0, W, H))


def files():
    import os
    only = os.environ.get("BG_LEVELS")   # e.g. BG_LEVELS=7,8 bakes just those
    wanted = [int(x) for x in only.split(",")] if only else list(SCENERY)
    out = {f"bg/level-{n:02d}.svg": level_svg(n) for n in SCENERY if n in wanted}
    out["bg/title.svg"] = title_svg()
    for k in range(1, BACKDROPS + 1):
        out[f"bg/backdrop-{k}.svg"] = backdrop_svg(k)
    return out
