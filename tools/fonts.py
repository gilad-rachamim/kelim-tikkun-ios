"""גופנים קבועים (OFL) מתוך הגופנים המשתנים. שימוש: python -I tools/fonts.py <תיקיית-גופנים> <OFL-FrankRuhlLibre.txt>"""
import sys
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

src, lic = Path(sys.argv[1]), Path(sys.argv[2])
dest = Path(__file__).resolve().parent.parent / "Resources"
for file, axes, ps, family in (("FrankRuhlLibre[wght].ttf", {"wght": 500}, "TikkunScroll-Medium", "Tikkun Scroll"),
                               ("NotoSansHebrew[wdth,wght].ttf", {"wght": 450, "wdth": 100}, "TikkunChumash-Regular", "Tikkun Chumash")):
    f = instancer.instantiateVariableFont(TTFont(src / file), axes)
    for rec in f["name"].names:
        new = {1: family, 4: family, 6: ps, 16: family}.get(rec.nameID)
        if new:
            rec.string = new
    f.save(dest / (ps + ".ttf"))
text = lic.read_text(encoding="utf-8")
noto = "Copyright 2024 The Noto Project Authors (https://github.com/notofonts/hebrew)\n"
body = text[text.index("This Font Software"):]
(dest / "OFL-fonts.txt").write_text(text[:text.index("This Font Software")] + noto + "\n" + body, encoding="utf-8", newline="\n")
