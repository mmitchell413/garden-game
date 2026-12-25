#!/usr/bin/env python3
"""Paints the pictures of the varieties by giving the plant sheet's pictures other colors.

    python3 tools/icons/recolor_varieties.py

Writes assets/ui/varieties.png: cells of 128 pixels, seven in a row, in the order of VARIETY_IDS
in src/ui/tool_icons.gd. Needs Pillow and numpy.
"""
import colorsys
import re
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
CELL = 128
ACROSS = 7

# Variety -> plant, the range of hues to change in degrees, the least saturation and
# brightness that count, and the new colors from shadow over middle to light.
PAINTS = {
    "red_velvet": ("snapdragon", (320, 30), 0.13, 0.35, ("4d0718", "a01a35", "dd6070")),
    "snow_dragon": ("snapdragon", (320, 30), 0.13, 0.35, ("a9aa9d", "eeece2", "fffefa")),
    "midnight_ear": ("corn", (28, 51), 0.45, 0.45, ("1d2350", "44519a", "a3b0e4")),
    "violet_taper": ("carrot", (8, 42), 0.5, 0.3, ("3b1746", "7b3f8c", "c698cf")),
    "milk_moon": ("pumpkin", (8, 42), 0.5, 0.25, ("a08e6c", "eadfc3", "fffaea")),
    "rusty_crown": ("sunflower", (38, 56), 0.5, 0.62, ("5c1c12", "ac4425", "e58a55")),
    "candle_flame": ("tulip", (340, 25), 0.35, 0.25, ("b59a6c", "f4e6c2", "fffbea")),
    "amber_thimble": ("raspberry", (335, 22), 0.4, 0.25, ("9a5312", "eda535", "ffe19a")),
    "cocoa_bell": ("bell_pepper", (335, 22), 0.4, 0.2, ("25100e", "68382c", "c08a72")),
    "white_ribbon": ("sweet_pea", (255, 325), 0.12, 0.35, ("a5a2b4", "efedf3", "ffffff")),
    "dragon_blush": ("snapdragon", (320, 30), 0.13, 0.35, ("c97f93", "f7bccb", "fff0f3")),
    "starlit_ear": ("corn", (28, 51), 0.45, 0.45, ("1d2350", "44519a", "a3b0e4")),
    "harlequin_squash": ("zucchini", (60, 150), 0.12, 0.1, ("a5520f", "ee9434", "ffd08a")),
    "warm_ember": ("hot_chili", (335, 22), 0.4, 0.2, ("9a4708", "f08c2c", "ffd08e")),
    "halo_crown": ("sunflower", (38, 56), 0.5, 0.62, ("5c1c12", "ac4425", "e58a55")),
    "lilac_ribbon": ("sweet_pea", (255, 325), 0.12, 0.35, ("a5a2b4", "f3f1f7", "ffffff")),
}
# Red flames up the middle of each petal: foot, tip and width of every one.
FLAMES = [((62, 88), (60, 22), 17), ((37, 80), (39, 27), 9), ((87, 80), (86, 27), 9)]


def hexed(color):
    return np.array([int(color[i:i + 2], 16) for i in (0, 2, 4)], float)


def smooth(low, high, x):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def repaint(cell, hues, least_saturation, least_value, ramp):
    rgb = np.asarray(cell.convert("RGB"), float) / 255
    value = rgb.max(-1)
    chroma = value - rgb.min(-1)
    saturation = chroma / np.maximum(value, 1e-6)
    hue = np.array([[colorsys.rgb_to_hsv(*p)[0] * 360 for p in row] for row in rgb])
    low, high = hues
    middle = (low + ((high - low) % 360) / 2) % 360
    half = ((high - low) % 360) / 2
    away = np.abs((hue - middle + 180) % 360 - 180)
    mask = (1 - smooth(half - 3, half + 4, away)) * smooth(least_saturation - 0.08, least_saturation + 0.04, saturation)
    mask *= smooth(least_value - 0.1, least_value + 0.05, value)
    light = rgb @ np.array([0.3, 0.55, 0.15])
    solid = (mask > 0.6) & (np.asarray(cell)[..., 3] > 200)
    dark, mid, bright = np.percentile(light[solid], (3, 50, 99))
    share = np.interp(light, (dark, mid, bright), (0, 0.5, 1))[..., None]
    a, b, c = (hexed(color) for color in ramp)
    painted = np.where(share < 0.5, a + (b - a) * share * 2, b + (c - b) * (share * 2 - 1))
    mask = mask[..., None]
    return mask, rgb * 255 * (1 - mask) + painted * mask


