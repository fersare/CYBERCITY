"""Refine surveyed candidate geometry inside bounded pixel corridors.

Reads raster pixels as measurement data, emits ONLY JSON (no image editing).
Never publishes runtime data or invents connections outside a surveyed ribbon.
Failure is explicit: a blocked ribbon requires a new manual survey. A successful
path is still a candidate requiring street, water, grade and sector visual QA.
"""
from __future__ import annotations

import argparse
import copy
import heapq
import json
import math
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageFilter


def main():
    args_parser = argparse.ArgumentParser(description=__doc__)
    args_parser.add_argument("--ribbon", type=int, default=7)
    args = args_parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    source = root / "design/map_v6/candidate"
    destination = root / "design/map_v6/refined_candidate"
    destination.mkdir(parents=True, exist_ok=True)
    routes = json.loads((source / "map_routes.json").read_text(encoding="utf-8"))
    locations = json.loads((source / "locations.json").read_text(encoding="utf-8"))
    with Image.open(root / "game/assets/maps/v6/city_digital_master_candidate_v1.png") as image:
        atlas = image.convert("RGB")
    w, h = atlas.size
    px = atlas.load()
    neighborhood = atlas.convert("L").filter(ImageFilter.MaxFilter(11)).load()
    bounds = {s["sector_id"]: s["global_bounds"] for s in locations["sectors"]}
    graphs = {s["sector_id"]: s for s in routes["sectors"]}

    def pixel(p):
        return round(p[0] / 100 * w), round(p[1] / 100 * h)

    def world(p):
        return [p[0] / w * 100, p[1] / h * 100]

    def local(p, sector):
        b = bounds[sector]
        return [(p[0] / 100 - b[0]) / b[2] * 100, (p[1] / 100 - b[1]) / b[3] * 100]

    def project(node, sector):
        b = bounds[sector]
        return [(b[0] + node["x"] / 100 * b[2]) * 100, (b[1] + node["y"] / 100 * b[3]) * 100]

    @lru_cache(maxsize=600000)
    def cost(x, y):
        if not (2 <= x < w - 2 and 2 <= y < h - 2):
            return math.inf
        r, g, b = px[x, y]
        fill = 0
        for dy in [-1, 0, 1]:
            for dx in [-1, 0, 1]:
                rr, gg, bb = px[x + dx, y + dy]
                fill += 24 <= rr <= 110 and 40 <= gg <= 140 and 50 <= bb <= 180 and bb > gg
        if fill >= 6:
            return math.inf
        if neighborhood[x, y] < 70:
            return math.inf  # Unstructured water/void: cannot use it as a shortcut.
        if r < 24 and g < 48 and b < 72:
            return 1.0
        if r > 100 and g > 115 and b > 130:
            return 2.5  # Painted rail/road center markings may be crossed.
        return 8.0

    nodes = {}
    snapped = {}
    node_failures = []
    for sector, graph in graphs.items():
        for node in graph["nodes"]:
            key = (sector, node["node_id"])
            original = pixel(project(node, sector))
            # Shared road/rail station coordinates use the same snapped frontage.
            if original not in snapped:
                candidates = [(cost(original[0] + dx, original[1] + dy) + math.hypot(dx, dy) * .35,
                               (original[0] + dx, original[1] + dy))
                              for dy in range(-5, 6) for dx in range(-5, 6)]
                score, chosen = min(candidates)
                if math.isinf(score):
                    node_failures.append({"node": list(key), "pixel": original})
                    chosen = original
                snapped[original] = chosen
            nodes[key] = snapped[original]
            node["x"], node["y"] = local(world(nodes[key]), sector)

    def raster_line(a, b):
        steps = max(1, math.ceil(math.hypot(b[0] - a[0], b[1] - a[1]) * 2))
        for i in range(steps + 1):
            yield round(a[0] + (b[0] - a[0]) * i / steps), round(a[1] + (b[1] - a[1]) * i / steps)

    def route(a, b, coarse):
        coarse = [a, *coarse[1:-1], b]
        ribbon = set()
        radius = args.ribbon
        offsets = [(dx, dy) for dy in range(-radius, radius + 1) for dx in range(-radius, radius + 1)
                   if dx * dx + dy * dy <= radius * radius]
        for start, end in zip(coarse, coarse[1:]):
            for x, y in raster_line(start, end):
                ribbon.update((x + dx, y + dy) for dx, dy in offsets)
        queue = [(0.0, 0.0, a)]
        distances = {a: 0.0}
        previous = {}
        expanded = 0
        while queue:
            _, traveled, p = heapq.heappop(queue)
            if traveled > distances[p]:
                continue
            if p == b:
                break
            expanded += 1
            for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1)]:
                q = p[0] + dx, p[1] + dy
                if q not in ribbon:
                    continue
                weight = cost(*q)
                if dx and dy and (math.isinf(cost(p[0] + dx, p[1])) or math.isinf(cost(p[0], p[1] + dy))):
                    continue  # Cannot clip an obstructed corner diagonally.
                candidate = traveled + weight * math.hypot(dx, dy)
                if candidate >= distances.get(q, math.inf):
                    continue
                distances[q] = candidate
                previous[q] = p
                heapq.heappush(queue, (candidate + math.hypot(q[0] - b[0], q[1] - b[1]), candidate, q))
        if b not in distances:
            return None, expanded
        path = [b]
        while path[-1] != a:
            path.append(previous[path[-1]])
        path.reverse()
        # Prune only with obstacle-checked line of sight, not a lossy fit.
        simplified = [path[0]]
        index = 0
        while index < len(path) - 1:
            chosen = index + 1
            for stop in range(index + 2, min(len(path), index + 48)):
                if all(p in ribbon and not math.isinf(cost(*p)) for p in raster_line(path[index], path[stop])):
                    chosen = stop
            simplified.append(path[chosen])
            index = chosen
        return simplified, expanded

    failures = []
    successes = []
    edge_by_id = {}
    for sector, graph in graphs.items():
        for edge in graph["edges"]:
            edge_by_id[edge["edge_id"]] = (edge, sector, (sector, edge["from"]), (sector, edge["to"]))
    for edge in routes["portals"]:
        edge_by_id[edge["portal_id"]] = (edge, None, (edge["from_sector"], edge["from_node"]), (edge["to_sector"], edge["to_node"]))
    for edge_id, (edge, sector, a, b) in edge_by_id.items():
        coarse = [pixel(p) for p in edge["global_points"]]
        path, expanded = route(nodes[a], nodes[b], coarse)
        if path is None:
            failures.append({"edge_id": edge_id, "expanded_pixels": expanded, "status": "RIBBON_BLOCKED_RETRACE_REQUIRED"})
            continue
        edge["global_points"] = [world(p) for p in path]
        if len(path) == 1:
            edge["global_points"] *= 2
        edge["distance"] = max(.01, sum(math.dist(a, b) for a, b in zip(path, path[1:])) / w * 200)
        if sector:
            edge["points"] = [local(p, sector) for p in edge["global_points"]]
        successes.append({"edge_id": edge_id, "status": "PIXEL_REFINED_REQUIRES_VISUAL_REVIEW", "vertices": len(path)})
    for location in locations["locations"]:
        position = nodes[(location["sector_id"], location["road_node"])]
        location["x"], location["y"] = local(world(position), location["sector_id"])
    for line in routes["metro_lines"]:
        rail = [(key, record[0]) for key, record in edge_by_id.items() if record[0].get("metro_line") == line["line_id"]]
        rail.sort(key=lambda pair: int(pair[0].rsplit("_", 1)[1]))
        line["global_points"] = []
        for _, edge in rail:
            line["global_points"].extend(edge["global_points"][1:] if line["global_points"] else edge["global_points"])
        for station in line["global_stations"]:
            name = station["station_id"].removeprefix("station_")
            key = next(key for key in nodes if key[1] == "metro_" + name)
            station["x"], station["y"] = world(nodes[key])
        for segment in line["segments"]:
            segment["points"] = [local(p, segment["sector_id"]) for road_id in segment["road_ids"]
                                 for p in edge_by_id[road_id][0]["global_points"]]
            for station in segment["stations"]:
                name = station["station_id"].removeprefix("local_" + line["line_id"] + "_")
                station["x"], station["y"] = local(world(nodes[(segment["sector_id"], "metro_" + name)]), segment["sector_id"])
    report = {"status": "NOT_APPROVED", "ribbon_radius_pixels": args.ribbon, "node_failures": node_failures,
              "refined": successes, "blocked": failures,
              "limitations": ["Color screening is not a semantic navigation mask.", "Water, road grade and coverage need manual review.",
                              "The generated sector PNGs also need independent route alignment review."]}
    # Failed paths keep their original candidate geometry; never mislabel as valid.
    for name, data in [("map_routes.json", routes), ("locations.json", locations), ("refinement_report.json", report)]:
        (destination / name).write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(json.dumps({"status": report["status"], "refined": len(successes), "blocked": len(failures), "node_failures": len(node_failures)}))
    for item in failures:
        print(item["edge_id"], item["status"])


if __name__ == "__main__":
    main()
