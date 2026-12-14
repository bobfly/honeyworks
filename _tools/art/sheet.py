"""Character sheets: the main pose plus a row of expressions, rendered to one PNG.
python3 -I _tools/art/sheet.py moss|pip <out.png> [--godot]"""
import pathlib, subprocess, sys, tempfile
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import ink

ROOT = pathlib.Path(__file__).resolve().parents[2]
BG = "#f3ead8"


def compose(mod, names, opts=None, box=None):
    opts = opts or {}
    ink.reset_ids()
    made = mod.parts()
    out = []
    for n in names:
        if n == "@arms":
            out.append(mod.posed_arms())
            continue
        m = made[n]
        if n.startswith("lid_") and opts.get("lid", mod.LID_REST) != 1.0:
            px, py = mod.PIVOT[n]
            k = opts.get("lid", mod.LID_REST)
            m = f'<g transform="translate({px} {py}) scale(1 {k}) translate({-px} {-py})">{m}</g>'
        if n == "brows" and "brows" in opts:
            dx, dy = opts["brows"]
            m = f'<g transform="translate({dx} {dy})">{m}</g>'
        out.append(m)
    w, h = mod.FRAME
    return ink.svg("\n".join(out), box or (0, 0, w, h))


def render(svgs, scale, godot):
    tmp = pathlib.Path(tempfile.mkdtemp())
    pngs = []
    args = []
    for i, s in enumerate(svgs):
        sp, pp = tmp / f"{i}.svg", tmp / f"{i}.png"
        sp.write_text(s)
        pngs.append(pp)
        if not godot:
            subprocess.run(["rsvg-convert", "-z", str(scale), "-o", str(pp), str(sp)], check=True)
        args += [str(sp), str(pp)]
    if godot:
        subprocess.run(["godot", "--headless", "--path", str(ROOT / "game"), "-s",
                        str(ROOT / "_tools/art/render.gd"), "--", str(scale)] + args, check=True, capture_output=True)
    return pngs


def main():
    which, out = sys.argv[1], sys.argv[2]
    godot = "--godot" in sys.argv
    mod = __import__({"moss": "moss", "pip": "pip_beaver"}[which])
    main_png = render([compose(mod, mod.MAIN)], 1.0, godot)[0]
    face_box = mod.FACE_BOX
    faces = render([compose(mod, names, opts, face_box) for _, names, opts in mod.EXPRESSIONS], 0.62, godot)
    labelled = []
    for (label, _, _), p in zip(mod.EXPRESSIONS, faces):
        q = p.with_suffix(".l.png")
        subprocess.run(["magick", str(p), "-background", BG, "-gravity", "south", "-splice", "0x34",
                        "-font", "Adwaita-Sans", "-pointsize", "20", "-fill", "#4a2e1f", "-annotate", "+0+6", label, "+repage", str(q)], check=True)
        labelled.append(str(q))
    tmp = pathlib.Path(tempfile.mkdtemp())
    row = tmp / "row.png"
    subprocess.run(["magick"] + labelled + ["-background", BG, "+repage", "+smush", "18", "+repage", str(row)], check=True)
    subprocess.run(["magick", str(main_png), "-background", BG, "-gravity", "center", "-extent", "%dx%d" % (mod.FRAME[0] + 80, mod.FRAME[1] + 40),
                    "+repage", str(row), "+repage", "-gravity", "center", "-append", "+repage", "-gravity", "north", "-splice", "0x60",
                    "-font", "Adwaita-Sans-Bold", "-pointsize", "34", "-fill", "#2b1a12", "-annotate", "+0+12", mod.TITLE,
                    "-flatten", out], check=True)


if __name__ == "__main__":
    main()
