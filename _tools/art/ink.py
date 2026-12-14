"""Storybook ink helpers: smooth shapes, varied-weight outlines, tapered brush lines,
cel shading with rim light, contact shadows. Every function returns SVG markup.

Shapes are lists of points; a point is (x, y) or (x, y, "c") for a sharp corner.
They are joined with a Catmull-Rom spline, so a handful of points makes a round,
squashy shape. The sun is upper right: outlines get heavier on the lower left,
shadows sit on the lower left, highlights and rim light on the upper right.
"""
import math

LIGHT = (0.62, -0.78)          # direction towards the sun
HEAVY = (-0.45, 0.89)          # outline weight grows towards this side
INK = "#2b1a12"
INK_SOFT = "#4a2e1f"

_ids = [0]


def uid(prefix="i"):
    _ids[0] += 1
    return f"{prefix}{_ids[0]}"


def reset_ids():
    _ids[0] = 0


def f(v):
    return f"{v:.1f}".rstrip("0").rstrip(".")


# ---------- geometry ----------

def _pt(p):
    return (p[0], p[1])


def _corner(p):
    return len(p) > 2 and p[2] == "c"


def beziers(points, closed=True, tension=1.0):
    """Catmull-Rom through the points, as cubic segments [(p0, c1, c2, p1), ...]."""
    n = len(points)
    segs = []
    last = n if closed else n - 1
    for i in range(last):
        p0 = points[i]
        p1 = points[(i + 1) % n]
        pm = points[(i - 1) % n] if (closed or i > 0) else p0
        p2 = points[(i + 2) % n] if (closed or i + 2 < n) else p1
        a, b = _pt(p0), _pt(p1)
        if _corner(p0):
            c1 = (a[0] + (b[0] - a[0]) * 0.25, a[1] + (b[1] - a[1]) * 0.25)
        else:
            c1 = (a[0] + (b[0] - pm[0]) / 6 * tension, a[1] + (b[1] - pm[1]) / 6 * tension)
        if _corner(p1):
            c2 = (b[0] - (b[0] - a[0]) * 0.25, b[1] - (b[1] - a[1]) * 0.25)
        else:
            c2 = (b[0] - (p2[0] - a[0]) / 6 * tension, b[1] - (p2[1] - a[1]) / 6 * tension)
        segs.append((a, c1, c2, b))
    return segs


def path_d(points, closed=True, tension=1.0):
    segs = beziers(points, closed, tension)
    d = [f"M{f(segs[0][0][0])} {f(segs[0][0][1])}"]
    for _, c1, c2, b in segs:
        d.append(f"C{f(c1[0])} {f(c1[1])} {f(c2[0])} {f(c2[1])} {f(b[0])} {f(b[1])}")
    if closed:
        d.append("Z")
    return " ".join(d)


def _cubic(s, t):
    a, c1, c2, b = s
    u = 1 - t
    return (u * u * u * a[0] + 3 * u * u * t * c1[0] + 3 * u * t * t * c2[0] + t * t * t * b[0],
            u * u * u * a[1] + 3 * u * u * t * c1[1] + 3 * u * t * t * c2[1] + t * t * t * b[1])


def sample(points, closed=True, step=4.0, tension=1.0):
    """Points along the smooth curve, about `step` apart."""
    out = []
    for s in beziers(points, closed, tension):
        length = sum(math.dist(_cubic(s, i / 8), _cubic(s, (i + 1) / 8)) for i in range(8))
        k = max(2, int(length / step))
        for i in range(k):
            out.append(_cubic(s, i / k))
    if not closed:
        out.append(_pt(points[-1]))
    return out


def _normals(pts, closed):
    n = len(pts)
    cx = sum(p[0] for p in pts) / n
    cy = sum(p[1] for p in pts) / n
    raw = []
    for i in range(n):
        a = pts[(i - 1) % n] if (closed or i > 0) else pts[i]
        b = pts[(i + 1) % n] if (closed or i < n - 1) else pts[i]
        tx, ty = b[0] - a[0], b[1] - a[1]
        l = math.hypot(tx, ty) or 1.0
        raw.append((ty / l, -tx / l))
    if closed:
        out = sum(nx * (p[0] - cx) + ny * (p[1] - cy) for (nx, ny), p in zip(raw, pts))
        if out < 0:
            raw = [(-nx, -ny) for nx, ny in raw]
    return raw


def bounds(points, pad=0.0):
    pts = sample(points, True, 6.0) if len(points) > 2 else [_pt(p) for p in points]
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    return (min(xs) - pad, min(ys) - pad, max(xs) + pad, max(ys) + pad)


def poly_d(pts):
    return "M" + " L".join(f"{f(x)} {f(y)}" for x, y in pts) + " Z"


