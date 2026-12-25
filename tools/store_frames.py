#!/usr/bin/env python3
"""Draw the Play phone frames from this repo's own captures.

Input: test/goldens/<screen>_<lang>.png, written by test/screenshots_test.dart
through the Generate store screenshots workflow.
Output: fastlane/metadata/android/<locale>/images/phoneScreenshots/N.png.
Copy: store/frames_copy.json, one block per locale, so the copy gates can read
it and a translator can edit it without touching a renderer.

Run: python3 tools/store_frames.py
"""
import json
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CAPTURES = os.path.join(ROOT, "test", "goldens")
# The copy is read from store/sheet_config.py, the same file the copy gates read.
CONFIG_PATH = os.path.join(ROOT, "store", "sheet_config.py")
FONT_BOLD = os.path.join(ROOT, "assets", "fonts", "nunito", "Nunito-Bold.ttf")
FONT_HEAVY = os.path.join(ROOT, "assets", "fonts", "nunito", "Nunito-ExtraBold.ttf")
FONT_AR_BOLD = os.path.join(ROOT, "assets", "fonts", "tajawal", "Tajawal-Bold.ttf")

W, H = 1080, 1920
TOP = (159, 83, 65)
BOTTOM = (92, 44, 37)
YELLOW = (255, 200, 60)
INK = (40, 25, 0)
WHITE = (252, 248, 240)
CREAM = (245, 225, 205)
BEZEL = (28, 14, 12)
CARD = (255, 244, 230)
RTL = dict(direction="rtl", language="ar")


def face(path, size, weight=None):
    """Load a face at a weight. The Nunito files in this repo are variable
    fonts whose default instance is ExtraLight, so the axis has to be set or
    every headline comes out thin."""
    font = ImageFont.truetype(path, size)
    if weight is not None:
        try:
            font.set_variation_by_axes([weight])
        except Exception:
            pass
    return font


def ground():
    im = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(im)
    for y in range(H):
        t = y / (H - 1)
        d.line([(0, y), (W, y)], fill=tuple(int(TOP[i] + (BOTTOM[i] - TOP[i]) * t) for i in range(3)))
    return im


def text_w(d, s, font, rtl):
    return d.textlength(s, font=font, **(RTL if rtl else {}))


def pill(d, label, y, font, rtl):
    tw = text_w(d, label, font, rtl)
    pad_x, h = 46, 84
    x0 = (W - (tw + 2 * pad_x)) / 2
    d.rounded_rectangle([x0, y, x0 + tw + 2 * pad_x, y + h], h / 2, fill=YELLOW)
    d.text((x0 + pad_x, y + (h - font.size) / 2 - 8), label, font=font, fill=INK,
           **(RTL if rtl else {}))
    return y + h


def wrap(d, text, font, max_w, rtl):
    lines, cur = [], ""
    for word in text.split():
        t = (cur + " " + word).strip()
        if text_w(d, t, font, rtl) <= max_w or not cur:
            cur = t
        else:
            lines.append(cur)
            cur = word
    if cur:
        lines.append(cur)
    return lines


def frame(capture, block, out_path, rtl=False):
    im = ground()
    d = ImageDraw.Draw(im)
    f_pill = face(FONT_AR_BOLD, 34, None if rtl else 700)
    f_head = face(FONT_AR_BOLD if rtl else FONT_HEAVY, 84, None if rtl else 800)
    f_sub = face(FONT_AR_BOLD, 40, None if rtl else 700)

    y = pill(d, block["pill"], 56, f_pill, rtl) + 26
    for ln in wrap(d, block["headline"], f_head, W - 120, rtl):
        tw = text_w(d, ln, f_head, rtl)
        d.text(((W - tw) / 2, y), ln, font=f_head, fill=WHITE, **(RTL if rtl else {}))
        y += 104
    if block.get("sub"):
        tw = text_w(d, block["sub"], f_sub, rtl)
        d.text(((W - tw) / 2, y + 18), block["sub"], font=f_sub, fill=CREAM,
               **(RTL if rtl else {}))
        y += 70

    shot = Image.open(capture).convert("RGB")
    top = max(y + 36, 300)
    avail = H - top
    # the shipped set shows the phone running off the bottom of the frame
    scale = (W - 190) / shot.width
    sw, sh = int(shot.width * scale), int(shot.height * scale)
    shot = shot.resize((sw, sh), Image.LANCZOS)
    if sh > avail:
        shot = shot.crop((0, 0, sw, avail))
        sh = avail
    x = (W - sw) // 2
    r = 44
    d.rounded_rectangle([x - 16, top - 16, x + sw + 16, H], r + 12, fill=BEZEL)
    mask = Image.new("L", (sw, sh), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, sw, sh + r], r, fill=255)
    im.paste(shot, (x, top), mask)
    im.save(out_path, optimize=True)


def load_config():
    """CONFIG from store/sheet_config.py, loaded by path so no package is needed."""
    import importlib.util
    spec = importlib.util.spec_from_file_location("sheet_config", CONFIG_PATH)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod.CONFIG


def as_block(f):
    """A config frame in the shape frame() draws: one plain headline string."""
    lines = f["lines"]
    assert len(lines) == 1 and len(lines[0]) == 1, "frame() draws one plain headline line"
    return {"capture": f["capture"], "pill": f["pill"], "headline": lines[0][0][0], "sub": f["sub"]}


def main():
    blocks = {loc: [as_block(f) for f in frames] for loc, frames in load_config()["frames"].items()}
    made = 0
    for locale, frames in blocks.items():
        out_dir = os.path.join(ROOT, "fastlane", "metadata", "android", locale,
                               "images", "phoneScreenshots")
        os.makedirs(out_dir, exist_ok=True)
        for i, block in enumerate(frames, 1):
            cap = os.path.join(CAPTURES, "%s_%s.png" % (block["capture"], locale.split("-")[0]))
            if not os.path.exists(cap):
                raise SystemExit("no capture %s" % cap)
            frame(cap, block, os.path.join(out_dir, "%d.png" % i), rtl=(locale == "ar"))
            made += 1
    print("store frames: %d" % made)


if __name__ == "__main__":
    main()
