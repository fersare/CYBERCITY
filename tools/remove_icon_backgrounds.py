"""Create tightly cropped RGBA runtime icons from the approved icon exports.

The source artwork stays in ``art``. This utility removes only the connected
dark card/background around each isolated asset; it never crops from a sheet.
"""

from __future__ import annotations

from collections import deque
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageFilter


ROOT = Path(__file__).resolve().parents[1]
ICON_ROOT = ROOT / "game" / "assets" / "icons"


def _components(mask: np.ndarray) -> list[list[tuple[int, int]]]:
    height, width = mask.shape
    seen = np.zeros_like(mask, dtype=bool)
    found: list[list[tuple[int, int]]] = []
    for start_y, start_x in zip(*np.where(mask & ~seen)):
        if seen[start_y, start_x]:
            continue
        points: list[tuple[int, int]] = []
        queue = [(int(start_y), int(start_x))]
        seen[start_y, start_x] = True
        for y, x in queue:
            points.append((y, x))
            for next_y in range(max(0, y - 1), min(height, y + 2)):
                for next_x in range(max(0, x - 1), min(width, x + 2)):
                    if mask[next_y, next_x] and not seen[next_y, next_x]:
                        seen[next_y, next_x] = True
                        queue.append((next_y, next_x))
        found.append(points)
    return found


def _fill_holes(mask: np.ndarray) -> np.ndarray:
    height, width = mask.shape
    inverse = ~mask
    outside = np.zeros_like(mask, dtype=bool)
    queue: deque[tuple[int, int]] = deque()
    for x in range(width):
        for y in (0, height - 1):
            if inverse[y, x] and not outside[y, x]:
                outside[y, x] = True
                queue.append((y, x))
    for y in range(height):
        for x in (0, width - 1):
            if inverse[y, x] and not outside[y, x]:
                outside[y, x] = True
                queue.append((y, x))
    while queue:
        y, x = queue.popleft()
        for next_y, next_x in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
            if 0 <= next_y < height and 0 <= next_x < width:
                if inverse[next_y, next_x] and not outside[next_y, next_x]:
                    outside[next_y, next_x] = True
                    queue.append((next_y, next_x))
    return ~outside


def isolate_icon(source: Path, destination: Path) -> None:
    image = Image.open(source).convert("RGB")
    width, height = image.size
    margin_x = max(5, round(width * 0.09))
    margin_y = max(5, round(height * 0.09))
    image = image.crop((margin_x, margin_y, width - margin_x, height - margin_y))

    pixels = np.asarray(image).astype(np.int16)
    luminance = pixels.mean(axis=2)
    saturation = pixels.max(axis=2) - pixels.min(axis=2)
    strong_foreground = (luminance > 78) | ((saturation > 26) & (luminance > 24))
    strong_foreground[:3] = False
    strong_foreground[-3:] = False
    strong_foreground[:, :3] = False
    strong_foreground[:, -3:] = False

    joined = np.asarray(
        Image.fromarray(strong_foreground.astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(11))
    ) > 0
    kept = np.zeros_like(joined)
    for points in _components(joined):
        if len(points) < 120:
            continue
        for y, x in points:
            kept[y, x] = True

    mask = Image.fromarray(kept.astype(np.uint8) * 255)
    mask = mask.filter(ImageFilter.MaxFilter(19)).filter(ImageFilter.MinFilter(17))
    filled = _fill_holes(np.asarray(mask) > 127)
    alpha = Image.fromarray(filled.astype(np.uint8) * 255).filter(ImageFilter.GaussianBlur(0.7))

    output = image.convert("RGBA")
    output.putalpha(alpha)
    bounds = alpha.getbbox()
    if bounds is None:
        raise RuntimeError(f"No foreground detected in {source}")
    padding = 5
    left = max(0, bounds[0] - padding)
    top = max(0, bounds[1] - padding)
    right = min(output.width, bounds[2] + padding)
    bottom = min(output.height, bounds[3] + padding)
    output = output.crop((left, top, right, bottom))
    destination.parent.mkdir(parents=True, exist_ok=True)
    output.save(destination, optimize=True)


def main() -> None:
    targets = [Path(value) for value in sys.argv[1:]]
    if not targets:
        targets = sorted(ICON_ROOT.rglob("*.png"))
    for source in targets:
        source = source if source.is_absolute() else ROOT / source
        isolate_icon(source, source)
    print(f"Isolated {len(targets)} icons with RGBA transparency")


if __name__ == "__main__":
    main()
