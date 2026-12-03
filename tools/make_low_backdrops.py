"""Rebuild the half-resolution landscape paintings used by Low graphics mode."""
from pathlib import Path

from PIL import Image

backdrops = Path(__file__).resolve().parents[1] / "assets/backdrops"
for original in sorted(backdrops.glob("*.webp")):
    if original.stem.endswith("_low"):
        continue
    with Image.open(original) as image:
        small = image.resize((image.width // 2, image.height // 2), Image.Resampling.LANCZOS)
        small.save(original.with_stem(original.stem + "_low"), quality=86, method=6)