def transform(points, dx=0.0, dy=0.0, sx=1.0, sy=1.0, about=None, rot=0.0):
    """Moves, scales and turns a shape (keeps corner marks)."""
    if about is None:
        about = (sum(p[0] for p in points) / len(points), sum(p[1] for p in points) / len(points))
    ca, sa = math.cos(rot), math.sin(rot)
    out = []
    for p in points:
        x = (p[0] - about[0]) * sx
        y = (p[1] - about[1]) * sy
        x, y = x * ca - y * sa, x * sa + y * ca
        q = (x + about[0] + dx, y + about[1] + dy)
        out.append(q + (("c",) if _corner(p) else ()))
    return out


def rounded(poly, r=10.0, steps=4):
    """A polygon with rounded corners, as dense points (straight edges stay straight)."""
    out = []
    n = len(poly)
    for i in range(n):
        p, v, q = _pt(poly[i - 1]), _pt(poly[i]), _pt(poly[(i + 1) % n])
        d1 = math.dist(v, p) or 1
        d2 = math.dist(v, q) or 1
        rr = min(r, d1 / 2.2, d2 / 2.2)
        a = (v[0] + (p[0] - v[0]) / d1 * rr, v[1] + (p[1] - v[1]) / d1 * rr)
        b = (v[0] + (q[0] - v[0]) / d2 * rr, v[1] + (q[1] - v[1]) / d2 * rr)
        for k in range(steps + 1):
            t = k / steps
            x = (1 - t) ** 2 * a[0] + 2 * (1 - t) * t * v[0] + t * t * b[0]
            y = (1 - t) ** 2 * a[1] + 2 * (1 - t) * t * v[1] + t * t * b[1]
            out.append((x, y, "c"))
    return out


def mirror(points, cx):
    """Mirror left-right around x = cx (and reverse, to keep the winding)."""
    return [((2 * cx - p[0], p[1]) + (("c",) if _corner(p) else ())) for p in reversed(points)]


def ellipse_pts(cx, cy, rx, ry, n=8, rot=0.0):
    out = []
    for i in range(n):
        a = 2 * math.pi * i / n
        x, y = rx * math.cos(a), ry * math.sin(a)
        out.append((cx + x * math.cos(rot) - y * math.sin(rot), cy + x * math.sin(rot) + y * math.cos(rot)))
    return out


# ---------- ink ----------

def outline(points, w=10.0, var=0.45, color=INK, closed=True):
    """A varied-weight ink line around a shape, as a filled ring: heavier on the
    lower left (away from the sun), thinner on the upper right."""
    pts = sample(points, closed, 3.0)
    ns = _normals(pts, closed)
    corners = []   # sharp tips only (fur tufts, star points): the line thins there
    n = len(points)
    for i, p in enumerate(points):
        if _corner(p) and (closed or 0 < i < n - 1):
            a, b = _pt(points[i - 1]), _pt(points[(i + 1) % n])
            v1 = (a[0] - p[0], a[1] - p[1])
            v2 = (b[0] - p[0], b[1] - p[1])
            cos_ = (v1[0] * v2[0] + v1[1] * v2[1]) / ((math.hypot(*v1) * math.hypot(*v2)) or 1)
            if cos_ > -0.17:   # sharper than about 100 degrees
                corners.append(_pt(p))
    outer, inner = [], []
    for (x, y), (nx, ny) in zip(pts, ns):
        k = nx * HEAVY[0] + ny * HEAVY[1]
        ww = w * (1.0 + var * k) * 0.5
        if corners:   # fur tufts and other sharp tips get a fine, brush-like point
            d = min(math.dist((x, y), c) for c in corners)
            t = min(1.0, d / (w * 2.2))
            ww *= 0.3 + 0.7 * t * t * (3 - 2 * t)
        outer.append((x + nx * ww, y + ny * ww))
        inner.append((x - nx * ww, y - ny * ww))
    # a plain round-joined line at the thinnest width fills the notches at sharp corners
    base = (f'<path d="{path_d(points, closed)}" fill="none" stroke="{color}" stroke-width="{f(w * (0.3 if corners else (1 - var) * 0.95))}" '
            f'stroke-linejoin="round" stroke-linecap="round"/>')
    return base + f'<path d="{poly_d(outer)} {poly_d(list(reversed(inner)))}" fill="{color}" fill-rule="evenodd"/>'


def brush(points, w=5.0, color=INK_SOFT, taper=(0.15, 0.15), w_end=None, opacity=1.0, tension=1.0):
    """A tapered brush line along an open curve. `taper` is how much of each end
    narrows to a point (0 = blunt); `w_end` makes the line fade from w to w_end."""
    pts = sample(points, False, 2.5, tension)
    n = len(pts)
    if n < 2:
        return ""
    ns = _normals(pts, False)
    # length parameter
    acc = [0.0]
    for i in range(1, n):
        acc.append(acc[-1] + math.dist(pts[i - 1], pts[i]))
    total = acc[-1] or 1.0
    left, right = [], []
    for i, ((x, y), (nx, ny)) in enumerate(zip(pts, ns)):
        t = acc[i] / total
        ww = w if w_end is None else w + (w_end - w) * t
        if taper[0] > 0 and t < taper[0]:
            ww *= math.sin(t / taper[0] * math.pi / 2) ** 0.8
        if taper[1] > 0 and t > 1 - taper[1]:
            ww *= math.sin((1 - t) / taper[1] * math.pi / 2) ** 0.8
        ww = max(ww, 0.25) * 0.5
        left.append((x + nx * ww, y + ny * ww))
        right.append((x - nx * ww, y - ny * ww))
    op = f' opacity="{opacity}"' if opacity < 1 else ""
    return f'<path d="{poly_d(left + list(reversed(right)))}" fill="{color}"{op}/>'


