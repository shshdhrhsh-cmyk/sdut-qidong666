"""Compare matched Godot captures. Prints Markdown and never infers FPS."""

import argparse
import csv
import math
import struct
from pathlib import Path

LOCATIONS = {
    "library": "图书馆", "lake": "稷下湖", "road": "青年路", "trees": "林荫步道",
    "1": "图书馆", "2": "南门", "5": "稷下湖",
}
QUALITIES = {"fine": "精细", "smooth": "流畅"}


def check(condition, message):
    if not condition:
        raise ValueError(message)


def read(folder, route):
    column = "shortcut" if route else "view"
    path = folder / ("walk.csv" if route else "views.csv")
    with path.open(encoding="utf-8", newline="") as handle:
        rows = list(csv.DictReader(handle))
    keys = ("1", "2", "5") if route else ("library", "lake", "road", "trees")
    required = [(q, k) for q in QUALITIES for k in keys]
    check([(r["quality"], r[column]) for r in rows] == required, f"Incomplete or reordered series in {path}")
    for row in rows:
        if route:
            check(abs(float(row["walked"]) - 2.417) < 0.005, f"Unexpected travel in {path}")
        check(int(row["draw_calls"]) > 0 and int(row["primitives"]) > 0, f"No rendering in {path}")
        if route and row[column] != "1":
            continue
        suffix = "walk" if route else row[column]
        image = folder / f"{row['quality']}_{suffix}.png"
        with image.open("rb") as handle:
            header = handle.read(24)
        check(header[:8] == b"\x89PNG\r\n\x1a\n", f"Invalid PNG {image}")
        row["size"] = struct.unpack(">II", header[16:24])
        if not route:
            check(row["size"] == (int(row["width"]), int(row["height"])), f"Dimensions disagree for {image}")
    return rows


def compare(before, after, route):
    baseline = read(before, route)
    updated = read(after, route)
    result = ["| 画质 · 机位 | 绘制调用 | 调用降幅 | 图元 | 图元降幅 |", "| --- | ---: | ---: | ---: | ---: |"]
    for a, b in zip(baseline, updated):
        check(a.get("size") == b.get("size"), "Resolution mismatch")
        if route:
            check(a["camera"] == b["camera"] and math.isclose(float(a["walked"]), float(b["walked"]), abs_tol=1e-4), "Route mismatch")
        place = LOCATIONS[a["shortcut" if route else "view"]]
        cells = [f"{QUALITIES[a['quality']]} · {place}"]
        for field in ("draw_calls", "primitives"):
            old, new = int(a[field]), int(b[field])
            cells.extend([f"{old:,} → {new:,}", f"{1-new/old:.1%}"])
        result.append("| " + " | ".join(cells) + " |")
    return "\n".join(result)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path)
    parser.add_argument("--route", action="store_true", help="Compare walk.csv instead of views.csv")
    args = parser.parse_args()
    print(compare(args.before, args.after, args.route))
