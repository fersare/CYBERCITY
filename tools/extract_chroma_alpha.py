"""Convert green-screen image-generation outputs into clean RGBA game assets."""

from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image


def extract(source: Path, destination: Path, padding: int = 10) -> None:
    image = Image.open(source).convert("RGB")
    pixels = np.asarray(image).astype(np.float32)
    red, green, blue = np.moveaxis(pixels, 2, 0)
    dominance = green - np.maximum(red, blue)

    keyed = (green > 120.0) & (dominance > 42.0)
    alpha = np.full(red.shape, 255.0, dtype=np.float32)
    # Generated green screens vary slightly. Dominance above 190 is certain
    # background; the 60..190 band preserves antialiased hair/body edges.
    alpha[keyed] = np.clip((190.0 - dominance[keyed]) / 130.0 * 255.0, 0.0, 255.0)

    # Undo the green contribution on antialiased edge pixels.
    opacity = np.maximum(alpha / 255.0, 0.02)
    corrected = pixels.copy()
    corrected[..., 0] = red / opacity
    corrected[..., 2] = blue / opacity
    corrected[..., 1] = (green - (1.0 - opacity) * 255.0) / opacity
    corrected = np.clip(corrected, 0.0, 255.0).astype(np.uint8)

    rgba = np.dstack([corrected, alpha.astype(np.uint8)])
    output = Image.fromarray(rgba, "RGBA")
    bounds = output.getchannel("A").getbbox()
    if bounds is None:
        raise RuntimeError(f"No foreground found in {source}")
    left = max(0, bounds[0] - padding)
    top = max(0, bounds[1] - padding)
    right = min(output.width, bounds[2] + padding)
    bottom = min(output.height, bounds[3] + padding)
    destination.parent.mkdir(parents=True, exist_ok=True)
    output.crop((left, top, right, bottom)).save(destination, optimize=True)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    extract(args.source, args.destination)


if __name__ == "__main__":
    main()
