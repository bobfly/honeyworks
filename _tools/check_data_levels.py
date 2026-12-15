"""Plays every level in game/levels/data/ (or the ones named) with no screen: each must
win with all its pieces in, and must not win with any one needed piece left out.
python3 -I _tools/check_data_levels.py [name ...]"""
import json, pathlib, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parents[1]
DATA = ROOT / "game" / "levels" / "data"


def modes(name):
    d = json.loads((DATA / f"{name}.json").read_text())
    needed = [p for p in d.get("pieces", []) if p.get("need", True)]
    return [f"data:{name}:solve"] + [f"data:{name}:miss{i}" for i in range(len(needed))]


def run(mode):
    out = subprocess.run(["godot", "--headless", "--path", str(ROOT / "game"), "--fixed-fps", "60", "--",
                          f"--autotest={mode}"], capture_output=True, text=True, timeout=300).stdout
    ok = f"AUTOTEST PASS mode={mode}" in out
    fails = [l.strip() for l in out.splitlines() if l.strip().startswith("FAIL")]
    return mode, ok, fails


def main():
    names = sys.argv[1:] or sorted(p.stem for p in DATA.glob("*.json"))
    all_modes = [m for n in names for m in modes(n)]
    bad = 0
    with ThreadPoolExecutor(6) as ex:
        for mode, ok, fails in ex.map(run, all_modes):
            print(("ok   " if ok else "FAIL ") + mode + ("" if ok else "  " + "; ".join(fails)))
            bad += not ok
    print(f"{len(all_modes) - bad} of {len(all_modes)} checks pass")
    sys.exit(1 if bad else 0)


main()
