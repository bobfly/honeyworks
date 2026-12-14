"""The title logo, "Moss & Pip's HONEYWORKS": run with  _tools/art/run.sh logo.py
The letters are the Fredoka font's outlines (SIL OFL 1.1, _tools/art/fonts/), set on a
gentle arch with a little bounce, then styled as art: honey gradient with a gloss band
and bevel, an 11 px amber extrusion, a thick ink outline, a cream "sticker" outline
round the whole logo and a soft shadow. "Moss & Pip's" sits on a teal ribbon above.
The O of WORKS is a cog, and three twinkles finish it. The bee is a sprite of its own so
the title screen can fly it. Both are rendered to PNG at the size they are shown
(rsvg-convert), into game/art/ui/logo/."""
import math, pathlib, subprocess, sys, tempfile
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen
from ink import *
from palette import *

ROOT = HERE.parents[1]
OUT = ROOT / "game" / "art" / "ui" / "logo"
FONT = TTFont(ROOT / "game" / "fonts" / "Fredoka-SemiBold.ttf")
GLYPHS = FONT.getGlyphSet()
CMAP = FONT.getBestCmap()

W, H = 1580, 620
CREAM = "#fff8e6"
INK_W = 9            # ink outline, each side
STICKER_W = 13       # cream outline outside the ink
EXTRUDE = 11
SCALE = 0.86         # drawn at 1580 x 620, rendered at the size the title shows it

HONEY_GRAD = [(0, "#fff3ad"), (0.34, "#ffd23f"), (0.36, "#ffc12a"), (0.75, "#f7a116"), (1, "#e8860c")]
COG_GRAD = [(0, "#ffd9a0"), (0.34, "#ffa94a"), (0.36, "#ff9a2e"), (1, "#d9731a")]
HONEY_SIDE = "#b8620a"
COG_SIDE = "#a8521a"

# --- tuning knobs (the rounds of critique change these) ---
HERO_SIZE = 200          # font px
HERO_TRACK = 3           # extra px between letters
HERO_ARCH = 5600         # radius of the arch the baseline follows
HERO_BASE = 400          # baseline at the middle
TILT = [-2, 1.5, -1.5, 2, -1.5, 1.5, -2, 1.5, -1.5, 2]
BOUNCE = [0, -6, 3, -4, 5, -3, 2, -5, 3, -2]
RIBBON_TEXT = "MOSS & PIP'S"
RIBBON_SIZE = 74
RIBBON_Y = 166           # text baseline at the middle
RIBBON_ARCH = 2200


def glyph_path(ch, x, base, size):
    """SVG path data of one glyph with its origin at (x, base), size font px; and its bounds."""
    name = CMAP[ord(ch)]
    k = size / 1000
    pen = SVGPathPen(GLYPHS)
    GLYPHS[name].draw(TransformPen(pen, (k, 0, 0, -k, x, base)))
    bp = BoundsPen(GLYPHS)
    GLYPHS[name].draw(TransformPen(bp, (k, 0, 0, -k, x, base)))
    return pen.getCommands(), bp.bounds, GLYPHS[name].width * k


def cog_path(cx, cy, r, teeth=10):
    pts = []
    for i in range(teeth):
        a = i * 2 * math.pi / teeth - math.pi / 2
        for da, rr in [(-0.2, r * 0.8), (-0.12, r), (0.12, r), (0.2, r * 0.8)]:
            pts.append((cx + rr * math.cos(a + da), cy + rr * math.sin(a + da)))
    hole = [(cx + r * 0.3 * math.cos(t * math.pi / 8), cy + r * 0.3 * math.sin(t * math.pi / 8)) for t in range(16)]
    d = "M" + " L".join(f"{f(x)} {f(y)}" for x, y in pts) + " Z M" + " L".join(f"{f(x)} {f(y)}" for x, y in reversed(hole)) + " Z"
    return d


def gradient(gid, stops):
    s = "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops)
    return f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1">{s}</linearGradient>'


def arch(x, centre, radius):
    """Drop of the arch and its angle (degrees) at x."""
    dx = x - centre
    return radius - math.sqrt(radius * radius - dx * dx), math.degrees(math.asin(dx / radius))


def hero_letters():
    """[(path d, transform, bounds, kind)] for HONEYWORKS, centred in the canvas."""
    text = "HONEYWORKS"
    widths = [glyph_path(c, 0, 0, HERO_SIZE)[2] for c in text]
    total = sum(widths) + HERO_TRACK * (len(text) - 1)
    x = (W - total) / 2
    out = []
    for i, ch in enumerate(text):
        w = widths[i]
        cx = x + w / 2
        drop, ang = arch(cx, W / 2, HERO_ARCH)
        base = HERO_BASE + drop + BOUNCE[i]
        rot = ang + TILT[i]
        if i == 6:   # the O of WORKS is a cog
            r = HERO_SIZE * 0.39
            d, kind, b = cog_path(cx, base - HERO_SIZE * 0.35, r), "cog", (cx - r, base - HERO_SIZE * 0.35 - r, cx + r, base - HERO_SIZE * 0.35 + r)
        else:
            d, b, _ = glyph_path(ch, x, base, HERO_SIZE)
            kind = "honey"
        centre = ((b[0] + b[2]) / 2, (b[1] + b[3]) / 2)
        out.append((d, f"rotate({f(rot)} {f(centre[0])} {f(centre[1])})", b, kind, ch, rot, centre))
        x += w + HERO_TRACK
    return out


