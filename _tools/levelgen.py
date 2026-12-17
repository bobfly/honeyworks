"""The level maker: makes new beginner levels as data files and keeps only the ones that
play right. Each level comes from a seed, so the same seed always gives the same level.

    python3 -I _tools/levelgen.py 100            # make 100 checked levels (dice-0001 ...)
    python3 -I _tools/levelgen.py 5 --start 300  # seeds from 300

Steps for each seed (see the "Making new levels with one button" doc):
  1. recipe   pick an ending and 1 to 3 moves that fit together
  2. layout   place shelves, posts, Pip, the ball, the pot and Moss; where a piece must
              catch the falling ball, a probe run (no pieces) shows where the ball lands
  3. tidy     posts under shelves, tray places for the pieces, a backdrop
  4. play     the real game, no screen: it must win with every piece in, and must not
              win with any one piece left out
  5. score    throw away dull or crowded levels
Kept levels are written to game/levels/data/dice-NNNN.json; tried ones are thrown away.
"""
import json, math, pathlib, random, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parents[1]
DATA = ROOT / "game" / "levels" / "data"
GROUND = 1040.0
TUNED_G = 1400.0          # the gravity the throws are written for (LevelBase.fast scales them)
PLANK_HALF = 196.0        # half the plank's length
TRAY = [40, 1060, 790, 126]
TRAY_X = {1: [300], 2: [250, 640], 3: [200, 450, 700]}
WORKERS = 6


# ---------- running the game ----------

