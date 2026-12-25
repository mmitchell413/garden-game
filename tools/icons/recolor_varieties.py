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
W = ("b3a792", "f3ead8", "fffdf6")
PAINTS |= {
    "sun_beet": ("beet", (325, 25), 0.3, 0.12, ("8a4a0c", "e8a22c", "ffe08a")),
    "rosy_globe": ("turnip", (290, 48), 0.08, 0.35, ("7a1230", "d2405f", "f7a6b2")),
    "blue_nugget": ("potato", (15, 65), 0.2, 0.2, ("20204f", "4b4d94", "a5a8dc")),
    "ruby_lamp": ("onion", (5, 65), 0.2, 0.2, ("4d0f30", "9c3763", "e0a0bd")),
    "stained_glass": ("chard", (335, 25), 0.35, 0.3, ("b0650a", "f4b52c", "fff0a0")),
    "purple_plume": ("kale", (50, 160), 0.08, 0.05, ("2c1433", "6f4577", "c9a3cc")),
    "garnet_globe": ("cabbage", (45, 110), 0.12, 0.1, ("3c1238", "8f4a7e", "e6bcd6")),
    "violet_cloud": ("cauliflower", (25, 57), 0.05, 0.62, ("5b2c80", "a670cc", "e6ccf6")),
    "plum_bud": ("broccoli", (45, 125), 0.12, 0.05, ("2f1440", "7a4a8c", "c9a2d6")),
    "purple_velvet": ("basil", (45, 110), 0.12, 0.05, ("2a0f2c", "6d3a68", "bf93b8")),
    "gold_bar": ("zucchini", (50, 150), 0.12, 0.08, ("a5690c", "f2bb2c", "ffeca0")),
    "purple_quill": ("bush_bean", (45, 110), 0.12, 0.1, ("321248", "71418c", "c5a0da")),
    "ivory_egg": ("eggplant", (270, 335), 0.1, 0.08, W),
    "scarlet_spire": ("okra", (38, 110), 0.12, 0.1, ("5c0f1c", "b83540", "ee9c94")),
    "little_sun": ("hot_chili", (335, 22), 0.4, 0.2, ("b07608", "fbd030", "fff4ac")),
    "night_sky": ("watermelon", (42, 110), 0.12, 0.08, ("10281a", "234d2e", "5d8f5e")),
    "snowberry": ("strawberry", (340, 26), 0.35, 0.3, ("c9a99c", "f8ebe0", "fffdf8")),
    "green_glass": ("grape", (270, 345), 0.12, 0.1, ("6f8a34", "bfd67a", "f2facc")),
    "pink_pearl": ("blueberry", (190, 260), 0.1, 0.1, ("9c3454", "ee8aa6", "ffdbe2")),
    "red_moon": ("banana", (24, 66), 0.3, 0.3, ("5c1a18", "b04a3c", "eda68c")),
    "apricot_cream": ("calendula", (5, 52), 0.35, 0.4, ("c4753c", "fbc48e", "fff0d8")),
    "black_cherry": ("nasturtium", (350, 52), 0.35, 0.3, ("2c060e", "701a2a", "c06a6c")),
    "midnight_face": ("pansy", (235, 305), 0.12, 0.05, ("120c1c", "3b2c50", "8d7ea6")),
    "burgundy_button": ("bachelors_button", (205, 275), 0.12, 0.08, ("3c0a20", "932c50", "e298ac")),
    "peach_trumpet": ("daffodil", (43, 72), 0.2, 0.5, W),
    "pinstripe": ("crocus", (245, 315), 0.1, 0.15, ("b0a6bc", "f3eff5", "ffffff")),
    "snow_cone": ("echinacea", (325, 9), 0.12, 0.35, W),
    "white_mist": ("lavender", (240, 310), 0.1, 0.15, ("a9a5ae", "efecea", "ffffff")),
    "apricot_tower": ("foxglove", (300, 12), 0.12, 0.2, ("bd6440", "f8b48e", "fff0e0")),
    "midnight_tower": ("hollyhock", (325, 18), 0.12, 0.3, ("1e0a16", "4c2038", "a07c90")),
    "rainbow_ear": ("corn", (28, 51), 0.45, 0.45, ("1d2350", "44519a", "a3b0e4")),
    "moonstripe": ("zucchini", (50, 150), 0.12, 0.08, W),
    "two_tone": ("zucchini", (50, 150), 0.12, 0.08, ("a5690c", "f2bb2c", "ffeca0")),
    "zebra_egg": ("eggplant", (270, 335), 0.1, 0.08, W),
    "blushberry": ("strawberry", (340, 26), 0.35, 0.3, ("cc7468", "f9b0a8", "ffeae4")),
    "peach_thimble": ("raspberry", (335, 22), 0.4, 0.25, ("bd5f3c", "f9a883", "ffe4d0")),
    "rose_glass": ("grape", (270, 345), 0.12, 0.1, ("7a1c34", "cf5a70", "f8bcc2")),
    "painted_face": ("pansy", (235, 305), 0.12, 0.05, ("22092a", "54285e", "a074a8")),
    "mulberry_tower": ("hollyhock", (325, 18), 0.12, 0.3, ("4a0f2e", "963a68", "dc9cba")),
    "frilly_buttons": ("brussels", (45, 125), 0.12, 0.05, ("3a1638", "8c4a84", "dca8d2")),
    "lime_cloud": ("cauliflower", (25, 57), 0.05, 0.62, ("5f8a14", "b6da48", "eefaa2")),
    "storm_cloud": ("cauliflower", (25, 57), 0.05, 0.62, ("5b2c80", "a670cc", "e6ccf6")),
    "walking_onion": ("green_onion", (20, 58), 0.02, 0.4, ("6a1a34", "bd5a74", "f6c0c8")),
    "curly_globe": ("cabbage", (45, 110), 0.12, 0.1, ("1f4a26", "74a85a", "d6ee9c")),
}
# The sprouts on their stalk: middle and size.
SPROUTS = [(56, 47, 13), (40, 69, 14), (22, 95, 12), (54, 94, 15), (71, 64, 15), (69, 86, 10), (84, 57, 9), (48, 114, 11)]
# A second part of the same plant with a color of its own.
SECOND = {
    "peach_trumpet": ((15, 42), 0.35, 0.4, ("c8603c", "f8a880", "ffdcc4")),
    "snowberry": ((36, 54), 0.4, 0.5, ("a81e2c", "d8353f", "ee6a6a")),
}
KERNELS = ("3f4a86", "c23a4a", "f3e6cc", "8a4a9a", "ea8a3a", "f0cf56")
# Pictures with wavy edges: how far they wander and how long a wave is, in pixels.
WAVES = {"frilly_buttons": (0.9, 9.0), "curly_globe": (1.7, 12.0)}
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