def styled(letters, defs, ink_w=INK_W, sticker_w=STICKER_W, extrude=EXTRUDE, shadow=True, gid_prefix="h"):
    """The full look for a list of letters: shadow, sticker, ink, extrusion, face, gloss, bevel."""
    paths = "".join(f'<path d="{d}" transform="{t}" fill-rule="nonzero"/>' for d, t, *_ in letters)
    stack = "".join(f'<g transform="translate(0,{k})">{paths}</g>' for k in range(0, extrude + 1, 1))
    out = []
    if shadow:
        out.append(f'<g filter="url(#soft)" opacity="0.32" transform="translate(8,14)" fill="{INK}" stroke="{INK}" '
                   f'stroke-width="{2 * (ink_w + sticker_w)}" stroke-linejoin="round">{stack}</g>')
    out.append(f'<g fill="{CREAM}" stroke="{CREAM}" stroke-width="{2 * (ink_w + sticker_w)}" stroke-linejoin="round">{stack}</g>')
    out.append(f'<g fill="{INK}" stroke="{INK}" stroke-width="{2 * ink_w}" stroke-linejoin="round">{stack}</g>')
    for d, t, b, kind, *_ in letters:
        side = COG_SIDE if kind == "cog" else HONEY_SIDE
        out.append(f'<g fill="{side}">' + "".join(f'<path d="{d}" transform="translate(0,{k}) {t}"/>' for k in range(1, extrude + 1)) + "</g>")
        # a thin ink line between face and extrusion
        out.append(f'<path d="{d}" transform="translate(0,2) {t}" fill="none" stroke="{INK}" stroke-width="3" opacity="0.55"/>')
    for i, (d, t, b, kind, *_) in enumerate(letters):
        gid = f"{gid_prefix}g{kind}"
        cid = f"{gid_prefix}c{i}"
        defs.append(f'<clipPath id="{cid}"><path d="{d}" transform="{t}"/></clipPath>')
        out.append(f'<path d="{d}" transform="{t}" fill="url(#{gid})"/>')
        h = b[3] - b[1]
        out.append(f'<g clip-path="url(#{cid})">'
                   # bevel: light along the upper-left inside edge, amber along the lower-right
                   f'<path d="{d}" transform="translate(4,5) {t}" fill="none" stroke="#fffbe0" stroke-width="5" opacity="0.5"/>'
                   f'<path d="{d}" transform="translate(-4,-5) {t}" fill="none" stroke="{HONEY_SIDE if kind != "cog" else COG_SIDE}" stroke-width="6" opacity="0.35"/>'
                   # the gloss band across the top
                   f'<g transform="{t}"><rect x="{f(b[0] - 20)}" y="{f(b[1] + h * 0.08)}" width="{f(b[2] - b[0] + 40)}" height="{f(h * 0.2)}" '
                   f'rx="{f(h * 0.1)}" fill="#ffffff" opacity="0.32"/></g>'
                   "</g>")
    return "\n".join(out)


def defs_common():
    return ['<filter id="soft" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="6"/></filter>',
            gradient("hghoney", HONEY_GRAD), gradient("hgcog", COG_GRAD)]


