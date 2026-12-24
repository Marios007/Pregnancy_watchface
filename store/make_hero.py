"""Hero images (1440x720) that explain the watch face, in English and German.
Usage: python store/make_hero.py   (needs Microsoft Edge to render the page)
Uses the framed watches in store/screenshots, writes store/upload/Hero*_1440x720.png"""
import math, os, pathlib, subprocess, tempfile
from PIL import Image, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parent
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
INK, LINE, BACK = "#FFFFFF", "#A79FBD", "#0D0916"
ICONS = ROOT.parent / "resources" / "drawables" / "IconSize"
# week and illustration, left to right along the bottom
ROW = [(4, "Poppy"), (7, "blueberry"), (8, "raspberry"), (12, "plum"), (15, "lemon"), (17, "avocado2"), (20, "sweet_potato"),
       (23, "broccoli"), (28, "pineapple"), (31, "banana"), (37, "jackfruit"), (39, "pumpkin"), (40, "watermelon")]

# center of the display in the framed image, diameter of the display, size of the image
FENIX = (319, 435, 454, 629, 888)
VENU = (263, 396, 390, 528, 825)

TEXT = {
    "Hero_1440x720.png": dict(
        lang="en", main="Week30_ENG_fenix9", baby="Baby_ENG_venu4",
        title="Your pregnancy<br>at a glance",
        ring="Trimester ring", today="Today", fruit="Your baby\u2019s size", size="Length<br>and weight",
        time="Time and alarm", week="Current week", days="Days to go", fields="Three fields<br>you choose",
        born="After the birth:<br>baby mode", week_n="Week {}"),
    "Hero_DEU_1440x720.png": dict(
        lang="de", main="Week31_DEU_fenix9", baby="Baby_DEU_venu4",
        title="Deine Schwangerschaft<br>auf einen Blick",
        ring="Trimester-Ring", today="Heute", fruit="So gro\u00df ist<br>dein Baby", size="Gr\u00f6\u00dfe und<br>Gewicht",
        time="Uhrzeit und Wecker", week="Aktuelle Woche", days="Tage bis<br>zum Termin", fields="Drei Felder<br>nach Wahl",
        born="Nach der Geburt:<br>Baby-Modus", week_n="{}. SSW"),
}

CX, CY, SCALE = 566, 288, 0.86
D = FENIX[2] * SCALE


def at(u, v):
    """point on the display, (0, 0) = top left, (1, 1) = bottom right"""
    return CX + (u - 0.5) * D, CY + (v - 0.5) * D


def arc(r, a, b, color, width):
    p = [(CX + r * math.sin(math.radians(t)), CY - r * math.cos(math.radians(t))) for t in (a, b)]
    return (f'<path d="M {p[0][0]:.1f} {p[0][1]:.1f} A {r} {r} 0 {int(b - a > 180)} 1 {p[1][0]:.1f} {p[1][1]:.1f}" '
            f'fill="none" stroke="{color}" stroke-width="{width}"/>')


