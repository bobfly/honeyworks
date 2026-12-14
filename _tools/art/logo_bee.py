"""The little bee on the title logo (a sprite of its own, it flies loops)."""
import math
from ink import *
from palette import *
WHITE = ("#fffaf0", "#e8dcc4", "#ffffff")

def bee(x, y, s=1.0):
    """A small round bee flying left, with a dotted loop behind it."""
    def p(px, py):
        return (x + px * s, y + py * s)
    trail = "".join(fill(ellipse_pts(*p(70 + 26 * i, 8 + 14 * math.sin(i * 1.1)), 4 * s, 4 * s, 8), INK_SOFT, 0.5) for i in range(4))
    wing1 = ellipse_pts(*p(8, -30), 18 * s, 26 * s, 14, rot=-0.5)
    wing2 = ellipse_pts(*p(26, -26), 15 * s, 22 * s, 14, rot=0.4)
    body = ellipse_pts(*p(12, 6), 38 * s, 28 * s, 18)
    cid = uid("bee")
    stripes = (f'<clipPath id="{cid}"><path d="{path_d(body)}"/></clipPath><g clip-path="url(#{cid})">' +
               "".join(brush([p(sx, -30), p(sx - 6, 40)], 11 * s, INK, (0, 0)) for sx in (10, 32)) + "</g>")
    eye = fill(ellipse_pts(*p(-12, 0), 5 * s, 6 * s, 10), INK)
    smile = brush([p(-22, 14), p(-14, 18), p(-7, 15)], 3.5 * s, INK, (0.2, 0.2))
    sting = brush([p(48, 8), p(62, 10)], 7 * s, INK, (0, 0.9))
    feelers = brush([p(-20, -18), p(-30, -38), p(-40, -42)], 3.5 * s, INK, (0, 0)) + fill(ellipse_pts(*p(-42, -42), 5 * s, 5 * s, 8), INK)
    return (trail + shaded(wing2, WHITE, 5 * s, light=0, rim=False) +
            fill(transform(body, 6, 8), INK, 0.25) + sting + feelers +
            shaded(body, STAR, 7 * s, inner=stripes) + eye + smile +
            blush(*p(-20, 10), 6 * s, 4 * s) + shaded(wing1, WHITE, 5 * s, light=0, rim=False))