def ribbon(defs):
    """The teal ribbon with "MOSS & PIP'S" in cream along it."""
    k = RIBBON_SIZE
    widths = [glyph_path(c, 0, 0, k)[2] if c != " " else k * 0.22 for c in RIBBON_TEXT]
    track = 3
    total = sum(widths) + track * (len(widths) - 1)
    half = total / 2 + 70
    band = 104
    top, bottom = [], []
    n = 30
    for i in range(n + 1):
        x = W / 2 - half + 2 * half * i / n
        drop, _ = arch(x, W / 2, RIBBON_ARCH)
        top.append((x, RIBBON_Y - 76 + drop))
        bottom.append((x, RIBBON_Y - 76 + band + drop))
    body = top + list(reversed(bottom))
    # tails: behind the band ends, lower, with a notch
    tails = []
    for side in (-1, 1):
        ex = W / 2 + side * half
        drop, _ = arch(ex, W / 2, RIBBON_ARCH)
        y0 = RIBBON_Y - 76 + drop + 26
        x_in, x_out = ex - side * 40, ex + side * 92
        tail = [(x_in, y0), (x_out, y0 + 6), (x_out - side * 34, y0 + band * 0.5 + 6), (x_out, y0 + band + 6), (x_in, y0 + band)]
        fold = [(ex - side * 2, y0 + band - 26), (ex - side * 40, y0 + band), (ex - side * 2, y0 + band)]
        tails.append((tail, fold))
    out = []
    poly = lambda pts: "M" + " L".join(f"{f(x)} {f(y)}" for x, y in pts) + " Z"
    allp = "".join(f'<path d="{poly(t)}"/>' for t, _ in tails) + f'<path d="{poly(body)}"/>'
    out.append(f'<g filter="url(#soft)" opacity="0.3" transform="translate(7,12)" fill="{INK}" stroke="{INK}" stroke-width="{2 * (6 + STICKER_W)}" stroke-linejoin="round">{allp}</g>')
    out.append(f'<g fill="{CREAM}" stroke="{CREAM}" stroke-width="{2 * (6 + STICKER_W)}" stroke-linejoin="round">{allp}</g>')
    for t, fold in tails:
        out.append(f'<path d="{poly(t)}" fill="{TEAL[1]}" stroke="{INK}" stroke-width="10" stroke-linejoin="round"/>')
    defs.append(gradient("ribbon", [(0, "#7fd3de"), (0.45, TEAL[0]), (1, TEAL[1])]))
    out.append(f'<path d="{poly(body)}" fill="url(#ribbon)" stroke="{INK}" stroke-width="10" stroke-linejoin="round"/>')
    # stitches along both edges
    for edge, dy in ((top, 14), (bottom, -14)):
        pts = [(x, y + dy) for x, y in edge[1:-1]]
        out.append(f'<path d="M{" L".join(f"{f(x)} {f(y)}" for x, y in pts)}" fill="none" stroke="#c9f1f5" stroke-width="3.5" stroke-dasharray="12 10" opacity="0.8"/>')
    # letters
    x = W / 2 - total / 2
    letters = []
    for i, ch in enumerate(RIBBON_TEXT):
        w = widths[i]
        if ch != " ":
            cx = x + w / 2
            drop, ang = arch(cx, W / 2, RIBBON_ARCH)
            d, b, _ = glyph_path(ch, x, RIBBON_Y + drop, k)
            letters.append((d, f"rotate({f(ang)} {f(cx)} {f(RIBBON_Y + drop)})"))
        x += w + track
    paths = "".join(f'<path d="{d}" transform="{t}"/>' for d, t in letters)
    out.append(f'<g fill="{INK}" stroke="{INK}" stroke-width="12" stroke-linejoin="round" transform="translate(0,5)">{paths}</g>')
    out.append(f'<g fill="{INK}" stroke="{INK}" stroke-width="12" stroke-linejoin="round">{paths}</g>')
    out.append(f'<g fill="{CREAM}">{paths}</g>')
    return "\n".join(out)


def sparkle(x, y, r):
    """A four-point twinkle with an ink edge."""
    pts = []
    for i in range(8):
        a = i * math.pi / 4 - math.pi / 2
        rr = r if i % 2 == 0 else r * 0.3
        pts.append((x + rr * math.cos(a), y + rr * math.sin(a)))
    d = "M" + " L".join(f"{f(a)} {f(b)}" for a, b in pts) + " Z"
    return (f'<path d="{d}" fill="{CREAM}" stroke="{CREAM}" stroke-width="12" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="{INK}" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="#fffbe0"/>')


def svg_doc(defs, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}">'
            f'<defs>{"".join(defs)}</defs>{body}</svg>')


def bee_svg():
    from logo_bee import bee
    reset_ids()
    return svg(bee(70, 60, 1.2), (0, 0, 160, 130))


def render(svgtext, png, scale=SCALE):
    with tempfile.TemporaryDirectory() as tmp:
        src = pathlib.Path(tmp) / "a.svg"
        src.write_text(svgtext)
        subprocess.run(["rsvg-convert", "-z", str(scale), str(src), "-o", str(png)], check=True)


def build(preview=None):
    OUT.mkdir(parents=True, exist_ok=True)
    defs = defs_common()
    letters = hero_letters()
    first, last = letters[0][2], letters[-1][2]
    body = (ribbon(defs) + styled(letters, defs) +
            sparkle(first[0] + 6, first[1] - 4, 26) + sparkle(first[0] + 44, first[1] - 30, 13) +
            sparkle(last[2] - 6, last[1] + 6, 22))
    render(svg_doc(defs, body), OUT / "logo.png")
    render(bee_svg(), OUT / "bee.png", scale=1)
    if preview:
        render(svg_doc(defs, body), pathlib.Path(preview), scale=1)
    print("logo: logo.png, bee.png")


if __name__ == "__main__":
    build(sys.argv[1] if len(sys.argv) > 1 else None)
