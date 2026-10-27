"""Read-only geometric screening of generated tiles against an atlas.

No images are created/edited/exported. Correlation is a screening aid, not
proof of street continuity: landmarks and traversable roads require review.
"""
from __future__ import annotations

import argparse
import json
import math
from pathlib import Path

from PIL import Image, ImageFilter


def normalized(values):
    average = sum(values) / len(values)
    centered = [v - average for v in values]
    norm = math.sqrt(sum(v * v for v in centered))
    return [v / max(norm, 1e-9) for v in centered]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("master", type=Path)
    parser.add_argument("tile", type=Path)
    parser.add_argument("--bounds", nargs=4, type=float, required=True,
                        metavar=("X", "Y", "W", "H"))
    args = parser.parse_args()
    # Filtering/resampling is in-memory analysis only; source files untouched.
    with Image.open(args.master) as source:
        atlas = source.convert("L").resize((384, 384)).filter(ImageFilter.BoxBlur(2))
    with Image.open(args.tile) as source:
        tile_size = source.size
        sample = source.convert("L").resize((48, 48)).filter(ImageFilter.BoxBlur(0.7))
    target = normalized([sample.getpixel((x, y)) for y in range(48) for x in range(48)])
    pixels = atlas.load()
    grid = [(x / 47, y / 47) for y in range(48) for x in range(48)]

    def score(bounds):
        bx, by, bw, bh = bounds
        if bx < 0 or by < 0 or bx+bw > 1.00001 or by+bh > 1.00001:
            return -2.0
        values = [pixels[min(383, round((bx+x*bw)*383)),
                         min(383, round((by+y*bh)*383))] for x, y in grid]
        return sum(a*b for a, b in zip(target, normalized(values)))

    expected = tuple(args.bounds)
    best = (score(expected), expected)
    for dx in [-.08, -.04, 0, .04, .08]:
        for dy in [-.04, 0, .04]:
            for dw in [-.08, -.04, 0, .04, .08, .12]:
                for dh in [-.04, 0, .04, .08]:
                    bounds = (expected[0]+dx, expected[1]+dy,
                              expected[2]+dw, expected[3]+dh)
                    result = score(bounds)
                    if result > best[0]: best = (result, bounds)
    coarse = best[1]
    for dx in [-.02, 0, .02]:
        for dy in [-.02, 0, .02]:
            for dw in [-.02, 0, .02]:
                for dh in [-.02, 0, .02]:
                    bounds = (coarse[0]+dx, coarse[1]+dy,
                              coarse[2]+dw, coarse[3]+dh)
                    result = score(bounds)
                    if result > best[0]: best = (result, bounds)
    print(json.dumps({"tile": str(args.tile), "size": tile_size,
        "expected_bounds": expected, "expected_correlation": round(score(expected), 4),
        "best_bounds": [round(v, 4) for v in best[1]],
        "best_correlation": round(best[0], 4),
        "warning": "Not an acceptance test: inspect streets, bridges and landmarks."}))


if __name__ == "__main__":
    main()