def godot(mode, timeout=240):
    try:
        r = subprocess.run(["godot", "--headless", "--path", str(ROOT / "game"), "--fixed-fps", "60", "--",
                            f"--autotest={mode}"], capture_output=True, text=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        return ""   # a run that hangs counts as a failed one
    return r.stdout


def write(name, level):
    (DATA / f"{name}.json").write_text(json.dumps(level, indent=1))


def probe(name, level, probe_with=()):
    """The ball's path with only the `probe_with` pieces in: [(x, y), ...] per physics step."""
    test = dict(level, probe_with=list(probe_with))
    write(name, test)
    out = godot(f"data:{name}:probe")
    return [tuple(map(float, l.split()[1:3])) for l in out.splitlines() if l.startswith("PATH ")]


def crossing(path, y, after_x=-1e9):
    """Where the falling ball first passes height y (moving down), right of after_x."""
    for (x0, y0), (x1, y1) in zip(path, path[1:]):
        if y0 < y <= y1 and x1 > after_x:
            return x0 + (x1 - x0) * (y - y0) / (y1 - y0)
    return None


def play_check(name, level):
    """True when it wins with every piece, and loses with any one needed piece left out."""
    write(name, level)
    needed = [p for p in level["pieces"] if p.get("need", True)]
    modes = [f"data:{name}:solve"] + [f"data:{name}:miss{i}" for i in range(len(needed))]
    for m in modes:   # stop at the first failure (most levels that fail, fail the win)
        if f"AUTOTEST PASS mode={m}" not in godot(m):
            return False, m
    return True, ""


# ---------- geometry helpers ----------

def top_at(shelf, x):
    x0, y0, x1, y1 = shelf
    return y0 + (x - x0) * (y1 - y0) / (x1 - x0)


def post_under(shelf, x, w=26):
    y = top_at(shelf, x + w / 2) + 28
    return [round(x), round(y), w, round(GROUND - y)]


def r(v):
    return [round(v[0], 1), round(v[1], 1)]


def pot_push(pot, moss):
    """The push that tips the pot off its shelf into Moss's paws (in tuned gravity)."""
    tx, ty = moss[0] + (-10 if moss[0] > pot[0] else 10), GROUND - 260
    dy = ty - pot[1]
    vy = -200.0 if dy > -10 else -math.sqrt(2 * TUNED_G * (-dy + 60))
    t = (-vy + math.sqrt(vy * vy + 2 * TUNED_G * dy)) / TUNED_G
    return [round((tx - pot[0]) / t), vy]


# ---------- the parts every level has ----------

def start(rng, x_end, y0, slope, shot):
    """Pip's shelf at the top left: Pip, his ball, his shot."""
    shelf = [60, y0, x_end, round(y0 + (x_end - 60) * slope, 1)]
    return {
        "shelf": shelf,
        "post": post_under(shelf, 90),
        "pip": {"at": [270, round(top_at(shelf, 270) + 6.5, 1)], "shot": [shot, -20], "squash": [0.85, 1.12]},
        "ball": [440, round(top_at(shelf, 440) - 46, 1)],
    }


def pot_shelf(x0, y0, x1, slope=0.04):
    shelf = [round(x0), round(y0, 1), round(x1), round(y0 + (x1 - x0) * slope, 1)]
    pot_x = x1 - 50
    pot = [round(pot_x), round(top_at(shelf, pot_x) - 48, 1)]
    return shelf, pot


def moss_at(x):
    return [round(x), GROUND + 6]


def catch(moss):
    return [moss[0] + 15, GROUND - 240, 380, 480]


def base(rng, st, shelves, posts, moss):
    return {
        "background": f"backdrop-{rng.randint(1, 4)}",
        "tray": TRAY,
        "run_limit": 12,
        "posts": [st["post"]] + posts,
        "shelves": [st["shelf"]] + shelves,
        "pip": st["pip"],
        "moss": moss,
        "ball": st["ball"],
        "catch": catch(moss),
    }


def with_tray(pieces):
    for p, x in zip(pieces, TRAY_X[len(pieces)]):
        p["tray"] = [x, 1122]
    return pieces


# ---------- recipes ----------

def bridge(rng, name):
    """Planks across one or two gaps, then the ball rolls into the pot."""
    n = rng.choice([1, 1, 2])
    xs = rng.randint(520, 620)
    st = start(rng, xs, rng.randint(330, 640), rng.uniform(0.05, 0.09), rng.choice([700, 760, 820]))
    shelves, posts, pieces = [], [], []
    x, y = xs, st["shelf"][3]
    for i in range(n):
        gap = rng.randint(220, 320)
        pieces.append({"kind": "plank", "goal": [round(x + gap / 2), round(y + 23, 1)]})
        x2 = x + gap
        drop = rng.randint(30, 65)
        y2 = y + drop
        if i < n - 1:   # a short middle shelf, then another gap
            mid = [round(x2), round(y2, 1), round(x2 + rng.randint(200, 300)), round(y2 + 6, 1)]
            shelves.append(mid)
            posts.append(post_under(mid, (mid[0] + mid[2]) / 2 - 13))
            x, y = mid[2], mid[3]
        else:
            moss = moss_at(rng.randint(1580, 1740))
            end = moss[0] - rng.randint(220, 280)
            if end - x2 < 200:
                return None
            shelf, pot = pot_shelf(x2, y2, end)
            shelves.append(shelf)
            posts.append(post_under(shelf, x2 + 40))
    level = base(rng, st, shelves, posts, moss)
    level["pot"] = pot
    level["pieces"] = with_tray(pieces)
    level["ending"] = {"kind": "knock", "push": pot_push(pot, moss)}
    level["recipe"] = "bridge"
    return level


def spring_up(rng, name):
    """The ball drops off Pip's shelf onto the springboard, which throws it up onto a
    high shelf with the pot. Sometimes a plank first, across a gap in Pip's shelf."""
    xs = rng.randint(480, 600)
    st = start(rng, xs, rng.randint(380, 560), rng.uniform(0.05, 0.09), rng.choice([430, 520, 600]))
    shelves, posts, pieces = [], [], []
    probe_with = []
    if rng.random() < 0.4:   # plank, then a short shelf, then the drop
        gap = rng.randint(220, 300)
        y = st["shelf"][3]
        pieces.append({"kind": "plank", "goal": [round(xs + gap / 2), round(y + 23, 1)]})
        mid = [round(xs + gap), round(y + 45, 1), round(xs + gap + rng.randint(160, 220)), round(y + 49, 1)]
        shelves.append(mid)
        posts.append(post_under(mid, (mid[0] + mid[2]) / 2 - 13))
        probe_with = [0]
        edge = mid[2]
    else:
        edge = xs
    moss = moss_at(rng.randint(1620, 1740))
    hy = rng.randint(250, 400)
    level = base(rng, st, shelves, list(posts), moss)
    level["pieces"] = pieces
    level["pot"] = [1500, 300]
    level["ending"] = {"kind": "knock"}
    # where the ball lands with no springboard (nothing else in its way yet)
    path = probe(name, dict(level, pieces=with_tray(list(pieces)) if pieces else []), probe_with)
    land = crossing(path, GROUND - 85 - 126, edge)
    if land is None or land < edge + 30:
        return None
    # the high shelf starts a little to the right of the springboard (as in level 02)
    hx0 = land + rng.randint(140, 220)
    right = moss[0] - rng.randint(40, 90)
    if right - hx0 < 240:
        return None
    shelf, pot = pot_shelf(hx0, hy, right, 0.1)
    shelves.append(shelf)
    posts.append(post_under(shelf, (shelf[0] + shelf[2]) / 2 - 13))
    level = base(rng, st, shelves, posts, moss)
    level["pot"] = pot
    level["ending"] = {"kind": "knock", "push": pot_push(pot, moss)}
    pieces.append({"kind": "springboard", "goal": [round(land), GROUND - 85],
                   "apex": [hx0 + 42, hy - 206]})
    level["pieces"] = with_tray(pieces)
    level["recipe"] = "spring_up" + ("+plank" if probe_with else "")
    return level


def spring_bumper(rng, name):
    """The springboard throws the ball straight up to a bumper on a peg, which knocks it
    over to the pot's high shelf."""
    xs = rng.randint(500, 600)
    st = start(rng, xs, rng.randint(330, 450), rng.uniform(0.05, 0.08), rng.choice([300, 340, 380, 430]))
    moss = moss_at(rng.randint(1620, 1740))
    hy = rng.randint(280, 380)
    hx0 = rng.randint(1280, 1380)
    shelf, pot = pot_shelf(hx0, hy, moss[0] - rng.randint(40, 90), 0.1)
    level = base(rng, st, [shelf], [post_under(shelf, (shelf[0] + shelf[2]) / 2 - 13)], moss)
    level["pot"] = pot
    level["pieces"] = []
    level["ending"] = {"kind": "knock", "push": pot_push(pot, moss)}
    path = probe(name, level)
    land = crossing(path, GROUND - 85 - 126, xs)
    if land is None or land < xs + 60 or land > xs + 260:
        return None, f"landed at {land}"
    by = rng.randint(180, 240)
    bx = land - 30
    peg_post = min(bx - 150, xs - 30)
    if bx - peg_post < 120:
        return None, f"peg post {peg_post} vs shelf end {xs}"
    level["posts"].append([round(peg_post), by - 24, 26, round(GROUND - by + 24)])
    level["pegs"] = [[round(peg_post + 13), by, round(bx)]]
    level["pieces"] = with_tray([
        {"kind": "springboard", "goal": [round(land), GROUND - 85], "apex": [round(land - 15), by - 140],
         "fallback": [[round(land - 2), 420], [round(land), 640]]},
        {"kind": "bumper", "goal": [round(bx), by], "apex": [hx0 - rng.randint(220, 280), rng.randint(100, 140)]},
    ])
    level["recipe"] = "spring_bumper"
    return level


def fan_cart(rng, name):
    """The ball drops onto the paddle fan; its wind sails the cart with the pot to Moss."""
    xs = rng.randint(480, 600)
    st = start(rng, xs, rng.randint(380, 640), rng.uniform(0.05, 0.09), rng.choice([380, 430, 500]))
    moss = moss_at(rng.randint(1640, 1770))
    right = moss[0] - rng.randint(70, 160)
    travel = rng.randint(90, 260)
    end = right - 222
    cstart = end - travel
    left = cstart - rng.randint(150, 170)
    cshelf = [round(left), 880, round(right), 880]
    level = base(rng, st, [cshelf], [[round(left + 40), 905, 26, 135], [round(right - 60), 905, 26, 135]], moss)
    level["ending"] = {"kind": "cart", "start": [round(cstart), 821], "end": [round(end), 821],
                       "paws": [moss[0], GROUND - 280]}
    level["pieces"] = []
    path = probe(name, level)
    land = crossing(path, GROUND - 136 + 60 - 60, xs)
    if land is None or land < xs + 40 or land > left - 250:
        return None
    level["pieces"] = with_tray([{"kind": "fan", "goal": [round(land), GROUND - 136]}])
    level["recipe"] = "fan_cart"
    return level


def zigzag(rng, name):
    """Pip at the top right shoots the ball AWAY from Moss: it drops to a lower shelf,
    bonks off a stopper post, rolls back the other way and over a tilted plank to the pot."""
    dx, dy = rng.randint(-60, 60), rng.randint(-30, 150)
    moss = moss_at(rng.randint(1640, 1740))
    right = moss[0] - rng.randint(150, 200)
    top = [600 + dx, 320 + dy, 1460 + dx, 234 + dy]
    low_left = [350 + dx, 485 + dy, 800 + dx, 530 + dy]
    low_right = [1120 + dx, 562 + dy, right, round(562 + dy + (right - 1120 - dx) * 0.1, 1)]
    pot_x = right - 45
    pot = [pot_x, round(top_at(low_right, pot_x) - 48, 1)]
    level = {
        "background": f"backdrop-{rng.randint(1, 4)}", "tray": TRAY, "run_limit": 14,
        "posts": [post_under(low_left, 760 + dx), post_under(low_right, 1150 + dx), post_under(low_right, right - 160),
                  [640 + dx, 342 + dy, 26, 172], [1300 + dx, 255 + dy, 26, 325]],
        "shelves": [top, low_left, low_right],
        "stops": [{"rect": [318 + dx, 400 + dy, 32, 84], "back": [330, -60]}],
        "pip": {"at": [1380 + dx, 250 + dy], "facing_right": False, "shot": [rng.choice([-450, -480, -510]), -10],
                "squash": [0.85, 1.12]},
        "moss": moss, "ball": [1210 + dx, 215 + dy], "pot": pot, "catch": catch(moss),
        "pieces": with_tray([{"kind": "plank", "goal": [960 + dx, 564 + dy], "angle": 5.71}]),
        "ending": {"kind": "knock", "push": pot_push(pot, moss)},
        "recipe": "zigzag",
    }
    return level


def sling_back(rng, name):
    """Pip faces away from Moss: the ball rolls down a ramp to the slingshot, which flings
    it back over Pip onto the honey shelf (sometimes with a plank to lay across a gap)."""
    dx = rng.randint(-80, 60)
    moss = moss_at(rng.randint(1700, 1790))
    hy = rng.randint(260, 360)
    hx0 = rng.randint(980, 1100)
    pip_shelf = [820 + dx, 720, 1120 + dx, 720]
    ramp = [330, 1012, 820 + dx, 720]
    shelves = [pip_shelf, ramp]
    posts = [[186, round(GROUND - 34), 28, 34], [870 + dx, 740, 26, 300], [1090 + dx, 740, 26, 300]]
    pieces = [{"kind": "slingshot", "goal": [200, GROUND - 120], "apex": [hx0 - 200, hy - 220]}]
    if rng.random() < 0.5:
        hx0 = min(hx0, 1030)
        left = [hx0, hy, hx0 + 300, hy + 20]
        rx0 = hx0 + 620
        right_shelf = [rx0, hy + 41.3, moss[0] - 10, round(hy + 41.3 + (moss[0] - 10 - rx0) * 0.0667, 1)]
        if right_shelf[2] - rx0 < 150:
            return None
        shelves += [left, right_shelf]
        posts += [post_under(left, hx0 + 262), post_under(right_shelf, rx0 + 30)]
        pieces.append({"kind": "plank", "goal": [hx0 + 460, hy + 48.7], "angle": 3.815})
        pot_x = right_shelf[2] - 40
        pot = [pot_x, round(top_at(right_shelf, pot_x) - 48, 1)]
    else:
        shelf, pot = pot_shelf(hx0, hy, moss[0] - rng.randint(40, 90), 0.06)
        shelves.append(shelf)
        posts.append(post_under(shelf, (shelf[0] + shelf[2]) / 2))
    level = {
        "background": f"backdrop-{rng.randint(1, 4)}", "tray": TRAY, "run_limit": 14,
        "posts": posts, "shelves": shelves,
        "pip": {"at": [1030 + dx, 728], "facing_right": False, "shot": [-300, -10], "squash": [0.85, 1.12]},
        "moss": moss, "ball": [860 + dx, 676], "pot": pot, "catch": catch(moss),
        "pieces": with_tray(pieces),
        "ending": {"kind": "knock", "push": pot_push(pot, moss)},
        "recipe": "sling_back" + ("+plank" if len(pieces) > 1 else ""),
    }
    return level


def cart_for(fan_x, moss_x_max=1800):
    """A cart shelf a little right of the fan, and Moss just past its end."""
    left = fan_x + 110
    cstart = left + 150
    end = cstart + 90
    right = end + 222
    moss = moss_at(right + 75)
    if moss[0] > moss_x_max:
        return None
    shelf = [round(left), 880, round(right), 880]
    posts = [[round(left + 40), 905, 26, 135], [round(right - 60), 905, 26, 135]]
    ending = {"kind": "cart", "start": [round(cstart), 821], "end": [round(end), 821], "paws": [moss[0], GROUND - 280]}
    return shelf, posts, ending, moss


def hedge_fan(rng, name):
    """The springboard throws the ball over a hedge onto the fan; the wind sails the cart."""
    xs = rng.randint(400, 520)
    st = start(rng, xs, rng.randint(400, 560), rng.uniform(0.05, 0.09), rng.choice([300, 330, 380]))
    level = base(rng, st, [], [], moss_at(1790))
    level["pot"] = [1500, 300]
    level["pieces"] = []
    level["ending"] = {"kind": "knock"}
    land = crossing(probe(name, level), GROUND - 85 - 126, xs)
    if land is None or land < xs + 30 or land > 760:
        return None
    hedge_x = land + rng.randint(210, 260)
    spring = {"kind": "springboard", "goal": [round(land), GROUND - 85], "apex": [round(hedge_x - 40), rng.randint(330, 430)]}
    level["hedges"] = [{"at": [round(hedge_x), GROUND], "size": [200, rng.choice([340, 400])]}]
    level["pieces"] = with_tray([dict(spring)])
    fall = crossing(probe(name, level, [0]), GROUND - 136, hedge_x + 110)
    if fall is None:
        return None
    cart = cart_for(fall)
    if cart is None:
        return None
    shelf, posts, ending, moss = cart
    level = base(rng, st, [shelf], posts, moss)
    level["hedges"] = [{"at": [round(hedge_x), GROUND], "size": [200, 400]}]
    level["pieces"] = with_tray([spring, {"kind": "fan", "goal": [round(fall), GROUND - 136]}])
    level["ending"] = ending
    level["recipe"] = "hedge_fan"
    return level


def plank_fan(rng, name):
    """A plank across a gap, then the ball drops onto the fan; the wind sails the cart."""
    xs = rng.randint(480, 560)
    st = start(rng, xs, rng.randint(420, 600), rng.uniform(0.05, 0.08), rng.choice([420, 480, 540]))
    gap = rng.randint(220, 280)
    y = st["shelf"][3]
    mid = [round(xs + gap), round(y + 45, 1), round(xs + gap + rng.randint(160, 240)), round(y + 52, 1)]
    plank = {"kind": "plank", "goal": [round(xs + gap / 2), round(y + 23, 1)]}
    level = base(rng, st, [mid], [post_under(mid, (mid[0] + mid[2]) / 2 - 13)], moss_at(1790))
    level["pot"] = [1500, 300]
    level["ending"] = {"kind": "knock"}
    level["pieces"] = with_tray([dict(plank)])
    fall = crossing(probe(name, level, [0]), GROUND - 136, mid[2])
    if fall is None:
        return None
    cart = cart_for(fall)
    if cart is None:
        return None
    shelf, posts, ending, moss = cart
    level = base(rng, st, [mid, shelf], [post_under(mid, (mid[0] + mid[2]) / 2 - 13)] + posts, moss)
    level["pieces"] = with_tray([plank, {"kind": "fan", "goal": [round(fall), GROUND - 136]}])
    level["ending"] = ending
    level["recipe"] = "plank_fan"
    return level


# ---------- chains: a start, 0 to 2 middle steps, an ending ----------
# The ball always ends up rolling right along the "current" shelf; each step takes it
# from the end of that shelf to a new one. Where the ball falls, a probe run finds out.

WHY = []
FAR_POT = [2300, 100]   # where the pot waits during probes (off screen)
SPRING_Y = GROUND - 85
SPRING_HIT = GROUND - 85 - 126
FAN_HIT = GROUND - 136


def shelf_line(x0, y0, x1, slope):
    return [round(x0), round(y0, 1), round(x1), round(y0 + (x1 - x0) * slope, 1)]


def clashes(shelves, new, ignore=(), gap=130):
    """True when the new shelf sits on top of (or too close under) another one."""
    for i, o in enumerate(shelves):
        if i in ignore:
            continue
        lo, hi = max(o[0], new[0]), min(o[2], new[2])
        if hi - lo <= 0:
            continue
        for x in (lo, (lo + hi) / 2, hi):
            if abs(top_at(o, x) - top_at(new, x)) < gap:
                return True
    return False


def probe_chain(name, lv):
    test = dict(lv, pieces=with_tray([dict(p) for p in lv["pieces"]]) if lv["pieces"] else [])
    return probe(name, test, range(len(lv["pieces"])))


# -- starts: each returns (level, state); state = the shelf the ball is rolling along

def b_left(rng):
    """Pip on a shelf at the left, facing right."""
    x0 = rng.choice([60, 60, 100, 140])
    y0 = rng.randint(260, 640)
    xs = x0 + rng.randint(430, 480)
    shelf = shelf_line(x0, y0, xs, rng.uniform(0.04, 0.09))
    lv = {"shelves": [shelf], "pieces": [], "_minx": {0: x0 + 450},
          "pip": {"at": [x0 + 210, round(top_at(shelf, x0 + 210) + 6.5, 1)],
                  "shot": [rng.choice([300, 360, 430, 520, 640]), -20], "squash": [0.85, 1.12]},
          "ball": [x0 + 380, round(top_at(shelf, x0 + 380) - 46, 1)]}
    return lv, 0


def b_away(rng):
    """Pip faces away from Moss: the ball rolls left, drops to a lower shelf, bonks off
    a stopper post and comes back the other way."""
    tx0 = rng.randint(400, 480)
    tx1 = tx0 + rng.randint(380, 460)
    ty = rng.randint(240, 360)
    top = [tx0, ty + 50, tx1, ty]
    sx = tx0 - 250
    ly = ty + 50 + rng.randint(160, 220)
    low = shelf_line(sx, ly, tx1 + rng.randint(40, 100), 0.1)
    pip_x = tx1 - 80
    lv = {"shelves": [top, low], "pieces": [], "_minx": {1: tx0 + 150},
          "stops": [{"rect": [sx - 32, ly - 85, 32, 84], "back": [330, -60]}],
          "pip": {"at": [pip_x, round(top_at(top, pip_x) + 6.5, 1)], "facing_right": False,
                  "shot": [rng.choice([-450, -480, -510]), -10], "squash": [0.85, 1.12]},
          "ball": [pip_x - 170, round(top_at(top, pip_x - 170) - 46, 1)]}
    return lv, 1


def b_sling(rng):
    """Pip faces away from Moss: the ball rolls down a ramp to the slingshot, which flings
    it back over Pip onto a high shelf."""
    dx = rng.randint(-80, 40)
    hx0 = rng.randint(960, 1040)
    hy = rng.randint(260, 360)
    high = shelf_line(hx0, hy, hx0 + rng.randint(180, 260), rng.uniform(0.04, 0.08))
    lv = {"shelves": [[820 + dx, 720, 1120 + dx, 720], [330, 1012, 820 + dx, 720], high],
          "pieces": [{"kind": "slingshot", "goal": [200, GROUND - 120], "apex": [hx0 - 200, hy - 220]}],
          "pip": {"at": [1030 + dx, 728], "facing_right": False, "shot": [-300, -10], "squash": [0.85, 1.12]},
          "ball": [860 + dx, 676], "_posts": [[186, round(GROUND - 34), 28, 34]], "_minx": {2: hx0 + 150}}
    return lv, 2


def b_pipe(rng):
    """Pip faces away from Moss: his ball rolls to the end of the shelf, where the pipe
    swallows it and pops it out underneath, rolling the other way along a lower shelf."""
    tx0 = rng.randint(450, 520)   # the pipe sticks out ~300 to the left: keep it on screen
    tx1 = tx0 + rng.randint(380, 460)
    ty = rng.randint(260, 440)
    top = [tx0, ty, tx1, round(ty - rng.randint(0, 30), 1)]
    low = shelf_line(tx0 + 20, ty + 210, tx1 + rng.randint(20, 60), rng.uniform(0.03, 0.06))
    pip_x = tx1 - 110
    lv = {"shelves": [top, low], "_minx": {1: tx0 + 200},
          "pieces": [{"kind": "pipe", "goal": [tx0 - 141, ty + 62]}],
          "pip": {"at": [pip_x, round(top_at(top, pip_x) + 8, 1)], "facing_right": False,
                  "shot": [rng.choice([-300, -330, -380]), -10], "squash": [0.85, 1.12]},
          "ball": [pip_x - 140, round(top_at(top, pip_x - 140) - 44, 1)]}
    return lv, 1


BELT_A = math.radians(-21.77)


def s_belt(rng, name, lv, cur):
    """The ball drops into a dip: the belt, slanting up, carries it up onto the next shelf."""
    sh = lv["shelves"][cur]
    yb = sh[3] + rng.randint(220, 320)
    if yb > GROUND - 200:
        return None
    land = crossing(probe_chain(name, lv), yb, sh[2] - 20)
    if land is None or land < sh[2]:
        return None
    cx, cy = land + 82, yb + 34
    x0, y0 = cx + 175, cy - 65
    new = shelf_line(x0, y0, x0 + rng.randint(120, 200), rng.uniform(0.03, 0.07))
    if new[2] > 1550 or clashes(lv["shelves"], new, [cur]):
        return None
    lv["pieces"].append({"kind": "belt", "goal": [round(cx), round(cy)], "angle": -21.77})
    lv.setdefault("_minx", {})[len(lv["shelves"])] = x0 + 110
    lv.setdefault("_posts", []).append([round(cx - 13), round(cy + 40), 26, round(GROUND - cy - 40)])
    lv["shelves"].append(new)
    return len(lv["shelves"]) - 1


# -- middle steps: each returns the new current shelf's index, or None

def s_plank(rng, name, lv, cur):
    """A gap in the shelf: lay a plank across it."""
    sh = lv["shelves"][cur]
    x, y = sh[2], sh[3]
    gap = rng.randint(220, 290)
    new = shelf_line(x + gap, y + rng.randint(30, 60), x + gap + rng.randint(140, 220), rng.uniform(0.02, 0.06))
    if new[2] > 1550 or clashes(lv["shelves"], new, [cur]):
        return None
    lv["pieces"].append({"kind": "plank", "goal": [round(x + gap / 2), round(y + 23, 1)]})
    lv["shelves"].append(new)
    lv.setdefault("_minx", {})[len(lv["shelves"]) - 1] = x + gap + 80
    return len(lv["shelves"]) - 1


def s_drop(rng, name, lv, cur):
    """The ball rolls off the end and drops onto a lower shelf (nothing to place)."""
    sh = lv["shelves"][cur]
    ny = sh[3] + rng.randint(170, 280)
    if ny > GROUND - 220:
        return None
    land = crossing(probe_chain(name, lv), ny - 46, sh[2] - 20)
    if land is None or land < sh[2]:
        return None
    new = shelf_line(min(sh[2] - 10, land - 70), ny, land + rng.randint(140, 240), rng.uniform(0.03, 0.07))
    if new[2] > 1550 or clashes(lv["shelves"], new, [cur]):
        return None
    lv["shelves"].append(new)
    lv.setdefault("_minx", {})[len(lv["shelves"]) - 1] = land + 70
    return len(lv["shelves"]) - 1


def s_spring(rng, name, lv, cur):
    """The ball drops off the end onto the springboard, which throws it up to a high shelf."""
    sh = lv["shelves"][cur]
    land = crossing(probe_chain(name, lv), SPRING_HIT, sh[2])
    if land is None or land < sh[2] + 30 or land > 1200:
        return None
    hx0 = land + rng.randint(110, 170)
    hy = rng.randint(220, 460)
    new = shelf_line(hx0, hy, hx0 + rng.randint(120, 200), rng.uniform(0.05, 0.1))
    if new[2] > 1560 or clashes(lv["shelves"], new):
        return None
    lv["pieces"].append({"kind": "springboard", "goal": [round(land), SPRING_Y], "apex": [hx0 + 42, hy - 206]})
    lv["shelves"].append(new)
    lv.setdefault("_minx", {})[len(lv["shelves"]) - 1] = hx0 + 130
    return len(lv["shelves"]) - 1


def s_switch(rng, name, lv, cur):
    """Switchback: the ball drops onto a shelf below that slopes back the other way,
    knocks into a little post, rolls back under, and drops again onto a shelf that takes
    it on to the right (nothing to place: the way down is the fun)."""
    sh = lv["shelves"][cur]
    xa, ya = sh[2], sh[3]
    yb = ya + rng.randint(150, 175)
    land = crossing(probe_chain(name, lv), yb - 46, xa - 20)
    if land is None or land < xa:
        return WHY.append("switch1") or None
    bx1 = land + rng.randint(60, 100)
    L = max(rng.randint(320, 440), bx1 - xa + 140)
    if L > 600 or bx1 - L > xa - 120 or bx1 - L < 230:
        return WHY.append("switch2") or None
    b = [round(bx1 - L), round(yb + L * rng.uniform(0.06, 0.08), 1), round(bx1), round(yb, 1)]
    if clashes(lv["shelves"], b, [cur]):
        return WHY.append("switch3") or None
    lv["shelves"].append(b)
    lv.setdefault("walls", []).append([round(bx1 - 28), round(yb - 80), 28, 80])
    ib = len(lv["shelves"]) - 1
    yc = b[1] + rng.randint(150, 170)
    path = probe_chain(name, lv)
    landc = crossing(path, yc - 46)
    if landc is None or landc > b[0] + 20 or landc < 150:
        return WHY.append("switch4") or None
    cx0 = landc - rng.randint(80, 110)
    c = shelf_line(cx0, yc, bx1 + rng.randint(20, 80), rng.uniform(0.02, 0.04))
    if c[3] > GROUND - 160:
        return WHY.append(f"switch5 low {c}") or None
    if c[2] > 1520:
        return WHY.append(f"switch5 right {c}") or None
    if clashes(lv["shelves"], c, [ib]):
        return WHY.append(f"switch5 clash {c} {lv['shelves']}") or None
    lv["shelves"].append(c)
    lv["walls"].append([round(cx0), round(yc - 80), 28, 80])
    return len(lv["shelves"]) - 1


# -- endings: each fills in the pot, Moss and the ending, and returns True when it fits

def e_pot(rng, name, lv, cur):
    """The pot waits at the end of the shelf: the ball knocks it into Moss's paws."""
    sh = lv["shelves"][cur]
    slope = (sh[3] - sh[1]) / (sh[2] - sh[0])
    end = rng.randint(max(sh[0] + 240, sh[2] - 60), max(sh[0] + 240, sh[2] + 200))
    y_end = top_at(sh, end)
    gap = 220 if y_end > GROUND - 380 else 130 if y_end > GROUND - 520 else 60
    low = gap
    moss = moss_at(min(1790, max(1580, end + gap + rng.randint(0, 80))))
    if moss[0] - end < gap:
        return WHY.append(f"pot short {sh} end {end} moss {moss[0]} low {low}") and False
    sh[2], sh[3] = round(end), round(sh[1] + (end - sh[0]) * slope, 1)
    pot_x = end - 50
    pot = [round(pot_x), round(top_at(sh, pot_x) - 48, 1)]
    if pot[1] > GROUND - 200:
        return WHY.append(f"pot low {pot}") and False
    lv.update(moss=moss, pot=pot, ending={"kind": "knock", "push": pot_push(pot, moss)})
    return True


def e_fan(rng, name, lv, cur):
    """The ball drops onto the fan; its wind sails the cart with the pot to Moss."""
    sh = lv["shelves"][cur]
    fall = crossing(probe_chain(name, lv), FAN_HIT, sh[2])
    if fall is None or fall < sh[2] + 20:
        return False
    cart = cart_for(fall)
    if cart is None:
        return False
    cshelf, posts, ending, moss = cart
    if clashes(lv["shelves"], cshelf):
        return False
    lv["shelves"].append(cshelf)
    lv["_posts"] = lv.get("_posts", []) + posts
    lv["_fixed"] = lv.get("_fixed", []) + [len(lv["shelves"]) - 1]
    lv["pieces"].append({"kind": "fan", "goal": [round(fall), FAN_HIT]})
    lv.update(moss=moss, pot=[ending["start"][0], 780], ending=ending)
    return True


def e_bumper(rng, name, lv, cur):
    """The springboard throws the ball straight up to a bumper on a peg, which knocks it
    over to the pot's high shelf."""
    sh = lv["shelves"][cur]
    land = crossing(probe_chain(name, lv), SPRING_HIT, sh[2])
    if land is None or land < sh[2] + 60 or land > sh[2] + 280 or land > 1100:
        return False
    by = rng.randint(180, 240)
    if by > top_at(sh, sh[2]) - 130:
        return False
    bx = land - 30
    peg_post = min(bx - 150, sh[2] - 30)
    if bx - peg_post < 120:
        return False
    moss = moss_at(rng.randint(1620, 1790))
    hx0 = max(land + 260, rng.randint(1280, 1380))
    hy = rng.randint(280, 380)
    shelf, pot = pot_shelf(hx0, hy, moss[0] - rng.randint(40, 90), 0.1)
    if shelf[2] - shelf[0] < 240 or clashes(lv["shelves"], shelf):
        return False
    lv["shelves"].append(shelf)
    lv["_posts"] = lv.get("_posts", []) + [[round(peg_post), by - 24, 26, round(GROUND - by + 24)]]
    lv["pegs"] = [[round(peg_post + 13), by, round(bx)]]
    lv["pieces"] += [
        {"kind": "springboard", "goal": [round(land), SPRING_Y], "apex": [round(land - 15), by - 140],
         "fallback": [[round(land - 2), 420], [round(land), 640]]},
        {"kind": "bumper", "goal": [round(bx), by], "apex": [hx0 - rng.randint(220, 280), rng.randint(100, 140)]}]
    lv.update(moss=moss, pot=pot, ending={"kind": "knock", "push": pot_push(pot, moss)})
    return True


def e_blocks(rng, name, lv, cur):
    """A row of tall blocks: the ball bumps the first, they topple one by one, and the last
    one knocks the pot off the end to Moss. One or two blocks are missing."""
    sh = lv["shelves"][cur]
    xa, y = sh[2], round(sh[3], 1)
    n = min(rng.randint(4, 7), int((1750 - 330 - 65 - xa) // 105) + 1)
    if n < 3:
        return False
    first = xa + 65
    slots = [round(first + 105 * i) for i in range(n)]
    pot_x = slots[-1] + 190
    end = pot_x + 70
    moss = moss_at(end + rng.randint(70, 120))
    if moss[0] > 1750:
        return False
    room = 3 - len(lv["pieces"])
    k = min(rng.choice([1, 2, 2]), room, 1 if n < 5 else 2)
    if k < 1:
        return False
    gaps = sorted(rng.sample(range(1, n - 1), k))
    if k == 2 and gaps[1] - gaps[0] < 2:
        gaps[1] = min(n - 2, gaps[0] + 2)
        if gaps[1] - gaps[0] < 2:
            return False
    row = [xa, y, end, y]
    if clashes(lv["shelves"], row, [cur]):
        return False
    lv["shelves"].append(row)
    pot = [pot_x, round(y - 56, 1)]
    for g in gaps:
        lv["pieces"].append({"kind": "block", "goal": [slots[g], round(y - 78, 1)]})
    lv.update(moss=moss, pot=pot, ending={"kind": "blocks", "y": y, "slots": slots, "gaps": gaps,
                                          "push": pot_push(pot, moss)})
    return True


def gate_unit(rng, shelves):
    """The pot's own shelf near Moss, a gate in front of it: somewhere clear of the others."""
    dx = rng.randint(-40, 40)
    for dy in rng.sample(range(-200, 241, 20), 23):
        pot_shelf = [1180 + dx, 560 + dy, 1560 + dx, 600 + dy]
        if not clashes(shelves, pot_shelf, gap=200):
            return dx, dy, pot_shelf
    return None


def e_gate(rng, name, lv, cur):
    """A lever where the ball rolls along: it rolls past the knob, CLICK, a rope opens the
    gate in front of the pot (on its own shelf near Moss) and the pot slides out. The
    lever goes on a new shelf the ball drops onto, or on the current shelf made longer."""
    sh = lv["shelves"][cur]
    ny = sh[3] + rng.randint(150, 260)
    land = None
    if ny <= GROUND - 240 and sh[2] <= 1100:
        land = crossing(probe_chain(name, lv), ny - 46, sh[2] - 20)
    if land is not None and sh[2] <= land <= 1150:
        x0 = min(sh[2] - 10, land - 70)
        lever_shelf = shelf_line(x0, ny, land + rng.randint(330, 420), rng.uniform(0.03, 0.06))
        if clashes(lv["shelves"], lever_shelf, [cur]):
            WHY.append("gate: lever shelf clashes")
            return False
        lx = land + rng.randint(60, 120)
        lv["shelves"].append(lever_shelf)
    else:
        # the current shelf, made longer so the ball rolls a good way along it
        x0, y0, x1, y1 = sh
        nx = min(1650, x1 + rng.randint(200, 320))
        longer = [x0, y0, nx, round(y0 + (y1 - y0) * (nx - x0) / (x1 - x0), 1)]
        if nx - x1 < 150 or clashes(lv["shelves"], longer, [cur]):
            WHY.append("gate: no room to make the shelf longer")
            return False
        lv["shelves"][cur] = longer
        path = probe_chain(name, lv)
        rolling = [x for x, y in path if x0 + 40 <= x <= nx - 120 and abs(y - (top_at(longer, x) - 44)) < 10]
        if not rolling or max(rolling) - min(rolling) < 60:
            WHY.append("gate: ball not rolling on the shelf")
            return False
        lx = rng.uniform(min(rolling) + 30, max(rolling) - 20)
        lever_shelf = longer
    goal = [round(lx), round(top_at(lever_shelf, lx) - 30, 1)]
    unit = gate_unit(rng, lv["shelves"])
    if unit is None:
        WHY.append("gate: no room for the pot")
        return False
    dx, dy, pot_shelf = unit
    lv["shelves"].append(pot_shelf)
    lv["_fixed"] = lv.get("_fixed", []) + [len(lv["shelves"]) - 1]
    lv["_posts"] = lv.get("_posts", []) + [[1220 + dx, 585 + dy, 26, GROUND - 585 - dy],
                                           [1590 + dx, 400 + dy, 26, GROUND - 400 - dy]]
    lv["pegs"] = lv.get("pegs", []) + [[1603 + dx, 418 + dy, 1526 + dx]]
    lv["pieces"].append({"kind": "lever", "goal": goal})
    lv.update(moss=moss_at(1745 + dx), pot=[1446 + dx, 532 + dy],
              ending={"kind": "gate", "hinge": [1532 + dx, 430 + dy], "out": [300, -260]})
    return True


def e_lift(rng, name, lv, cur):
    """The ball drops off the shelf's end into the bucket hung on the pulley's hook: it
    sinks and lifts the honey bucket up to Moss's treehouse floor, where the pot tips out."""
    sh = lv["shelves"][cur]
    path = probe_chain(name, lv)
    off = rng.randint(400, 530)   # Moss this far right of the hook
    lo = max(480, round(sh[3]) + 150)
    for hy in rng.sample(range(lo, 721, 10), max(0, (721 - lo) // 10)):
        fx = crossing(path, hy - 70, sh[2])
        if fx is None or fx < sh[2] + 30 or fx + off > 1750:
            continue
        floor = [round(fx + 230), hy + 40, 1900, hy + 40]
        beam_x = fx + 230
        if clashes(lv["shelves"], floor):
            continue
        # nothing in the way of the beam post, the peg and the wheel
        if any(o[0] - 40 <= beam_x <= o[2] + 40 or (o[0] <= fx + 120 and o[2] >= fx - 60 and min(o[1], o[3]) < hy)
               for i, o in enumerate(lv["shelves"]) if i != cur) or sh[2] > fx - 60:
            continue
        lv["shelves"].append(floor)
        lv["_fixed"] = lv.get("_fixed", []) + [len(lv["shelves"]) - 1]
        lv["_posts"] = lv.get("_posts", []) + [[round(beam_x), 120, 26, GROUND - 120],
                                               [1860, hy + 65, 26, GROUND - hy - 65]]
        lv["pegs"] = lv.get("pegs", []) + [[round(beam_x + 13), 140, round(fx - 20)]]
        lv["pieces"].append({"kind": "bucket", "goal": [round(fx), hy]})
        moss = [round(fx + off + 80), hy + 46]
        lv.update(moss=moss, pot=[0, 0], _catch=[moss[0] - 20, hy - 124, 260, 320],
                  ending={"kind": "lift", "wheel": [round(fx + 80), 205], "high_y": hy, "tip": [round(480 * off / 530), -420]})
        return True
    WHY.append("lift: no place for the bucket")
    return False


def add_posts(lv):
    """A post under each shelf, standing on the ground, or on a shelf below when there
    is no clear way down."""
    shelves, posts = lv["shelves"], list(lv.pop("_posts", []))
    fixed = lv.pop("_fixed", [])
    for i, sh in enumerate(shelves):
        if i in fixed:
            continue
        if sh[2] - sh[0] > 560:
            groups = [[sh[0] + 20], [sh[2] - 60]]
        else:
            groups = [[sh[2] - 60, (sh[0] + sh[2]) / 2 - 13, sh[0] + 20]]
        for options in groups:
            best = None
            for px in options:
                top = top_at(sh, px + 13) + 28
                below = [top_at(o, px + 13) for o in shelves
                         if o is not sh and o[0] <= px + 13 <= o[2] and top_at(o, px + 13) > top]
                if not below:
                    best = [round(px), round(top), 26, round(GROUND - top)]
                    break
                if best is None:
                    best = [round(px), round(top), 26, round(min(below) - top)]
            posts.append(best)
    lv["posts"] = posts


STARTS = [(b_left, 5), (b_away, 2), (b_sling, 2), (b_pipe, 3)]
MIDDLES = [s_plank, s_drop, s_spring, s_switch, s_belt]
ENDINGS = [(e_pot, 4), (e_fan, 3), (e_bumper, 2), (e_blocks, 4), (e_gate, 5), (e_lift, 5)]


def fits(fn, lv, cur):
    """Whether a step or ending has room after the current shelf (pulling its end in if
    it can be shorter)."""
    sh = lv["shelves"][cur]
    x, y = shortest(lv, cur), sh[3]
    return x <= XMAX[fn] and {s_switch: y <= 500 and sh[2] >= 420, s_plank: True, s_drop: y <= GROUND - 420,
                              s_spring: True, e_pot: True, e_fan: True, e_bumper: y >= 330,
                              s_belt: y <= GROUND - 440, e_blocks: True, e_gate: True,
                              e_lift: y <= 570}[fn]


def shortest(lv, cur):
    """How far left the current shelf's end could be pulled in (its own x end if it can't)."""
    return min(lv["shelves"][cur][2], lv.get("_minx", {}).get(cur, 1e9))


def shorten(rng, lv, cur, limit):
    """Pull the current shelf's end in to at most `limit` (along its own slope)."""
    x0, y0, x1, y1 = lv["shelves"][cur]
    if x1 <= limit:
        return
    nx = rng.uniform(shortest(lv, cur), limit)
    lv["shelves"][cur] = [x0, y0, round(nx), round(y0 + (y1 - y0) * (nx - x0) / (x1 - x0), 1)]


XMAX = {s_switch: 1250, s_plank: 1100, s_drop: 1150, s_spring: 1000, e_pot: 1500, e_fan: 1050,
        e_bumper: 900, s_belt: 1100, e_blocks: 1140, e_gate: 1500, e_lift: 1250}
ENDING_PIECES = {e_pot: 0, e_fan: 1, e_bumper: 2, e_blocks: 1, e_gate: 1, e_lift: 1}


## The sets of pieces Bob's 60 hand-made levels use: a made level never uses the same
## set (so it is never one of those levels again, only new mixes).
PART_KIND = {"plank": "plank", "pip-tail-spring": "springboard", "honey-bumper": "bumper",
             "slingshot": "slingshot", "paddle-fan": "fan", "block": "block", "pipe": "pipe",
             "belt": "belt", "bucket": "bucket", "lever": "lever"}


def hand_sets():
    import re
    sets = set()
    for f in sorted((ROOT / "game" / "scripts").glob("level_[0-9][0-9].gd")):
        sets.add(frozenset(PART_KIND[k] for k in re.findall(r"parts/([a-z-]+)\.tscn", f.read_text())))
    return sets


HAND_SETS = hand_sets()
STEP_KIND = {s_plank: "plank", s_spring: "springboard", s_belt: "belt"}
ENDING_KINDS = {e_pot: set(), e_fan: {"fan"}, e_bumper: {"springboard", "bumper"}, e_blocks: {"block"},
                e_gate: {"lever"}, e_lift: {"bucket"}}


def kinds_of(lv):
    return {p["kind"] for p in lv["pieces"]}


def chain(rng, name):
    start_fn = rng.choices([f for f, _ in STARTS], [w for _, w in STARTS])[0]
    lv, cur = start_fn(rng)
    lv["pot"], lv["moss"], lv["ending"] = FAR_POT, moss_at(1790), {"kind": "knock"}
    lv["catch"] = catch(lv["moss"])
    lv.update(background=f"backdrop-{rng.randint(1, 4)}", tray=TRAY, run_limit=16)
    end_fn = rng.choices([f for f, _ in ENDINGS], [w for _, w in ENDINGS])[0]
    want = rng.choices([1, 2], [2, 3] if end_fn is e_gate else [3, 2])[0]
    if end_fn is e_lift and lv["pieces"]:
        want = rng.choices([0, 1], [3, 1])[0]   # the lift needs room: straight to it
    need = 2 - len(kinds_of(lv) | ENDING_KINDS[end_fn])
    want = max(want, need)
    steps = []
    def mix_bad():
        h = kinds_of(lv) | ENDING_KINDS[end_fn]
        return len(h) < 2 or frozenset(h) in HAND_SETS
    while len(steps) < want or (mix_bad() and len(steps) < 2):
        want = max(want, len(steps) + 1)
        room = 3 - ENDING_PIECES[end_fn] - len(lv["pieces"])
        have = kinds_of(lv) | ENDING_KINDS[end_fn]
        choices = [m for m in MIDDLES if fits(m, lv, cur) and (m in (s_drop, s_switch) or room > 0)]
        bad_mix = len(have) < 2 or frozenset(have) in HAND_SETS
        if want - len(steps) <= max(2 - len(have), 1 if bad_mix else 0):
            # the step left must bring a new kind of piece: a mix, never a hand-made level
            choices = [m for m in choices if STEP_KIND.get(m) and STEP_KIND[m] not in have]
        if not choices:
            if len(kinds_of(lv) | ENDING_KINDS[end_fn]) < 2:
                return None, "no room for a second kind of piece"
            break
        # steps that bring a new kind of piece come up more often; the plank (short and
        # level) best comes last, when there is less room left
        weights = [(4 if STEP_KIND.get(m) and STEP_KIND[m] not in have else 1) * (1 if m is s_plank else 2)
                   for m in choices]
        step = rng.choices(choices, weights)[0]
        shorten(rng, lv, cur, XMAX[step])
        nxt = step(rng, name, lv, cur)
        if nxt is None:
            return None, f"{step.__name__} did not fit"
        cur = nxt
        steps.append(step)
    def ok_mix(e):
        m = frozenset(kinds_of(lv) | ENDING_KINDS[e])
        return len(m) >= 2 and m not in HAND_SETS
    if not (fits(end_fn, lv, cur) and ok_mix(end_fn)):
        # another ending that has room and still makes a new mix
        others = [e for e, _ in ENDINGS if fits(e, lv, cur) and ok_mix(e)]
        if not others:
            return None, "same pieces as a hand-made level: " + "+".join(sorted(kinds_of(lv))) + \
                f" ({start_fn.__name__} {[x.__name__ for x in steps]} {end_fn.__name__} end {lv['shelves'][cur][2:]})"
        end_fn = rng.choice(others)
    shorten(rng, lv, cur, XMAX[end_fn])
    if not end_fn(rng, name, lv, cur):
        return None, f"{end_fn.__name__} did not fit"
    if not 1 <= len(lv["pieces"]) <= 3:
        return None, f"{len(lv['pieces'])} pieces"
    lv["catch"] = lv.pop("_catch", None) or catch(lv["moss"])
    keep_moss_on_screen(lv)
    add_posts(lv)
    lv.pop("_minx", None)
    lv["pieces"] = with_tray(lv["pieces"])
    lv["recipe"] = "-".join([start_fn.__name__[2:]] + [s.__name__[2:] for s in steps] + [end_fn.__name__[2:]])
    if end_fn not in (e_fan, e_blocks, e_gate, e_lift) and start_fn is not b_sling and rng.random() < 0.45:
        mirror(lv)
    return lv


W = 1920


def mirror(lv):
    """The same level flipped left to right: Pip on the right, Moss on the left."""
    mx = lambda x: round(W - x, 1)
    lv["shelves"] = [[mx(s[2]), s[3], mx(s[0]), s[1]] for s in lv["shelves"]]
    lv["posts"] = [[mx(p[0] + p[2]), p[1], p[2], p[3]] for p in lv["posts"]]
    lv["walls"] = [[mx(p[0] + p[2]), p[1], p[2], p[3]] for p in lv.get("walls", [])]
    lv["stops"] = [{"rect": [mx(t["rect"][0] + t["rect"][2])] + t["rect"][1:], "back": [-t["back"][0], t["back"][1]]}
                   for t in lv.get("stops", [])]
    lv["pegs"] = [[mx(g[0]), g[1], mx(g[2])] for g in lv.get("pegs", [])]
    pip = lv["pip"]
    pip["at"][0] = mx(pip["at"][0])
    pip["shot"][0] = -pip["shot"][0]
    pip["facing_right"] = not pip.get("facing_right", True)
    for k in ("ball", "pot", "moss"):
        lv[k][0] = mx(lv[k][0])
    lv["catch"][0] = mx(lv["catch"][0])
    for p in lv["pieces"]:
        p["goal"][0] = mx(p["goal"][0])
        if "apex" in p:
            p["apex"][0] = mx(p["apex"][0])
        if "fallback" in p:
            p["fallback"] = [[mx(f[0]), f[1]] for f in p["fallback"]]
        if "angle" in p:
            p["angle"] = -p["angle"]
        if p["kind"] == "pipe":
            p["mirror"] = not p.get("mirror", False)
        if p["kind"] == "belt":
            p["facing"] = -p.get("facing", 1)
    keep_moss_on_screen(lv)
    for k in ("walls", "stops", "pegs"):
        if not lv[k]:
            del lv[k]
    lv["recipe"] = "mirror-" + lv["recipe"]
    return lv


def keep_moss_on_screen(lv):
    """Moss stands fully on the screen (170 from either edge); the pot's push follows him."""
    x = min(max(lv["moss"][0], 170), W - 170)
    lv["catch"][0] += x - lv["moss"][0]
    lv["moss"][0] = x
    if lv["ending"].get("push"):
        lv["ending"]["push"] = pot_push(lv["pot"], lv["moss"])
    return lv


RECIPES = [chain]   # (hedge_fan is springboard + fan: level 09's mix)
## No one chain (start, steps and ending) may fill more than this share of a deck.
MAX_SHARE = 0.06   # fewer kinds now that hand-made mixes are left out



# ---------- one seed ----------

def fix_catch(level):
    """Moss's catch area must not already hold the pot at the start (it would never
    'arrive'): trim its left side to just right of the pot."""
    cx, cy, w, h = level["catch"]
    px, py = level.get("pot", [0, 0]) if level.get("ending", {}).get("kind") != "cart" else (0, 0)
    left, right = cx - w / 2, cx + w / 2
    if not cy - h / 2 < py < cy + h / 2 or px == 0:
        return level
    if level["moss"][0] > px and left < px + 70:
        left = px + 70
    elif level["moss"][0] < px and right > px - 70:
        right = px - 70
    level["catch"] = [round((left + right) / 2), cy, round(right - left), h]
    return level


def make(seed):
    rng = random.Random(seed)
    name = f"try-{seed}"
    recipe = rng.choice(RECIPES)
    level = recipe(rng, name)
    if level is None or isinstance(level, tuple):
        (DATA / f"{name}.json").unlink(missing_ok=True)
        return seed, None, recipe.__name__, "layout" + (f" ({level[1]})" if level else "")
    level["seed"] = seed
    fix_catch(level)
    ok, why = play_check(name, level)
    (DATA / f"{name}.json").unlink(missing_ok=True)
    return seed, (level if ok else None), level["recipe"], why


def main():
    global ENDINGS
    if "--only" in sys.argv:   # e.g. --only e_gate,e_lift: just these endings
        names = sys.argv[sys.argv.index("--only") + 1].split(",")
        ENDINGS = [(f, w) for f, w in ENDINGS if f.__name__ in names]
    want = int(sys.argv[1]) if len(sys.argv) > 1 else 10
    seed = int(sys.argv[sys.argv.index("--start") + 1]) if "--start" in sys.argv else 1
    have = len(list(DATA.glob("dice-*.json")))
    kept, tried = 0, 0
    per_kind = {}
    for f in DATA.glob("dice-*.json"):   # carrying on a deck: count what it has
        k = json.loads(f.read_text()).get("recipe", "")
        per_kind[k] = per_kind.get(k, 0) + 1
    cap = max(2, math.ceil((want + have) * MAX_SHARE))
    with ThreadPoolExecutor(WORKERS) as ex:
        while kept < want:
            batch = list(range(seed, seed + WORKERS * 2))
            seed += len(batch)
            for s, level, recipe, why in ex.map(make, batch):
                tried += 1
                kind = recipe
                if level and per_kind.get(kind, 0) >= cap:
                    level, why = None, f"enough {kind} levels already"
                if level and kept < want:
                    per_kind[kind] = per_kind.get(kind, 0) + 1
                    kept += 1
                    have += 1
                    write(f"dice-{have:04d}", level)
                    print(f"kept dice-{have:04d}  seed {s}  {recipe}", flush=True)
                else:
                    print(f"     seed {s}  {recipe}: {why or 'kept enough'}", flush=True)
    print(f"{kept} kept of {tried} tried")


if __name__ == "__main__":
    main()