def ruffled(cell, far, long):
    y, x = np.mgrid[0:CELL, 0:CELL]
    turn = 2 * np.pi / long
    left = np.clip(x + far * np.sin(y * turn) + far * 0.5 * np.sin(y * turn * 0.6 + x * 0.1), 0, CELL - 1)
    top = np.clip(y + far * np.sin(x * turn) + far * 0.5 * np.sin(x * turn * 0.6 + y * 0.1), 0, CELL - 1)
    old = np.asarray(cell, float)
    old = np.concatenate([old[..., :3] * old[..., 3:] / 255, old[..., 3:]], -1)
    a, b = np.floor(left).astype(int), np.floor(top).astype(int)
    c, d = np.minimum(a + 1, CELL - 1), np.minimum(b + 1, CELL - 1)
    across, down = (left - a)[..., None], (top - b)[..., None]
    new = (old[b, a] * (1 - across) + old[b, c] * across) * (1 - down) + (old[d, a] * (1 - across) + old[d, c] * across) * down
    new[..., :3] = new[..., :3] * 255 / np.maximum(new[..., 3:], 1)
    return Image.fromarray(np.clip(new, 0, 255).astype(np.uint8), "RGBA")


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
        inside = Image.fromarray((mask[..., 0] * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(6))
        keep = 1 - smooth(0.62, 0.92, np.asarray(inside, float) / 255)
    elif name == "frilly_buttons":
        # Purple in the heart of each sprout, and green leaves.
        keep = np.ones((CELL, CELL))
        for left, top, size in SPROUTS:
            keep = np.minimum(keep, smooth(0.35, 0.85, np.hypot(x - left, y - top) / size))
    elif name == "storm_cloud":
        lime = repaint(cell, *PAINTS["lime_cloud"][1:])[1]
        share = smooth(20, 44, np.hypot(x - 60, y - 48))[..., None] * mask
        return rgb * (1 - share) + lime * share
    elif name == "zebra_egg":
        keep = smooth(-0.1, 0.35, np.sin((x * 0.75 + y * 0.66) / 2.5))
    elif name == "moonstripe":
        keep = smooth(0.0, 0.4, np.sin((x * 0.72 + y * 0.69) / 2.2))
    elif name == "two_tone":
        keep = smooth(-9, 9, x - y)
    elif name == "plum_bud":
        keep = smooth(68, 80, y)
    elif name == "pinstripe":
        keep = 0.85 * smooth(0.45, 0.85, np.sin(np.arctan2(x - 62, 118 - y) * 34))
    elif name == "rainbow_ear":
        along, across = (x * 0.55 - y * 0.83), (x * 0.83 + y * 0.55)
        kinds = np.random.default_rng(9).integers(0, len(KERNELS), (64, 64))
        kind = kinds[(along // 7).astype(int) % 64, (across // 8).astype(int) % 64]
        light = old.mean(-1, keepdims=True)
        flat = Image.fromarray(np.array([hexed(color) for color in KERNELS])[kind].astype(np.uint8))
        paint = np.asarray(flat.filter(ImageFilter.GaussianBlur(1.1)), float) * (0.45 + light / 255 * 0.85)
        return rgb * (1 - mask) + np.clip(paint, 0, 255) * mask
    elif name == "stained_glass":
        pink = rgb * (1.0, 0.62, 2.4)
        share = (1 - smooth(48, 80, y))[..., None] * mask
        return rgb * (1 - share) + np.clip(pink, 0, 255) * share
    elif name == "painted_face":
        # Gold where the dark of a petal ends.
        inside = cell.getchannel("A").filter(ImageFilter.GaussianBlur(6))
        edge = (1 - smooth(0.78, 0.97, np.asarray(inside, float) / 255))[..., None] * mask
        light = old.mean(-1, keepdims=True) / 255
        return rgb * (1 - edge) + np.clip(hexed("f6c23a") * (0.55 + light * 0.8), 0, 255) * edge
    elif name == "night_sky":
        drawn = Image.new("L", (CELL * 4, CELL * 4))
        pen = ImageDraw.Draw(drawn)
        random = np.random.default_rng(3)
        for i in range(46):
            left, top = random.uniform(6, 118, 2)
            size = 8 if i == 0 else random.uniform(1.1, 2.4)
            if i == 0:
                left, top = 46, 40
            pen.ellipse([(left - size) * 4, (top - size) * 4, (left + size) * 4, (top + size) * 4], fill=255)
        spots = np.asarray(drawn.resize((CELL, CELL), Image.LANCZOS), float)[..., None] / 255 * mask
        return rgb * (1 - spots) + hexed("f9dc55") * spots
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
        if name == "walking_onion":
            # Upside down, its bulbs are at the top and their roots become shoots.
            cell = cell.rotate(180)
        if name in WAVES:
            cell = ruffled(cell, *WAVES[name])
        mask, rgb = repaint(cell, *paint)
        if name in SECOND:
            other, painted = repaint(cell, *SECOND[name])
            rgb = rgb * (1 - other) + painted * other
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
