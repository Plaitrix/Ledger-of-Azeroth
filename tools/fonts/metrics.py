"""Letter widths of Ledger's fonts for the layout check outside the game.

Writes tests/fontmetrics.lua: for each font file, units per em and the
advance width of every letter it has from 32 to 0x24FF. The test UI uses
them to measure text the way the game does.

    python3 tools/fonts/metrics.py [addon folder]
"""
import os, sys
from fontTools.ttLib import TTFont

root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..")
fonts = os.path.join(root, "Media", "Fonts")
out = ["-- Made by tools/fonts/metrics.py: advance widths of Ledger's fonts.", "return {"]
for name in sorted(os.listdir(fonts)):
    if not name.lower().endswith((".ttf", ".otf")):
        continue
    f = TTFont(os.path.join(fonts, name))
    upm = f["head"].unitsPerEm
    cmap = f.getBestCmap()
    hmtx = f["hmtx"]
    hhea = f["hhea"]
    widths = []
    for cp in range(32, 0x2500):
        g = cmap.get(cp)
        if g:
            widths.append("[%d]=%d" % (cp, hmtx[g][0]))
    out.append('  ["%s"] = { upm = %d, asc = %d, desc = %d, w = { %s } },' % (
        name.lower(), upm, hhea.ascent, -hhea.descent, ", ".join(widths)))
out.append("}")
dst = os.path.join(root, "tests", "fontmetrics.lua")
with open(dst, "w") as fh:
    fh.write("\n".join(out) + "\n")
print("wrote", dst)
