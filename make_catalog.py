"""Build catalog.json from the Sleeve Kings "Sleeves By Game" sheet (CSV export) plus generic card formats.
Usage: python make_catalog.py path/to/sleeves.csv
Source: https://docs.google.com/spreadsheets/d/1MwKXjsd_1AIa19CmDF-QYiZlz2W5xYGmYWIC_MBoq28 (Sleeve Kings)
"""
import csv, json, sys
from pathlib import Path

GENERIC = [  # name, width, length, count
    ("Generic: Poker / standard playing cards", 63.5, 88.9, 54),
    ("Generic: Bridge playing cards", 57.2, 88.9, 54),
    ("Generic: Standard USA (Bang!, Munchkin)", 56, 87, 100),
    ("Generic: Euro (Dominion)", 59, 92, 100),
    ("Generic: Mini Euro", 44, 68, 100),
    ("Generic: Mini USA", 41, 63, 100),
    ("Generic: Square", 70, 70, 100),
    ("Generic: Tarot", 70, 120, 78),
]

# Corrections where the sheet is wrong: game -> [(name, width, length), ...] replacing that row
FIXES = {
    # 1st edition is poker size; 2nd edition cards are ~57 x 87 (a measured deck was 57 x 86)
    "Flip 7 (2024)": [("Flip 7 (1st edition)", 63, 88), ("Flip 7 (2nd edition)", 57, 87)],
}


def num(s):
    try:
        return float(s)
    except ValueError:
        return None


def main(src):
    out, seen = [list(g) for g in GENERIC], set()
    rows = list(csv.reader(open(src, encoding="utf-8")))
    header = rows[1]
    assert header[:4] == ["Game", "Card Count", "Width (mm)", "Length (mm)"], f"unexpected header {header[:4]}"
    for r in rows[2:]:
        if len(r) < 4 or not r[0].strip():
            continue
        game, count, w, l = r[0].strip(), num(r[1]), num(r[2]), num(r[3])
        if None in (count, w, l):
            continue
        for game, w, l in FIXES.get(game, [(game, w, l)]):
            w, l = sorted((w, l))
            # boxable cards only: skip boards/tiles and absurd counts (the box would be > ~20 cm tall)
            if not (20 <= w <= 200 and 20 <= l <= 200 and 1 <= count <= 600):
                continue
            key = (game.lower(), w, l, int(count))
            if key in seen:
                continue
            seen.add(key)
            out.append([game, f"{w:g}", f"{l:g}", int(count)])
    out[len(GENERIC):] = sorted(out[len(GENERIC):], key=lambda x: (x[0].lower(), float(x[1]), float(x[2])))
    # [[game, width_mm, length_mm, count], ...] loaded by index.html
    dst = Path(__file__).parent / "catalog.json"
    rows = [[g, float(w), float(l), int(n)] for g, w, l, n in out]
    dst.write_text(json.dumps(rows, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"{len(out)} entries -> {dst}")
    assert any(e[0].startswith("Flip 7") for e in out) and any(e[0].startswith("Monopoly Deal") for e in out)


if __name__ == "__main__":
    main(sys.argv[1])
