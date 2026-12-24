import json, os, sys
from PIL import Image, ImageDraw, ImageChops
DEV = os.path.join(os.environ['APPDATA'], 'Garmin', 'ConnectIQ', 'Devices')

def framed(screen_png, device):
    j = json.load(open(os.path.join(DEV, device, 'simulator.json')))
    loc = j['display']['location']
    frame = Image.open(os.path.join(DEV, device, j['image'])).convert('RGBA')
    W, H = frame.size
    # outer white -> transparent: flood fill a marker color from the corners on a copy
    probe = frame.convert('RGB')
    for c in [(0, 0), (W - 1, 0), (0, H - 1), (W - 1, H - 1)]:
        ImageDraw.floodfill(probe, c, (255, 0, 255), thresh=40)
    outside = Image.eval(ImageChops.difference(probe, Image.new('RGB', (W, H), (255, 0, 255))).convert('L'), lambda v: 255 if v == 0 else 0)
    canvas = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    scr = Image.open(screen_png).convert('RGBA')
    canvas.paste(scr, (loc['x'], loc['y']))
    canvas = Image.alpha_composite(canvas, frame)
    px = canvas.load(); out = outside.load()
    # edge band: pixels within 3 px of the outside get white removed (color to alpha)
    from PIL import ImageFilter
    band = outside.filter(ImageFilter.MaxFilter(7)).load()
    for y in range(H):
        for x in range(W):
            if out[x, y]:
                px[x, y] = (0, 0, 0, 0)
            elif band[x, y]:
                r, g, b, a = px[x, y]
                al = max(255 - r, 255 - g, 255 - b) / 255.0
                if al <= 0:
                    px[x, y] = (0, 0, 0, 0)
                else:
                    f = lambda c: max(0, min(255, round((c - 255 * (1 - al)) / al)))
                    px[x, y] = (f(r), f(g), f(b), round(al * a))
    return canvas.crop(canvas.getbbox())

if __name__ == '__main__':
    src, device, dst = sys.argv[1:4]
    im = framed(src, device)
    im.save(dst)
    print(dst, im.size)
