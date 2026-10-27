"""Read-only raster screening of authored paths; never edits or exports images.

Filled blue-gray footprint runs are suspect, not proof of collision. The atlas
has no semantic navigation mask, so visual review remains mandatory. This report
must NOT approve roads automatically, and a passing graph test is not art QA.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
from pathlib import Path

from PIL import Image


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report", type=Path)
    parser.add_argument("--network", type=Path)
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    raster = root / "game/assets/maps/v6/city_digital_master_candidate_v1.png"
    catalog_path = args.network or root / "game/content/definitions/map_routes.json"
    catalog = json.loads(catalog_path.read_text(encoding="utf-8-sig"))
    with Image.open(raster) as source:
        atlas = source.convert("RGB")
    pixels = atlas.load()
    width, height = atlas.size

    def footprint(x, y):
        if not (1 <= x < width - 1 and 1 <= y < height - 1):
            return False
        count = 0
        for dy in [-1, 0, 1]:
            for dx in [-1, 0, 1]:
                r, g, b = pixels[x + dx, y + dy]
                count += 25 <= r <= 105 and 40 <= g <= 140 and 50 <= b <= 180 and b > g
        return count >= 7

    suspects = []
    total_points = 0
    total_samples = 0
    edges = [edge for graph in catalog["sectors"] for edge in graph["edges"]] + catalog["portals"]
    for edge in edges:
        if edge.get("transport_kind") == "rail":
            continue  # Rail copies are reviewed against the same surveyed corridor.
        points = edge["global_points"]
        total_points += len(points)
        runs = []
        run = []
        for a, b in zip(points, points[1:]):
            ax, ay = a[0] / 100 * width, a[1] / 100 * height
            bx, by = b[0] / 100 * width, b[1] / 100 * height
            steps = max(1, math.ceil(math.hypot(bx - ax, by - ay) * 2))
            for i in range(steps):
                x = min(width - 1, max(0, round(ax + (bx - ax) * i / steps)))
                y = min(height - 1, max(0, round(ay + (by - ay) * i / steps)))
                total_samples += 1
                if footprint(x, y):
                    run.append([x, y])
                else:
                    if len(run) >= 8:
                        runs.append({"start_px": run[0], "end_px": run[-1], "samples": len(run)})
                    run = []
        if len(run) >= 8:
            runs.append({"start_px": run[0], "end_px": run[-1], "samples": len(run)})
        if runs:
            suspects.append({"edge_id": edge.get("edge_id", edge.get("portal_id")), "suspect_runs": runs})
    report = {"status": "REQUIRES_VISUAL_REVIEW", "atlas_sha256": hashlib.sha256(raster.read_bytes()).hexdigest(),
              "network_sha256": hashlib.sha256(catalog_path.read_bytes()).hexdigest(),
              "edge_records": len(edges), "surface_segments": sum(e.get("transport_kind") != "rail" and not e.get("edge_id", "").startswith("access_") for e in edges),
              "authored_points": total_points, "samples": total_samples,
              "suspect_edges": len(suspects), "suspects": suspects,
              "limitations": ["No semantic water/land mask exists.", "Heuristic may flag markings and miss dark buildings.",
                              "Does not prove street coverage, road widths, sector consistency or metro access."]}
    if args.report:
        args.report.parent.mkdir(parents=True, exist_ok=True)
        args.report.write_text(json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(json.dumps({k: report[k] for k in ["status", "edge_records", "surface_segments", "authored_points", "samples", "suspect_edges"]}))
    for item in suspects:
        print(item["edge_id"], item["suspect_runs"][:3])


if __name__ == "__main__":
    main()
