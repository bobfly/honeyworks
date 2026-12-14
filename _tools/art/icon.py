"""The app icon: Moss and Pip peeking over a honey pot, on a warm honeycomb sun.
python3 -I _tools/art/icon.py
Builds game/art/icon/: background.png and foreground.png (432 px, the Android adaptive
icon layers; everything that matters sits inside the 288 px middle the launchers show),
icon-192.png (legacy launcher icon), icon.png (512 px, the project icon) and icon-ios.png
(1024 px, square and opaque: iPadOS rounds the corners itself). The faces are the rigs' own parts
(game/art/rigs), composited with rsvg-convert and ImageMagick."""
import math, pathlib, subprocess, sys, tempfile
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from ink import *
from palette import *

ROOT = HERE.parents[1]
ART = ROOT / "game" / "art"
OUT = ART / "icon"
S = 432
FACES = {
    "moss": ("moss-bear", ["head:49:12", "eyes_wide:161:115", "pupils:188:151", "brows:172:103", "mouth_smile:225:226", "leaf:386:7"]),
    "pip": ("pip-beaver", ["head:85:65", "eyes_wide:151:114", "pupils:177:148", "brows:165:109", "mouth_smile:199:219", "teeth:210:226", "hat:99:21"]),
}


def run(*cmd):
    subprocess.run(cmd, check=True)


def face(name, tmp, zoom=2):
    rig, parts = FACES[name]
    args = ["magick", "-size", f"{520 * zoom}x{600 * zoom}", "xc:none"]
    for p in parts:
        part, x, y = p.split(":")
        png = tmp / f"{name}-{part}.png"
        run("rsvg-convert", "-z", str(zoom), str(ART / "rigs" / rig / f"{part}.svg"), "-o", str(png))
        args += [str(png), "-geometry", f"+{int(x) * zoom}+{int(y) * zoom}", "-composite"]
    out = tmp / f"{name}.png"
    run(*args, "-trim", "+repage", str(out))
    return out


def background():
    """A warm sun: cream in the middle to honey at the edges, soft rays and a faint honeycomb."""
    rays = "".join(
        f'<path d="M216 216 L{f(216 + 400 * math.cos(a - 0.13))} {f(216 + 400 * math.sin(a - 0.13))} '
        f'L{f(216 + 400 * math.cos(a + 0.13))} {f(216 + 400 * math.sin(a + 0.13))} Z" fill="#fff3c4" opacity="0.45"/>'
        for a in [i * math.pi / 6 for i in range(12)])
    combs = []
    r = 30
    for row in range(-1, 10):
        for col in range(-1, 10):
            cx = col * r * 1.732 + (r * 0.866 if row % 2 else 0)
            cy = row * r * 1.5
            pts = [(cx + r * math.cos(math.pi / 6 + k * math.pi / 3), cy + r * math.sin(math.pi / 6 + k * math.pi / 3)) for k in range(6)]
            combs.append(f'<path d="{poly_d(pts)}" fill="none" stroke="#e0890f" stroke-width="3" opacity="0.18"/>')
    grad = ('<defs><radialGradient id="sun" cx="0.5" cy="0.45" r="0.7">'
            '<stop offset="0" stop-color="#fff6d8"/><stop offset="0.55" stop-color="#ffd76a"/>'
            '<stop offset="1" stop-color="#f4a62a"/></radialGradient></defs>')
    return svg(grad + f'<rect width="{S}" height="{S}" fill="url(#sun)"/>' + rays + "".join(combs), (0, 0, S, S))


def compose(tmp):
    moss, pip = face("moss", tmp), face("pip", tmp)
    fg = OUT / "foreground.png"
    # the pot in front, the faces peeking over its rim, all inside the middle 288 px
    run("rsvg-convert", "-w", "164", str(ART / "honey-pot.svg"), "-o", str(tmp / "pot.png"))
    run("magick", "-size", f"{S}x{S}", "xc:none",
        "(", str(moss), "-resize", "156x", "-background", "none", "-rotate", "-12", ")", "-geometry", "+70+92", "-composite",
        "(", str(pip), "-resize", "128x", "-background", "none", "-rotate", "12", ")", "-geometry", "+220+88", "-composite",
        str(tmp / "pot.png"), "-geometry", "+134+186", "-composite", str(fg))
    (tmp / "background.svg").write_text(background())
    run("rsvg-convert", str(tmp / "background.svg"), "-o", str(OUT / "background.png"))
    # full icon: both layers, the middle 288 px, scaled up, in a rounded square
    full = tmp / "full.png"
    run("magick", str(OUT / "background.png"), str(fg), "-composite", "-gravity", "center", "-crop", "312x312+0+0", "+repage",
        "-resize", "512x512", str(full))
    run("magick", "-size", "512x512", "xc:none", "-fill", "white", "-draw", "roundrectangle 0,0 511,511 112,112", str(tmp / "mask.png"))
    run("magick", str(full), "-alpha", "set", str(tmp / "mask.png"), "-compose", "DstIn", "-composite", str(OUT / "icon.png"))
    run("magick", str(OUT / "icon.png"), "-resize", "192x192", str(OUT / "icon-192.png"))
    run("magick", str(OUT / "background.png"), str(fg), "-composite", "-gravity", "center", "-crop", "312x312+0+0", "+repage",
        "-resize", "1024x1024", "-background", "#f6c453", "-alpha", "remove", "-alpha", "off", str(OUT / "icon-ios.png"))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    reset_ids()
    with tempfile.TemporaryDirectory() as t:
        compose(pathlib.Path(t))
    print("icon: background.png foreground.png icon.png icon-192.png icon-ios.png")


if __name__ == "__main__":
    main()
