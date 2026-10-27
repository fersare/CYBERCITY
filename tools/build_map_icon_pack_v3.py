"""Build the high-contrast technical map icon pack.

The map icons are intentionally deterministic vector-like raster assets. They
are rendered large and downsampled so the 38-56px in-game markers keep a clean
silhouette instead of losing thin generated lines.
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "game" / "assets" / "icons" / "nexus_map_v3"
SIZE = 256
SCALE = 4
INK = (239, 249, 247, 255)
INK_SOFT = (205, 225, 222, 255)


def point(value: tuple[float, float]) -> tuple[float, float]:
    return (value[0] * SCALE, value[1] * SCALE)


def line(draw: ImageDraw.ImageDraw, points: list[tuple[float, float]], width: int = 11, fill=INK) -> None:
    draw.line([point(p) for p in points], fill=fill, width=width * SCALE, joint="curve")


def polygon(draw: ImageDraw.ImageDraw, points: list[tuple[float, float]], fill=INK) -> None:
    draw.polygon([point(p) for p in points], fill=fill)


def ellipse(draw: ImageDraw.ImageDraw, box: tuple[float, float, float, float], width: int = 10, fill=INK) -> None:
    draw.ellipse(tuple(v * SCALE for v in box), outline=fill, width=width * SCALE)


def rect(draw: ImageDraw.ImageDraw, box: tuple[float, float, float, float], width: int = 10, fill=INK) -> None:
    draw.rectangle(tuple(v * SCALE for v in box), outline=fill, width=width * SCALE)


def arc(draw: ImageDraw.ImageDraw, box: tuple[float, float, float, float], start: float, end: float, width: int = 9, fill=INK) -> None:
    draw.arc(tuple(v * SCALE for v in box), start=start, end=end, fill=fill, width=width * SCALE)


def make_icon(name: str) -> Image.Image:
    image = Image.new("RGBA", (SIZE * SCALE, SIZE * SCALE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)

    if name == "node_shop":
        line(draw, [(64, 102), (192, 102), (178, 198), (78, 198), (64, 102)], 12)
        line(draw, [(82, 102), (88, 72), (168, 72), (174, 102)], 12)
        line(draw, [(92, 132), (164, 132)], 10)
        line(draw, [(94, 160), (162, 160)], 10)
        line(draw, [(128, 134), (128, 198)], 10)
    elif name == "node_location":
        ellipse(draw, (79, 45, 177, 143), 13)
        polygon(draw, [(80, 122), (128, 212), (176, 122)], INK)
        ellipse(draw, (110, 76, 146, 112), 9, (7, 18, 25, 255))
    elif name == "node_intel":
        line(draw, [(66, 84), (95, 57), (176, 57), (193, 74), (193, 197), (66, 197), (66, 84)], 12)
        line(draw, [(66, 84), (101, 84), (114, 69)], 12)
        ellipse(draw, (92, 113, 164, 163), 10)
        ellipse(draw, (119, 130, 137, 148), 8)
    elif name == "node_faction":
        polygon(draw, [(58, 195), (58, 111), (92, 84), (108, 101), (128, 69), (148, 101), (164, 84), (198, 111), (198, 195)], INK)
        for x in [82, 111, 140, 169]:
            line(draw, [(x, 126), (x, 178)], 9, (7, 18, 25, 255))
        line(draw, [(73, 198), (183, 198)], 11)
    elif name == "node_danger":
        polygon(draw, [(128, 46), (211, 204), (45, 204)], INK)
        line(draw, [(128, 94), (128, 151)], 14, (7, 18, 25, 255))
        ellipse(draw, (119, 170, 137, 188), 1, (7, 18, 25, 255))
    elif name == "node_objective":
        ellipse(draw, (52, 52, 204, 204), 11)
        ellipse(draw, (86, 86, 170, 170), 10)
        ellipse(draw, (114, 114, 142, 142), 1, INK)
        line(draw, [(128, 36), (128, 72)], 11)
        line(draw, [(128, 184), (128, 220)], 11)
        line(draw, [(36, 128), (72, 128)], 11)
        line(draw, [(184, 128), (220, 128)], 11)
    elif name == "node_mission":
        line(draw, [(128, 45), (211, 128), (128, 211), (45, 128), (128, 45)], 12)
        line(draw, [(128, 77), (128, 179)], 12)
        line(draw, [(77, 128), (179, 128)], 12)
        polygon(draw, [(128, 70), (178, 84), (128, 98)], INK)
    elif name == "node_transport":
        rect(draw, (62, 67, 194, 190), 12)
        line(draw, [(62, 108), (194, 108)], 11)
        for x in [84, 128, 172]:
            rect(draw, (x - 12, 80, x + 12, 99), 7)
        ellipse(draw, (82, 169, 108, 195), 8)
        ellipse(draw, (148, 169, 174, 195), 8)
        line(draw, [(46, 206), (210, 206)], 11)
    elif name == "node_fast_travel":
        line(draw, [(47, 128), (95, 80), (143, 128), (95, 176)], 16)
        line(draw, [(113, 128), (161, 80), (209, 128), (161, 176)], 16)
        line(draw, [(45, 128), (211, 128)], 8, INK_SOFT)
    elif name == "node_property":
        polygon(draw, [(52, 112), (128, 52), (204, 112), (204, 202), (52, 202)], INK)
        polygon(draw, [(73, 116), (128, 73), (183, 116)], (7, 18, 25, 255))
        rect(draw, (82, 124, 174, 188), 8, (7, 18, 25, 255))
        for x in [98, 128, 158]:
            line(draw, [(x, 139), (x, 177)], 6, INK)
    elif name == "node_time_event":
        ellipse(draw, (49, 49, 207, 207), 12)
        line(draw, [(128, 77), (128, 128), (165, 150)], 13)
        line(draw, [(128, 32), (128, 51)], 10)
        line(draw, [(128, 205), (128, 224)], 10)
        line(draw, [(32, 128), (51, 128)], 10)
        line(draw, [(205, 128), (224, 128)], 10)
    elif name == "node_crisis":
        polygon(draw, [(143, 38), (70, 128), (117, 128), (97, 218), (186, 112), (136, 112)], INK)
        line(draw, [(64, 72), (44, 52)], 9)
        line(draw, [(192, 72), (212, 52)], 9)
        line(draw, [(64, 184), (44, 204)], 9)
        line(draw, [(192, 184), (212, 204)], 9)
    elif name == "node_travel":
        line(draw, [(55, 184), (91, 148), (119, 163), (153, 111), (201, 75)], 13)
        for x, y in [(55, 184), (91, 148), (119, 163), (153, 111), (201, 75)]:
            ellipse(draw, (x - 13, y - 13, x + 13, y + 13), 8)
    elif name == "node_discovered":
        ellipse(draw, (48, 48, 208, 208), 10)
        arc(draw, (63, 63, 193, 193), 202, 330, 15)
        line(draw, [(128, 128), (181, 82)], 11)
        ellipse(draw, (115, 115, 141, 141), 1, INK)
    elif name == "node_undiscovered":
        line(draw, [(74, 54), (54, 54), (54, 74)], 11)
        line(draw, [(182, 54), (202, 54), (202, 74)], 11)
        line(draw, [(54, 182), (54, 202), (74, 202)], 11)
        line(draw, [(202, 182), (202, 202), (182, 202)], 11)
        arc(draw, (91, 69, 165, 164), 208, 510, 12)
        line(draw, [(128, 171), (128, 187)], 13)
        ellipse(draw, (120, 201, 136, 217), 1, INK)
    elif name == "node_current_position":
        polygon(draw, [(128, 39), (187, 128), (128, 217), (69, 128)], INK)
        polygon(draw, [(128, 71), (153, 128), (128, 185), (103, 128)], (7, 18, 25, 255))
        ellipse(draw, (119, 119, 137, 137), 1, INK)
    else:
        raise ValueError(name)

    return image.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


def main() -> None:
    map_dir = OUT / "map"
    map_dir.mkdir(parents=True, exist_ok=True)
    for name in [
        "node_shop", "node_location", "node_intel", "node_faction", "node_danger", "node_objective",
        "node_mission", "node_transport", "node_fast_travel", "node_property", "node_time_event", "node_crisis",
        "node_travel", "node_discovered", "node_undiscovered", "node_current_position",
    ]:
        make_icon(name).save(map_dir / f"{name}.png", optimize=True)
    print(f"wrote {len(list(map_dir.glob('*.png')))} map icons to {map_dir}")


if __name__ == "__main__":
    main()
