"""The level maker: makes new beginner levels as data files and keeps only the ones that
play right. Each level comes from a seed, so the same seed always gives the same level.

    python3 -I _tools/levelgen.py 100            # make 100 checked levels (gen-0001 ...)
    python3 -I _tools/levelgen.py 5 --start 300  # seeds from 300

Steps for each seed (see the "Making new levels with one button" doc):
  1. recipe   pick an ending and 1 to 3 moves that fit together
  2. layout   place shelves, posts, Pip, the ball, the pot and Moss; where a piece must
              catch the falling ball, a probe run (no pieces) shows where the ball lands
  3. tidy     posts under shelves, tray places for the pieces, a backdrop
  4. play     the real game, no screen: it must win with every piece in, and must not
              win with any one piece left out
  5. score    throw away dull or crowded levels
Kept levels are written to game/levels/data/gen-NNNN.json; tried ones are thrown away.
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
    r = subprocess.run(["godot", "--headless", "--path", str(ROOT / "game"), "--fixed-fps", "60", "--",
                        f"--autotest={mode}"], capture_output=True, text=True, timeout=timeout)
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
    tx, ty = moss[0] - 10, GROUND - 260
    vy = -200.0
    dy = ty - pot[1]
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


RECIPES = [bridge, bridge, spring_up, spring_up, spring_bumper, fan_cart, fan_cart]


# ---------- one seed ----------

def make(seed):
    rng = random.Random(seed)
    name = f"try-{seed}"
    recipe = rng.choice(RECIPES)
    level = recipe(rng, name)
    if level is None or isinstance(level, tuple):
        (DATA / f"{name}.json").unlink(missing_ok=True)
        return seed, None, recipe.__name__, "layout" + (f" ({level[1]})" if level else "")
    level["seed"] = seed
    ok, why = play_check(name, level)
    (DATA / f"{name}.json").unlink(missing_ok=True)
    return seed, (level if ok else None), level["recipe"], why


def main():
    want = int(sys.argv[1]) if len(sys.argv) > 1 else 10
    seed = int(sys.argv[sys.argv.index("--start") + 1]) if "--start" in sys.argv else 1
    have = len(list(DATA.glob("gen-*.json")))
    kept, tried = 0, 0
    with ThreadPoolExecutor(WORKERS) as ex:
        while kept < want:
            batch = list(range(seed, seed + WORKERS * 2))
            seed += len(batch)
            for s, level, recipe, why in ex.map(make, batch):
                tried += 1
                if level and kept < want:
                    kept += 1
                    have += 1
                    write(f"gen-{have:04d}", level)
                    print(f"kept gen-{have:04d}  seed {s}  {recipe}", flush=True)
                else:
                    print(f"     seed {s}  {recipe}: {why or 'kept enough'}", flush=True)
    print(f"{kept} kept of {tried} tried")


if __name__ == "__main__":
    main()
