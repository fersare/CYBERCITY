"""Create sector views that stay visually coherent with the global v3 map."""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageEnhance, ImageOps


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "game" / "assets" / "maps" / "global_city_v3_flat_signal.png"
RUNTIME = ROOT / "game" / "assets" / "maps"
ARCHIVE = ROOT / "art" / "maps" / "sectors_v3"
TARGET_SIZE = (941, 1672)

# Each crop keeps the same geographic quadrant as the global anchors:
# corporate NW, street NE, industrial SW and port SE.
SECTORS = {
    "sector_corporate_v3_flat_signal": ((0, 0, 470, 836), (0.92, 0.98, 1.0)),
    "sector_commercial_residential_v3_flat_signal": ((471, 0, 941, 836), (0.92, 1.0, 0.98)),
    "sector_industrial_working_v3_flat_signal": ((0, 836, 470, 1672), (1.0, 0.96, 0.84)),
    "sector_port_utilities_v3_flat_signal": ((471, 836, 941, 1672), (0.91, 0.91, 1.0)),
}


def main() -> None:
    ARCHIVE.mkdir(parents=True, exist_ok=True)
    RUNTIME.mkdir(parents=True, exist_ok=True)
    with Image.open(SOURCE).convert("RGB") as source:
        for asset_id, (box, tint) in SECTORS.items():
            crop = source.crop(box)
            crop = ImageOps.fit(crop, TARGET_SIZE, method=Image.Resampling.LANCZOS)
            crop = ImageEnhance.Contrast(crop).enhance(1.08)
            crop = ImageEnhance.Brightness(crop).enhance(0.94)
            tone = Image.new("RGB", TARGET_SIZE, tuple(int(channel * 255) for channel in tint))
            crop = Image.blend(crop, Image.blend(crop, tone, 0.16), 0.34)
            crop.save(ARCHIVE / f"{asset_id}_source.png", format="PNG", optimize=True)
            crop.save(RUNTIME / f"{asset_id}.png", format="PNG", optimize=True)
            print(f"wrote {asset_id}.png {TARGET_SIZE[0]}x{TARGET_SIZE[1]}")


if __name__ == "__main__":
    main()
