# Turns the painted art in art/ into the game's textures in Textures/.
# Run from the repository: python3 tools/process_art.py
#
# The game wants power-of-two sizes (512, 1024, 2048...). A texture can be stretched to any
# shape on screen, so each picture is resized to the nearest power-of-two box here and shown
# at its real shape in game. Light effects (the spotlight) stay on black: the game adds them
# to what's behind ("ADD" blending), so black simply adds nothing. The medallion and the card
# frame get a real see-through background and window.
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ART, OUT = "art", "Textures"
LANCZOS = Image.LANCZOS


def load(name):
    return Image.open(os.path.join(ART, name + ".png")).convert("RGB")


def save(img, name, size):
    img = img.resize(size, LANCZOS)
    img.save(os.path.join(OUT, name + ".tga"), compression=None)
    print(f"{name}.tga  {size[0]}x{size[1]}  {img.mode}")


def crop_aspect(img, aspect):
    """Centered crop to width/height = aspect."""
    w, h = img.size
    if w / h > aspect:
        nw = round(h * aspect)
        x = (w - nw) // 2
        return img.crop((x, 0, x + nw, h))
    nh = round(w / aspect)
    y = (h - nh) // 2
    return img.crop((0, y, w, y + nh))


def flood(mask, seeds):
    """Pixels of `mask` (255 = candidate) connected to any seed point, as a boolean array."""
    m = mask.copy()
    for s in seeds:
        if m.getpixel(s) == 255:
            ImageDraw.floodfill(m, s, 128, thresh=0)
    return np.asarray(m) == 128


# the hall behind the stage: cropped to the stage's shape (1120 x 680)
save(crop_aspect(load("hall"), 1120 / 680), "hall", (2048, 1024))
# the Play of the Dungeon backdrop: shown full screen, cropped to the screen's shape in game
save(load("potg_backdrop"), "potg_backdrop", (2048, 1024))
# curtain fabric, marble, the spotlight beam
save(load("curtain"), "curtain", (512, 1024))
save(load("marble_light"), "marble_light", (512, 512))
save(load("marble_dark"), "marble_dark", (512, 512))
save(load("beam"), "beam", (512, 1024))

# the medallion: gold on black; the black (outside and the empty middle) becomes see-through
img = load("medallion")
a = np.asarray(img).astype(np.float32)
alpha = np.clip((a.max(axis=2) - 14) / 30, 0, 1)
rgba = np.dstack([a, alpha * 255]).astype(np.uint8)
save(Image.fromarray(rgba, "RGBA"), "medallion", (256, 256))

# the card frame: painted on white with a black window; both become see-through
img = load("card_frame")
a = np.asarray(img).astype(np.int32)
w, h = img.size
white = Image.fromarray(np.where(a.min(axis=2) > 222, 255, 0).astype(np.uint8), "L")
outside = flood(white, [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1), (w // 2, 0), (w // 2, h - 1), (0, h // 2), (w - 1, h // 2)])
# the window: walk out from the middle until the frame starts, then clear the black inside
mx = a.max(axis=2)
cx, cy = w // 2, int(h * 0.45)


def edge(xs, ys):
    run = 0
    for x, y in zip(xs, ys):
        run = run + 1 if mx[y, x] > 40 else 0
        if run >= 3:
            return x, y
    return xs[-1], ys[-1]


left = edge(range(cx, 0, -1), [cy] * cx)[0] + 3
right = edge(range(cx, w), [cy] * (w - cx))[0] - 3
# (up and down along two side columns: the crest and the banner's diamond sit in the middle)
cols = [int(w * 0.3), int(w * 0.7)]
top = min(edge([c] * cy, range(cy, 0, -1))[1] for c in cols) + 3
bottom = max(edge([c] * (h - cy), range(cy, h))[1] for c in cols) - 3
window = np.zeros((h, w), bool)
window[top:bottom + 1, left:right + 1] = mx[top:bottom + 1, left:right + 1] < 40
alpha = Image.fromarray(np.where(outside | window, 0, 255).astype(np.uint8), "L")
alpha = alpha.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))  # no white fringe
print(f"card window: x {left / w:.3f}-{right / w:.3f}, y {top / h:.3f}-{bottom / h:.3f} (fractions)")
rgba = np.dstack([a.astype(np.uint8), np.asarray(alpha)])
save(Image.fromarray(rgba, "RGBA"), "card_frame", (512, 1024))
