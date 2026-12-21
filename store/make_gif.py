import sys
from PIL import Image

SRC = sys.argv[1]   # store/screenshots
OUT = sys.argv[2]   # output gif
names = sys.argv[3:]
SIZE = 500
HOLD = 1800         # ms per screen
FADE_STEPS = 0
FADE_MS = 60

def scene(name):
    im = Image.open(f"{SRC}/{name}.png").convert("RGBA")
    w, h = im.size
    top = (h - w) // 2
    m = int(w * 0.04)
    sq = im.crop((-m, top - m, w + m, top + w + m)).resize((SIZE, SIZE), Image.LANCZOS)
    bg = Image.new("RGBA", sq.size, "white")
    return Image.alpha_composite(bg, sq).convert("RGB")

scenes = [scene(n) for n in names]
frames, durs = [], []
for i, s in enumerate(scenes):
    frames.append(s); durs.append(HOLD)
    nxt = scenes[(i + 1) % len(scenes)]
    for k in range(1, FADE_STEPS + 1):
        frames.append(Image.blend(s, nxt, k / (FADE_STEPS + 1))); durs.append(FADE_MS)

pal = [f.quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG) for f in frames]
pal[0].save(OUT, save_all=True, append_images=pal[1:], duration=durs, loop=0, optimize=True, disposal=1)
print(len(frames), "frames")
