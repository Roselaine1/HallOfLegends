# Draws Hall of Legends' small effect textures (white shapes on transparency; the addon tints
# them in game). The big painted pictures (hall, curtains, spotlight beam, marble, medallion,
# card frame, Play of the Dungeon backdrop) come from art/ through tools/process_art.py.
# Run: python3 tools/make_textures.py Textures
import numpy as np, sys, os
from PIL import Image

out = sys.argv[1] if len(sys.argv) > 1 else "Textures"
os.makedirs(out, exist_ok=True)
SS = 4  # supersampling
rng = np.random.default_rng(7)


def grid(w, h):
    y, x = np.mgrid[0:h * SS, 0:w * SS].astype(np.float32)
    x = (x + 0.5) / (w * SS) * 2 - 1   # -1..1, left to right
    y = 1 - (y + 0.5) / (h * SS) * 2   # -1..1, bottom to top
    return x, y


def save(name, a, w, h, rgb=None):
    a = np.clip(a, 0, 1).reshape(h, SS, w, SS).mean(axis=(1, 3))
    if rgb is None:
        rgb = np.ones((h, w, 3), np.float32)
    else:
        rgb = np.clip(rgb, 0, 1).reshape(h, SS, w, SS, 3).mean(axis=(1, 3))
    img = np.dstack([rgb * 255, a * 255]).astype(np.uint8)
    Image.fromarray(img, "RGBA").save(os.path.join(out, name + ".tga"), compression=None)


def sstep(e0, e1, v):
    t = np.clip((v - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def blur_noise(w, h, scale):
    """Smooth value noise, 0..1, at the supersampled size."""
    gw, gh = max(2, int(w / scale)) + 2, max(2, int(h / scale)) + 2
    g = rng.random((gh, gw)).astype(np.float32)
    img = Image.fromarray((g * 255).astype(np.uint8)).resize((w * SS, h * SS), Image.BICUBIC)
    return np.asarray(img, np.float32) / 255


# soft round glow
x, y = grid(128, 128)
r = np.hypot(x, y)
save("glow", np.exp(-(r / 0.45) ** 2) * (1 - sstep(0.85, 1.0, r)), 128, 128)

# ring (Play of the Game burst)
save("ring", np.exp(-((r - 0.74) / 0.07) ** 2) * (1 - sstep(0.93, 1.0, r)), 128, 128)

# smoke puff: soft noisy blob
x, y = grid(128, 128)
r = np.hypot(x, y)
n = blur_noise(128, 128, 18) * 0.6 + blur_noise(128, 128, 7) * 0.4
save("smoke", np.clip((1 - sstep(0.2, 0.95, r)) * (0.35 + 0.9 * n), 0, 1) * 0.9, 128, 128)

# vignette: clear middle, dark edges
x, y = grid(256, 256)
r = np.hypot(x * 0.95, y)
save("vignette", sstep(0.45, 1.35, r), 256, 256, rgb=np.zeros((256 * SS, 256 * SS, 3), np.float32))

# four-point sparkle
x, y = grid(32, 32)
star = np.exp(-(np.abs(x) / 0.06) ** 1.2 - (np.abs(y) / 0.9) ** 2) + np.exp(-(np.abs(y) / 0.06) ** 1.2 - (np.abs(x) / 0.9) ** 2)
core = np.exp(-(np.hypot(x, y) / 0.18) ** 2)
save("spark", np.clip(star * 0.8 + core, 0, 1), 32, 32)

# light streak (behind titles)
x, y = grid(256, 32)
save("streak", np.exp(-(y / 0.35) ** 2) * (1 - np.abs(x) ** 2.2), 256, 32)

# confetti piece
x, y = grid(16, 16)
save("confetti", (1 - sstep(0.6, 0.95, np.abs(x))) * (1 - sstep(0.3, 0.55, np.abs(y))), 16, 16)

print("textures written to", out)
