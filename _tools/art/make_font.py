"""Makes the game's static font from the Fredoka variable font (SIL OFL 1.1):
python: _tools/art/run.sh make_font.py  ->  game/fonts/Fredoka-SemiBold.ttf (+ OFL.txt)"""
import pathlib, shutil
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

HERE = pathlib.Path(__file__).resolve().parent
OUT = HERE.parents[1] / "game" / "fonts"
OUT.mkdir(parents=True, exist_ok=True)
font = TTFont(HERE / "fonts" / "Fredoka[wdth,wght].ttf")
inst = instancer.instantiateVariableFont(font, {"wght": 600, "wdth": 100}, updateFontNames=True)
inst.save(OUT / "Fredoka-SemiBold.ttf")
shutil.copy(HERE / "fonts" / "OFL.txt", OUT / "OFL.txt")
print("game/fonts/Fredoka-SemiBold.ttf")