# ---------- colour and shading ----------

def fill(points, color, opacity=1.0, extra=""):
    op = f' opacity="{opacity}"' if opacity < 1 else ""
    return f'<path d="{path_d(points)}" fill="{color}"{op}{extra}/>'


def shaded(points, tones, w=10.0, shadow=0.22, light=0.16, rim=True, ink=True, inner="", hi_size=0.5,
           var=0.45, soft=True, shadow_shape=None, hi_shape=None):
    """A filled shape with a cel shadow on the lower left, a highlight and a rim light
    on the upper right, details (`inner`) clipped inside, and the ink outline on top.
    `tones` is (base, shadow, light). `shadow`/`light` are how far (as a fraction of the
    shape's size) the shadow and highlight reach in."""
    base, dark, lite = tones
    x0, y0, x1, y1 = bounds(points)
    size = max(x1 - x0, y1 - y0)
    cid = uid("c")
    out = [f'<clipPath id="{cid}"><path d="{path_d(points)}"/></clipPath>', fill(points, dark)]
    out.append(f'<g clip-path="url(#{cid})">')
    # the part still in light: the shape pushed towards the sun
    lit = shadow_shape or transform(points, LIGHT[0] * size * shadow, LIGHT[1] * size * shadow * 0.8)
    if soft:
        out.append(f'<path d="{path_d(lit)}" fill="{base}" stroke="{base}" stroke-width="{f(size * 0.05)}" opacity="0.45"/>')
    out.append(fill(lit, base))
    # highlight: a smaller copy up on the sun's side
    if light > 0:
        hi = hi_shape or transform(points, LIGHT[0] * size * light, LIGHT[1] * size * light, hi_size, hi_size)
        out.append(fill(hi, lite, 0.55))
    out.append(inner)
    out.append("</g>")
    if rim:
        out.append(rim_light(points, lite, w * 0.55))
    if ink:
        out.append(outline(points, w, var))
    return "\n".join(out)


def rim_light(points, color, w=5.0, inset=None, reach=0.45):
    """A thin light line just inside the edge, along the side facing the sun."""
    pts = sample(points, True, 3.0)
    ns = _normals(pts, True)
    inset = w * 1.3 if inset is None else inset
    runs, cur = [], []
    for (x, y), (nx, ny) in zip(pts, ns):
        d = nx * LIGHT[0] + ny * LIGHT[1]
        if d > reach:
            cur.append((x - nx * inset, y - ny * inset))
        elif cur:
            runs.append(cur)
            cur = []
    if cur:
        if runs and math.dist(cur[-1], runs[0][0]) < 8:   # joins over the start of the loop
            runs[0] = cur + runs[0]
        else:
            runs.append(cur)
    out = []
    for r in runs:
        if len(r) > 4:
            out.append(brush(r[::2] if len(r) > 12 else r, w, color, (0.3, 0.3), opacity=0.85))
    return "\n".join(out)


def contact_shadow(cx, cy, rx, ry, opacity=0.22):
    gid = uid("g")
    return (f'<radialGradient id="{gid}"><stop offset="0" stop-color="{INK}" stop-opacity="{opacity}"/>'
            f'<stop offset="0.65" stop-color="{INK}" stop-opacity="{opacity * 0.7}"/>'
            f'<stop offset="1" stop-color="{INK}" stop-opacity="0"/></radialGradient>'
            f'<ellipse cx="{f(cx)}" cy="{f(cy)}" rx="{f(rx)}" ry="{f(ry)}" fill="url(#{gid})"/>')


def blush(cx, cy, rx, ry, color="#ff8a8a", opacity=0.55):
    gid = uid("g")
    return (f'<radialGradient id="{gid}"><stop offset="0" stop-color="{color}" stop-opacity="{opacity}"/>'
            f'<stop offset="0.6" stop-color="{color}" stop-opacity="{opacity * 0.75}"/>'
            f'<stop offset="1" stop-color="{color}" stop-opacity="0"/></radialGradient>'
            f'<ellipse cx="{f(cx)}" cy="{f(cy)}" rx="{f(rx)}" ry="{f(ry)}" fill="url(#{gid})"/>')


def svg(markup, box, scale=1.0):
    """Wraps markup in an <svg> whose viewBox is `box` = (x0, y0, x1, y1)."""
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{f(x0)} {f(y0)} {f(w)} {f(h)}" '
            f'width="{f(w * scale)}" height="{f(h * scale)}">\n{markup}\n</svg>\n')
