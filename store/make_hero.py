"""Hero images (1440x720) that explain the watch face, in English and German.
Usage: python store/make_hero.py   (needs Microsoft Edge to render the page)
Uses the framed watches in store/screenshots, writes store/upload/Hero*_1440x720.png"""
import math, os, pathlib, subprocess, tempfile

ROOT = pathlib.Path(__file__).resolve().parent
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
INK, LINE = "#241B33", "#9A92B0"

# center of the display in the framed image, diameter of the display, size of the image
FENIX = (319, 435, 454, 629, 888)
VENU = (263, 396, 390, 528, 825)

TEXT = {
    "Hero_1440x720.png": dict(
        lang="en", main="Week30_ENG_fenix9", baby="Baby_ENG_venu4",
        title="Your pregnancy<br>at a glance",
        ring="Trimester ring", today="Today", fruit="Your baby\u2019s size", size="Length<br>and weight",
        time="Time and alarm", week="Current week", days="Days to go", fields="Three fields<br>you choose",
        born="After the birth:<br>baby mode"),
    "Hero_DEU_1440x720.png": dict(
        lang="de", main="Week31_DEU_fenix9", baby="Baby_DEU_venu4",
        title="Deine Schwangerschaft<br>auf einen Blick",
        ring="Trimester-Ring", today="Heute", fruit="So gro\u00df ist<br>dein Baby", size="Gr\u00f6\u00dfe und<br>Gewicht",
        time="Uhrzeit und Wecker", week="Aktuelle Woche", days="Tage bis<br>zum Termin", fields="Drei Felder<br>nach Wahl",
        born="Nach der Geburt:<br>Baby-Modus"),
}

CX, CY, SCALE = 566, 372, 1.0
D = FENIX[2] * SCALE


def at(u, v):
    """point on the display, (0, 0) = top left, (1, 1) = bottom right"""
    return CX + (u - 0.5) * D, CY + (v - 0.5) * D


def arc(r, a, b, color, width):
    p = [(CX + r * math.sin(math.radians(t)), CY - r * math.cos(math.radians(t))) for t in (a, b)]
    return (f'<path d="M {p[0][0]:.1f} {p[0][1]:.1f} A {r} {r} 0 {int(b - a > 180)} 1 {p[1][0]:.1f} {p[1][1]:.1f}" '
            f'fill="none" stroke="{color}" stroke-width="{width}"/>')


def page(t):
    # the ring once more, large and pale, as background
    back = "".join(arc(620, a + 1, b - 1, c, 150) for a, b, c in
                   [(0, 108, "#FBE3EF"), (108, 252, "#EEE2FB"), (252, 360, "#E0EDFB")])
    lines, labels = [], []

    def call(text, side, y, target, x=None):
        tx, ty = at(*target)
        x = x if x is not None else (246 if side == "left" else 892)
        lines.append(f'<path d="M {x} {y} L {tx:.1f} {ty:.1f}" stroke="{LINE}" stroke-width="2.5"/>'
                     f'<circle cx="{tx:.1f}" cy="{ty:.1f}" r="5" fill="{LINE}"/>')
        pos = f"right: {1440 - x + 12}px; text-align: right" if side == "left" else f"left: {x + 12}px"
        labels.append(f'<div class="label" style="top: {y}px; {pos}">{text}</div>')

    call(t["ring"], "left", 168, (0.145, 0.165))
    call(t["today"], "left", 300, (-0.022, 0.449))
    call(t["fruit"], "left", 420, (0.115, 0.60))
    call(t["size"], "left", 548, (0.245, 0.70))
    call(t["time"], "right", 236, (0.838, 0.275))
    call(t["week"], "right", 332, (0.948, 0.46))
    call(t["days"], "right", 420, (0.838, 0.572))
    call(t["fields"], "right", 540, (0.815, 0.80))

    def watch(name, dev, cx, cy, scale):
        x, y, _, w, h = dev
        src = (ROOT / "screenshots" / f"{name}.png").as_uri()
        return (f'<img src="{src}" style="left: {cx - x * scale:.1f}px; top: {cy - y * scale:.1f}px; '
                f'width: {w * scale:.1f}px; height: {h * scale:.1f}px">')

    return f"""<!doctype html><html lang="{t['lang']}"><meta charset="utf-8">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Figtree:wght@600;700&display=swap">
<style>
body {{ margin: 0; width: 1440px; height: 720px; overflow: hidden; position: relative; background: #FFF9FC;
       font-family: Figtree, 'Segoe UI', sans-serif; color: {INK}; }}
svg, img {{ position: absolute; }}
svg {{ left: 0; top: 0; }}
.label {{ position: absolute; transform: translateY(-50%); font-size: 27px; line-height: 1.15; font-weight: 600; white-space: nowrap; }}
h1 {{ position: absolute; left: 904px; top: 44px; margin: 0; font-size: 46px; line-height: 1.08; font-weight: 700; letter-spacing: -0.01em; }}
</style>
<svg width="1440" height="720">{back}</svg>
{watch(t['main'], FENIX, CX, CY, SCALE)}
{watch(t['baby'], VENU, 1282, 392, 0.50)}
<svg width="1440" height="720" fill="none">{''.join(lines)}</svg>
{''.join(labels)}
<h1>{t['title']}</h1>
<div class="label" style="left: 1132px; width: 300px; top: 652px; text-align: center">{t['born']}</div>
</html>"""


for name, t in TEXT.items():
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        html = pathlib.Path(tmp) / "hero.html"
        html.write_text(page(t), encoding="utf-8")
        out = ROOT / "upload" / name
        subprocess.run([EDGE, "--headless=new", "--disable-gpu", f"--user-data-dir={tmp}\\edge", "--hide-scrollbars",
                        "--allow-file-access-from-files", "--virtual-time-budget=5000", "--window-size=1440,720",
                        f"--screenshot={out}", html.as_uri()], check=True, capture_output=True, timeout=60)
        print(out, os.path.getsize(out))
