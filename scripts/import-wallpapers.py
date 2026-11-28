#!/usr/bin/env python3
"""Make cosmos-<accent>.jpg from assets/wallpapers/<accent>.jpg.

The supplied pictures are only about 735 pixels wide. Each is cropped to 16:9,
enlarged four times with the Real-ESRGAN model (which rebuilds edges and removes
JPEG blocks instead of just stretching them) and saved at 2560x1440.

Needs torch, spandrel, numpy and Pillow; the "Wallpapers" workflow provides them.
Usage: import-wallpapers.py --model RealESRGAN_x4plus.pth
"""
import argparse
import pathlib

import numpy as np
import torch
from PIL import Image
from spandrel import ModelLoader

ROOT = pathlib.Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets/wallpapers"
OUT = ROOT / "image/config/rootfs/usr/share/wallpapers/vylo"
SIZE = (2560, 1440)
# Where to cut when a picture is taller than 16:9: 0 keeps the top, 1 the bottom.
KEEP = {"indigo": 0.5, "lilac": 0.5, "cyan": 0.45, "rose": 0.85, "amber": 0.5}


def crop(image: Image.Image, keep: float) -> Image.Image:
    width, height = image.size
    tall = round(width * 9 / 16)
    if height > tall:
        top = round((height - tall) * keep)
        return image.crop((0, top, width, top + tall))
    wide = round(height * 16 / 9)
    left = (width - wide) // 2
    return image.crop((left, 0, left + wide, height))


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--model", required=True, type=pathlib.Path)
    args = parser.parse_args()
    model = ModelLoader().load_from_file(args.model).eval()
    for name, keep in KEEP.items():
        image = crop(Image.open(SOURCE / f"{name}.jpg").convert("RGB"), keep)
        pixels = torch.from_numpy(np.asarray(image, np.float32) / 255)
        with torch.inference_mode():
            large = model(pixels.permute(2, 0, 1).unsqueeze(0))
        large = large.squeeze(0).permute(1, 2, 0).clamp(0, 1).numpy()
        result = Image.fromarray((large * 255).round().astype(np.uint8))
        result = result.resize(SIZE, Image.LANCZOS)
        result.save(OUT / f"cosmos-{name}.jpg", quality=93, subsampling=0, optimize=True)
        print(f"wrote cosmos-{name}.jpg from {image.size[0]}x{image.size[1]}")


if __name__ == "__main__":
    main()