def flames(cell, mask, rgb):
    drawn = Image.new("L", cell.size)
    pen = ImageDraw.Draw(drawn)
    for foot, tip, width in FLAMES:
        side = width / 2
        belly = (foot[0] * 0.55 + tip[0] * 0.45, foot[1] * 0.55 + tip[1] * 0.45)
        pen.polygon([(foot[0] - side * 0.7, foot[1]), (belly[0] - side, belly[1]), tip, (belly[0] + side, belly[1]), (foot[0] + side * 0.7, foot[1])], fill=235)
    shape = np.asarray(drawn.filter(ImageFilter.GaussianBlur(1.6)), float)[..., None] / 255 * mask
    return rgb * (1 - shape) + np.asarray(cell.convert("RGB"), float) * shape


def patterned(name, cell, mask, rgb):
    """Lets some of the plant's own colors through again."""
    y, x = np.mgrid[0:CELL, 0:CELL]
    old = np.asarray(cell.convert("RGB"), float)
    if name == "starlit_ear":
        # Kernels lie in rows along the ear, which leans to the right.
        along, across = (x * 0.55 - y * 0.83), (x * 0.83 + y * 0.55)
        spots = np.random.default_rng(5).random((64, 64)) < 0.55
        keep = spots[(along // 7).astype(int) % 64, (across // 8).astype(int) % 64].astype(float)
    elif name == "halo_crown":
        keep = smooth(33, 42, np.hypot(x - 64, y - 54))
    elif name == "harlequin_squash":
        keep = smooth(-0.2, 0.3, np.sin((x * 0.72 + y * 0.69) / 3.6))
    elif name == "lilac_ribbon":
        inside = Image.fromarray((mask[..., 0] * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(4))
        keep = 1 - smooth(0.62, 0.92, np.asarray(inside, float) / 255)
    else:
        return rgb
    keep = keep[..., None] * mask
    return rgb * (1 - keep) + old * keep


def main():
    source = (ROOT / "src/ui/tool_icons.gd").read_text()
    plants = re.findall(r'"(\w+)"', re.search(r"PLANT_IDS := \[(.*?)\]", source, re.S)[1])
    order = re.findall(r'"(\w+)"', re.search(r"VARIETY_IDS := \[(.*?)\]", source, re.S)[1])
    sheet = Image.open(ROOT / "assets/ui/plants.png")
    made = Image.new("RGBA", (CELL * ACROSS, CELL * -(-len(order) // ACROSS)))
    for number, name in enumerate(order):
        plant, *paint = PAINTS[name]
        place = plants.index(plant)
        x, y = place % ACROSS * CELL, place // ACROSS * CELL
        cell = sheet.crop((x, y, x + CELL, y + CELL))
        mask, rgb = repaint(cell, *paint)
        if name == "candle_flame":
            rgb = flames(cell, mask, rgb)
        rgb = patterned(name, cell, mask, rgb)
        alpha = np.asarray(cell)[..., 3:]
        rgb = np.where(alpha > 0, rgb, 0)
        picture = Image.fromarray(np.concatenate([np.clip(rgb, 0, 255), alpha], -1).astype(np.uint8), "RGBA")
        made.paste(picture, (number % ACROSS * CELL, number // ACROSS * CELL))
    made.save(ROOT / "assets/ui/varieties.png")


if __name__ == "__main__":
    main()