def no_white(name, tmp):
    """the device frames are made for a white page: clear the white gaps between the strap and the lugs"""
    im = Image.open(ROOT / "screenshots" / f"{name}.png").convert("RGBA")
    w, h = im.size
    r, g, b, a = im.split()
    white = Image.eval(r, lambda v: 255 * (v > 225))
    for c in (g, b):
        white = Image.composite(white, Image.new("L", im.size), Image.eval(c, lambda v: 255 * (v > 225)))
    white.paste(0, (0, h // 5, w, h * 3 // 4))  # only above and below the case
    im.putalpha(Image.composite(Image.new("L", im.size), a, white.filter(ImageFilter.MaxFilter(3))))
    out = pathlib.Path(tmp) / f"{name}.png"
    im.save(out)
    return out


def page(t, tmp):
    # the ring once more, large and pale, as background
    back = "".join(arc(620, a + 1, b - 1, c, 150) for a, b, c in
                   [(0, 108, "#2B1122"), (108, 252, "#1F1231"), (252, 360, "#101E30")])
    lines, labels = [], []

    def call(text, side, y, target, x=None):
        tx, ty = at(*target)
        x = x if x is not None else (246 if side == "left" else 892)
        lines.append(f'<path d="M {x} {y} L {tx:.1f} {ty:.1f}" stroke="{LINE}" stroke-width="2.5"/>'
                     f'<circle cx="{tx:.1f}" cy="{ty:.1f}" r="5" fill="{LINE}"/>')
        pos = f"right: {1440 - x + 12}px; text-align: right" if side == "left" else f"left: {x + 12}px"
        labels.append(f'<div class="label" style="top: {y}px; {pos}">{text}</div>')

    call(t["ring"], "left", 112, (0.145, 0.165))
    call(t["today"], "left", 222, (-0.022, 0.449))
    call(t["fruit"], "left", 330, (0.115, 0.60))
    call(t["size"], "left", 446, (0.245, 0.70))
    call(t["time"], "right", 184, (0.838, 0.275))
    call(t["week"], "right", 266, (0.948, 0.46))
    call(t["days"], "right", 346, (0.838, 0.572))
    call(t["fields"], "right", 446, (0.815, 0.80))

    # the illustrations in a band at the bottom, growing week by week
    n, cells = len(ROW), []
    sizes = [62 + 40 * k / (n - 1) for k in range(n)]
    gap = (1440 - 2 * 36 - sum(sizes)) / (n - 1)
    x = 36
    for (week, icon), size in zip(ROW, sizes):
        cells.append(f'<img src="{(ICONS / (icon + ".svg")).as_uri()}" style="left: {x:.1f}px; top: {674 - size:.1f}px; width: {size:.1f}px; height: {size:.1f}px">'
                     f'<div class="week" style="left: {x + size / 2 - 60:.1f}px">{t["week_n"].format(week)}</div>')
        x += size + gap

    def watch(name, dev, cx, cy, scale):
        x, y, _, w, h = dev
        src = (no_white(name, tmp) if dev is FENIX else ROOT / "screenshots" / f"{name}.png").as_uri()
        return (f'<img src="{src}" style="left: {cx - x * scale:.1f}px; top: {cy - y * scale:.1f}px; '
                f'width: {w * scale:.1f}px; height: {h * scale:.1f}px">')

    return f"""<!doctype html><html lang="{t['lang']}"><meta charset="utf-8">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Figtree:wght@600;700&display=swap">
<style>
body {{ margin: 0; width: 1440px; height: 720px; overflow: hidden; position: relative; background: {BACK};
       font-family: Figtree, 'Segoe UI', sans-serif; color: {INK}; }}
svg, img {{ position: absolute; }}
svg {{ left: 0; top: 0; }}
.label {{ position: absolute; transform: translateY(-50%); font-size: 27px; line-height: 1.15; font-weight: 600; white-space: nowrap; }}
.band {{ position: absolute; left: 0; top: 556px; width: 1440px; height: 164px; background: #000000; }}
.week {{ position: absolute; top: 682px; width: 120px; text-align: center; font-size: 18px; line-height: 1.2; font-weight: 600; color: #C9C3D8; }}
h1 {{ position: absolute; left: 904px; top: 36px; margin: 0; font-size: 44px; line-height: 1.08; font-weight: 700; letter-spacing: -0.01em; }}
</style>
<svg width="1440" height="720">{back}</svg>
{watch(t['main'], FENIX, CX, CY, SCALE)}
{watch(t['baby'], VENU, 1284, 306, 0.41)}
<svg width="1440" height="720" fill="none">{''.join(lines)}</svg>
<div class="band"></div>
{''.join(cells)}
{''.join(labels)}
<h1>{t['title']}</h1>
<div class="label" style="left: 1134px; width: 300px; top: 518px; text-align: center; font-size: 24px">{t['born']}</div>
</html>"""


for name, t in TEXT.items():
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        html = pathlib.Path(tmp) / "hero.html"
        html.write_text(page(t, tmp), encoding="utf-8")
        out = ROOT / "upload" / name
        subprocess.run([EDGE, "--headless=new", "--disable-gpu", f"--user-data-dir={tmp}\\edge", "--hide-scrollbars",
                        "--allow-file-access-from-files", "--virtual-time-budget=5000", "--window-size=1440,720",
                        f"--screenshot={out}", html.as_uri()], check=True, capture_output=True, timeout=60)
        print(out, os.path.getsize(out))
