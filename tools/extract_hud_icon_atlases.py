"""Extract the generated v3 HUD icon sheets into clean RGBA runtime assets.

The image generator may return a visible checkerboard instead of a real alpha
channel. This small, deterministic post-process removes the regular bright
checker tiles, preserves the larger technical glyph components, and writes
individual square PNGs with a neutral white tint. The source sheets remain in
art/icons/laminas_v3 for review.
"""

from __future__ import annotations

from collections import deque
from pathlib import Path
from typing import Iterable

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]

SHEETS = (
    {
        "source": ROOT / "art" / "icons" / "laminas_v3" / "icon_sheet_01_map_navigation_v3.png",
        "cols": 4,
        "rows": 4,
        "family": "map",
        "ids": (
            "node_shop",
            "node_location",
            "node_intel",
            "node_faction",
            "node_danger",
            "node_objective",
            "node_mission",
            "node_transport",
            "node_fast_travel",
            "node_property",
            "node_time_event",
            "node_crisis",
            "node_travel",
            "node_discovered",
            "node_undiscovered",
            "node_current_position",
        ),
    },
    {
        "source": ROOT / "art" / "icons" / "laminas_v3" / "icon_sheet_02_nexus_apps_v3.png",
        "cols": 2,
        "rows": 3,
        "family": "apps",
        "ids": (
            "app_missions",
            "app_map",
            "app_news",
            "app_inventory",
            "app_cyberware",
            "app_statistics",
        ),
    },
)


def luminance(pixel: tuple[int, int, int]) -> int:
    return (pixel[0] * 3 + pixel[1] * 6 + pixel[2]) // 10


def components(mask: list[list[bool]]) -> Iterable[tuple[list[tuple[int, int]], tuple[int, int, int, int]]]:
    height = len(mask)
    width = len(mask[0]) if height else 0
    seen = [[False] * width for _ in range(height)]
    for start_y in range(height):
        for start_x in range(width):
            if not mask[start_y][start_x] or seen[start_y][start_x]:
                continue
            seen[start_y][start_x] = True
            queue: deque[tuple[int, int]] = deque([(start_y, start_x)])
            points: list[tuple[int, int]] = []
            left = right = start_x
            top = bottom = start_y
            while queue:
                y, x = queue.popleft()
                points.append((y, x))
                left = min(left, x)
                right = max(right, x)
                top = min(top, y)
                bottom = max(bottom, y)
                for next_y in range(max(0, y - 1), min(height, y + 2)):
                    for next_x in range(max(0, x - 1), min(width, x + 2)):
                        if mask[next_y][next_x] and not seen[next_y][next_x]:
                            seen[next_y][next_x] = True
                            queue.append((next_y, next_x))
            yield points, (left, top, right + 1, bottom + 1)


def keep_component(points: list[tuple[int, int]], bounds: tuple[int, int, int, int], cell_width: int, cell_height: int) -> bool:
    left, top, right, bottom = bounds
    width = right - left
    height = bottom - top
    area = width * height
    fill = len(points) / max(area, 1)
    # Bright checker tiles are compact, almost-square filled components. The
    # generated glyphs are rings, brackets and line segments, so they either
    # span farther or have a much lower fill ratio.
    checker_like = (
        width >= 12
        and height >= 12
        and width <= cell_width * 0.26
        and height <= cell_height * 0.26
        and 0.70 <= fill <= 1.0
        and 0.72 <= width / max(height, 1) <= 1.38
    )
    if checker_like:
        return False
    return len(points) >= 18


def extract_cell(source: Image.Image, rect: tuple[int, int, int, int], destination: Path) -> None:
    cell = source.crop(rect).convert("RGB")
    width, height = cell.size
    pixels = cell.load()
    mask = [[luminance(pixels[x, y]) >= 236 for x in range(width)] for y in range(height)]
    kept = [[False] * width for _ in range(height)]
    for points, bounds in components(mask):
        if not keep_component(points, bounds, width, height):
            continue
        for y, x in points:
            kept[y][x] = True

    alpha = Image.new("L", (width, height), 0)
    alpha_pixels = alpha.load()
    for y in range(height):
        for x in range(width):
            if kept[y][x]:
                alpha_pixels[x, y] = 255

    bounds = alpha.getbbox()
    if bounds is None:
        raise RuntimeError(f"no glyph detected in {destination.name}")

    output = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    glyph = Image.new("RGBA", (width, height), (236, 246, 250, 0))
    glyph.putalpha(alpha)
    glyph.thumbnail((198, 198), Image.Resampling.LANCZOS)
    output.alpha_composite(glyph, ((256 - glyph.width) // 2, (256 - glyph.height) // 2))
    destination.parent.mkdir(parents=True, exist_ok=True)
    output.save(destination, optimize=True)


def extract_sheet(sheet: dict) -> int:
    source_path: Path = sheet["source"]
    if not source_path.exists():
        raise FileNotFoundError(source_path)
    source = Image.open(source_path).convert("RGB")
    cols = int(sheet["cols"])
    rows = int(sheet["rows"])
    ids = tuple(sheet["ids"])
    output_root = ROOT / "game" / "assets" / "icons" / "nexus_map_v2" / str(sheet["family"])
    count = 0
    for index, icon_id in enumerate(ids):
        col = index % cols
        row = index // cols
        left = round(source.width * col / cols)
        top = round(source.height * row / rows)
        right = round(source.width * (col + 1) / cols)
        bottom = round(source.height * (row + 1) / rows)
        extract_cell(source, (left, top, right, bottom), output_root / f"{icon_id}.png")
        count += 1
    return count


def main() -> None:
    total = sum(extract_sheet(sheet) for sheet in SHEETS)
    print(f"EXTRACTED: {total} Nexus/map RGBA icons")


if __name__ == "__main__":
    main()
