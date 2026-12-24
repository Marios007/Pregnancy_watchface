"""Draws the size illustrations in resources/drawables/IconSize.
Style: no outline, black gaps between the parts like the ring, three tones (light edge, color, shade),
only colors of the 64-color MIP palette (with dithering="none" in drawables.xml they show without grain).
Usage: python store/make_icons.py [folder]   (needs Pillow, and Microsoft Edge to measure the drawings)"""
import math, pathlib, re, subprocess, sys, tempfile
from PIL import Image
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
OUT = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path(__file__).resolve().parent.parent/"resources/drawables/IconSize"
OUT.mkdir(parents=True, exist_ok=True)
INK, W = "#454849", 30
LEAF, LEAFS = "#4CB56A", "#2E8E50"
f = lambda v: ("%.1f" % v).rstrip("0").rstrip(".")

def E(cx, cy, rx, ry=None):
    ry = ry or rx
    return f"M{f(cx-rx)} {f(cy)}A{f(rx)} {f(ry)} 0 1 1 {f(cx+rx)} {f(cy)}A{f(rx)} {f(ry)} 0 1 1 {f(cx-rx)} {f(cy)}Z"

class Icon:
    def __init__(s): s.o, s.n = [], 0
    def tag(s, t): s.o.append(t); return s
    def outline(s, d, w=W, tr=""):
        return s.tag(f'<path d="{d}" fill="{INK}" stroke="{INK}" stroke-width="{f(2*w)}" stroke-linejoin="round" stroke-linecap="round"{tr}/>')
    def part(s, d, base, shade, sh=(24, 24), w=W, rot=None, inside=""):
        """silhouette with outline, crescent and details (inside is clipped to the silhouette)"""
        tr, dx, dy = "", -sh[0], -sh[1]
        if rot:
            a = math.radians(-rot[0]); tr = f' transform="rotate({f(rot[0])} {f(rot[1])} {f(rot[2])})"'
            dx, dy = dx*math.cos(a)-dy*math.sin(a), dx*math.sin(a)+dy*math.cos(a)
        if w: s.outline(d, w, tr)
        s.n += 1; c = f"c{s.n}"
        return s.tag(f'<clipPath id="{c}"><path d="{d}"/></clipPath><g{tr}><g clip-path="url(#{c})"><path d="{d}" fill="{shade}"/>'
                     f'<path d="{d}" fill="{base}" transform="translate({f(dx)} {f(dy)})"/>{inside}</g></g>')
    def rope(s, d, w, base, shade, ow=W):
        """stem or tail: a line with outline"""
        a = 'fill="none" stroke-linecap="round" stroke-linejoin="round"'
        if ow: s.tag(f'<path d="{d}" {a} stroke="{INK}" stroke-width="{f(w+2*ow)}"/>')
        s.tag(f'<path d="{d}" {a} stroke="{shade}" stroke-width="{f(w)}"/>')
        return s.tag(f'<path d="{d}" {a} stroke="{base}" stroke-width="{f(w*.62)}" transform="translate({f(-w*.17)} {f(-w*.1)})"/>')
    def add(s, t): return s.tag(t)
    def shine(s, d, x, y, w=22, r=13): return s.tag(line(d, "#FEFEFE", w) + dot(x, y, r, "#FEFEFE"))
    def round_shine(s, cx, cy, rx, ry=None, k=.76, a0=188, a1=232, a2=250, w=22):
        ry = ry or rx
        p = lambda a: (cx+rx*k*math.cos(math.radians(a)), cy+ry*k*math.sin(math.radians(a)))
        (x0, y0), (x1, y1), (x2, y2) = p(a0), p(a1), p(a2)
        return s.shine(f"M{f(x0)} {f(y0)}A{f(rx*k)} {f(ry*k)} 0 0 1 {f(x1)} {f(y1)}", x2, y2, w, w*.6)
    def leaf(s, x, y, l, h, ang, base=LEAF, shade=LEAFS, w=W, rib=True):
        d = f"M{x} {y}C{f(x+l*.2)} {f(y-h)} {f(x+l*.7)} {f(y-h)} {f(x+l)} {y}C{f(x+l*.7)} {f(y+h)} {f(x+l*.2)} {f(y+h)} {x} {y}Z"
        return s.part(d, base, shade, (0, 0), w, (ang, x, y),
            f'<path d="M{x} {y}L{f(x+l)} {y}L{f(x+l)} {f(y+h)}L{x} {f(y+h)}Z" fill="{shade}"/>' if rib else "")
    def save(s, name):
        (OUT/f"{name}.svg").write_text('<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">'
                                       + "".join(s.o) + "</svg>", encoding="utf-8")

def line(d, col, w=16): return f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{f(w)}" stroke-linecap="round" stroke-linejoin="round"/>'
def dot(x, y, r, col): return f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="{col}"/>'
def dots(col, *p): return "".join(dot(x, y, r, col) for x, y, r in p)
def fill(d, col): return f'<path d="{d}" fill="{col}"/>'
def spots(cx, cy, col, k=1):
    """the group of spots on the lemon"""
    return dots(col, *[(cx+x*k, cy+y*k, r*k) for x, y, r in
        [(-88, 44, 15), (-46, 30, 15), (-30, -14, 16), (0, 14, 17), (14, -40, 16), (44, -6, 20), (62, -58, 17), (92, -26, 15)]])

GAP = 15
T = {  # flat color of style 1 -> light edge, color, shade
 "lime": ("FFFFAA","AAFF55","55AA00"), "green": ("AAFF55","55AA00","005500"), "leaf": ("55FF55","00AA55","005500"),
 "yellow": ("FFFFAA","FFFF55","FFAA00"), "orange": ("FFFF55","FFAA00","FF5500"), "red": ("FFAAAA","FF5555","AA0000"),
 "berry": ("FFAAAA","FF0055","AA0055"), "peach": ("FFFFAA","FFAA55","FF5555"), "brown": ("FFAA55","AA5500","550000"),
 "tan": ("FFFFAA","FFAA55","AA5500"), "cream": ("FFFFFF","FFFFAA","FFAA55"), "violet": ("FFAAFF","AA55FF","5500AA"),
 "purple": ("FFAAFF","AA55AA","550055"), "blue": ("AAFFFF","55AAFF","0055AA"), "indigo": ("AAAAFF","5555FF","0000AA"), "white": ("FFFFFF","FFFFFF","AAAAAA"),
 "ice": ("FFFFFF","AAFFFF","55AAFF"), "olive": ("FFFF55","AAAA00","555500"), "pink": ("FFAAFF","FF55AA","AA0055"), "tomato": ("FFAA55","FF5500","AA0000"), "apple": ("FF5555","FF0000","AA0000"), "flesh": ("FFFFFF","FFFFAA","AAFF55"), "apricot": ("FFFFAA","FFAA55","FF5500"), "seed": ("FFFFFF","AAAAFF","5555FF"), "grey": ("AAAAAA","AAAAAA","AAAAAA"),
 "teal": ("AAFFAA","55AA55","005500")}
K = dict(zip("#DCECF8 #CFE4F5 #8CC47E #A9CF8C #6FAE6B #9AA6D8 #FBE3A6 #FAD841 #6C82EA #F05A7E #E8944A #C9683A #F75B4A #9A6B45 #8D6FDB #FFB585 #FFA63D #FFF0D2 #3E9A55 #EEF0A2 #A9703F #CFA26C #DA5A80 #FFC05A #56B567 #A366DB #A87850 #FFFFFF #D5E3EC #C4DF86 #58BC5C #7DBB55 #5DB356 #DDF2AE #B45CB4 #A9B94A #BFCF52 #E3E58A #FFB65C #A8D65C #C9E97F #FFD04A #3FA45A #6CC66E #F7FBEA #7CC25F #8FD27A #F1CFA2 #F6DCB4 #7CCB62 #F2688A #D9AE80 #8C9A4A #B7E08C #C2E67C #B9BE45 #FFD34F #F0768E #6FB65A #F58A2E #FF9E3F #FFB050 #6CC45C #4FAE4E #E9F5C4 #F75B5B #F9A8BC #FFE0CC #FF7D92 #4CB56A".split(),
 "ice ice teal lime teal indigo cream yellow indigo berry orange brown red brown violet peach orange cream green lime brown tan pink orange leaf violet brown white ice lime leaf green green lime purple olive lime lime orange green lime yellow leaf green white green green cream cream green pink tan olive lime lime olive yellow berry green orange orange orange green green cream red orange cream pink leaf".split()))
K.update({"#9AA6D8":"seed","#F75B4A":"tomato","#EEF0A2":"flesh","#E8944A":"tan","#F9A8BC":"apricot","#D5E3EC":"grey"})
# details whose hue matters
X = {"#FEFEFE":"FFFFFF","#FFF6DC":"FFFFFF","#F6CF97":"FFFFAA","#F0C98B":"FFFFAA","#8A9A3C":"55AA00","#7A5B34":"AA5500","#CDE99B":"AAFF55",
     "#F58AA0":"FFAAAA","#35408F":"0000AA","#5E3B22":"550000","#FFD98F":"FFFF55","#FFF3D0":"FFFFFF","#8FC05C":"55AA00","#E8912A":"FF5500","#3B2A2C":"550000",
     "#6B4A4A":"AA5500","#E0607E":"FF5555","#FFAFA6":"FFAAAA","#C95F18":"000000","#823686":"550055","#FFF0D2":"FFFFFF","#FCE0D0":"FFFFAA","#FFB347":"FFAA00","#D9506C":"AA0055","#F2688A":"FF55AA","#DDE9F2":"FFFFFF","#D3E0D2":"AAAAAA","#F4FBE4":"FFFFFF","#7CCB62":"55AA00","#E9DDB8":"FFFFAA","#454849":"000000"}
lum = lambda c: sum(a*int(c[k:k+2], 16) for a, k in ((.3, 0), (.59, 2), (.11, 4)))
def near(c): return "".join("%02X" % (round(int(c[k:k+2], 16)/85)*85) for k in (1, 3, 5))
def recolor(t, tri=None):
    def g(m):
        c = m[0].upper()
        if c in X: return "#"+X[c]
        if tri: return "#"+(tri[0] if lum(c[1:]) > lum(tri[1]) else tri[2])
        return "#"+near(c)
    return re.sub(r"#[0-9A-Fa-f]{6}", g, t)
def spots(*a, **k): return ""
class Icon2(Icon):
    EDGE = 17
    def outline(s, d, w=W, tr=""): return s.tag(f'<path d="{d}" fill="#000000" stroke="#000000" stroke-width="{2*GAP}" stroke-linejoin="round"{tr}/>')
    def part(s, d, base, shade, sh=(24, 24), w=W, rot=None, inside="", light=True):
        L, B, S = T[K.get(base.upper(), base)] if K.get(base.upper(), base) in T else (near(base),)*3
        tr = f' transform="rotate({f(rot[0])} {f(rot[1])} {f(rot[2])})"' if rot else ""; a = math.radians(-rot[0]) if rot else 0
        def off(x, y): return f'translate({f(x*math.cos(a)-y*math.sin(a))} {f(x*math.sin(a)+y*math.cos(a))})'
        if w: s.outline(d, w, tr)
        s.n += 1; c = f"c{s.n}"; dx, dy = sh[0]*1.45, sh[1]*1.45; e = s.EDGE*(1 if max(sh) > 14 else .5)*(light and max(sh) > 0)
        k = f"k{s.n}"
        s.tag(f'<clipPath id="{c}"><path d="{d}"/></clipPath><clipPath id="{k}"><path d="{d}" transform="{off(-dx, -dy)}"/></clipPath>')
        # shade, then light edge and color inside the shifted silhouette
        s.tag(f'<g{tr}><g clip-path="url(#{c})"><path d="{d}" fill="#{S if max(sh) > 0 else B}"/><g clip-path="url(#{k})"><path d="{d}" fill="#{L if e else B}"/><path d="{d}" fill="#{B}" transform="{off(e, e)}"/></g>')
        return s.tag(recolor(inside, (L, B, S)) + '</g></g>')
    def rope(s, d, w, base, shade, ow=W):
        L, B, S = T[K[base.upper()]]; a = 'fill="none" stroke-linecap="round" stroke-linejoin="round"'
        if ow: s.o.append(f'<path d="{d}" {a} stroke="#000000" stroke-width="{f(w+2*GAP)}"/>')
        s.o.append(f'<path d="{d}" {a} stroke="#{S}" stroke-width="{f(w)}"/>')
        return s.tag(f'<path d="{d}" {a} stroke="#{B}" stroke-width="{f(w*.6)}" transform="translate({f(-w*.18)} {f(-w*.12)})"/>')
    def add(s, t): return s.tag(recolor(t))
    def shine(s, *a, **k): return s
    def leaf(s, x, y, l, h, ang, base=LEAF, shade=LEAFS, w=W, rib=True):
        L, B, S = T[K[base.upper()]]
        d = f"M{x} {y}C{f(x+l*.2)} {f(y-h)} {f(x+l*.7)} {f(y-h)} {f(x+l)} {y}C{f(x+l*.7)} {f(y+h)} {f(x+l*.2)} {f(y+h)} {x} {y}Z"
        up = -1 if math.cos(math.radians(ang)) >= 0 else 1
        half = f"M{x} {y}C{f(x+l*.2)} {f(y-up*h)} {f(x+l*.7)} {f(y-up*h)} {f(x+l)} {y}Z"
        t = f' transform="rotate({ang} {x} {y})"'; s.outline(d, w, t)
        return s.tag(f'<path d="{d}" fill="#{B}"{t}/><path d="{half}" fill="#{S}"{t}/>')
Icon = Icon2

# ---- week 0-10
i = Icon(); i.rope("M262 262C214 262 214 330 168 330C122 330 128 396 84 402C66 404 54 420 46 440", 24, "#CFE4F5", "#93B8D6")
i.part(E(350, 176, 122, 92), "#DCECF8", "#A3C4DE", rot=(-38, 350, 176)); i.shine("M268 178C272 148 290 124 314 110", 344, 98); i.save("sperm")

i = Icon(); i.rope("M208 380L208 462", 26, "#6FAE6B", "#4D8A50")
i.part("M120 70L160 96L208 62L256 96L296 70L284 140L132 140Z", "#A9CF8C", "#7BAA66", (10, 10))
i.part(E(208, 254, 146, 134), "#8CC47E", "#5E9B5C", inside=line("M208 120C160 200 160 310 208 388M208 120C256 200 256 310 208 388", "#6DAB68", 14))
i.round_shine(208, 254, 146, 134)
for x, y, r in [(410, 250, 24), (440, 344, 24), (356, 420, 24), (448, 444, 20)]: i.part(E(x, y, r), "#9AA6D8", "#6C79B4", (8, 8), 22)
i.save("Poppy")

def seed(i, x, y, a, b="#FBE3A6", s="#E9B95E"):
    i.part(f"M{x} {y-78}C{x+30} {y-40} {x+52} {y-4} {x+52} {y+26}C{x+52} {y+58} {x+28} {y+78} {x} {y+78}C{x-28} {y+78} {x-52} {y+58} {x-52} {y+26}C{x-52} {y-4} {x-30} {y-40} {x} {y-78}Z",
           b, s, (13, 13), 26, (a, x, y))
i = Icon()
for x, y, a in [(136, 122, -28), (356, 112, 34), (246, 262, 96), (112, 388, 22), (394, 372, -38)]: seed(i, x, y, a)
for d in ["M108 126C106 142 110 154 118 164", "M330 122C322 136 318 146 320 158", "M204 246C214 240 226 237 238 237", "M86 380C80 396 80 408 86 420", "M364 362C360 376 364 390 372 402"]: i.add(line(d, "#FEFEFE", 14))
i.save("sesame_seed")

i = Icon(); d = "M150 44C190 60 222 62 256 52C290 62 322 60 362 44C430 40 462 96 452 170C440 260 392 330 350 400C334 430 330 478 256 478C182 478 178 430 162 400C120 330 72 260 60 170C50 96 82 40 150 44Z"
i.part(d, "#FAD841", "#FAAC28", inside=fill("M256 170C330 170 372 250 350 420L162 420C140 250 182 170 256 170Z", "#FCB72C")
       + fill("M130 392C176 372 214 404 256 390C298 404 336 372 382 392L382 500L130 500Z", "#FFF6DC") + line("M256 230L256 330", "#FAAC28", 16) + dots("#FCB72C", (388, 150, 16), (400, 200, 13), (362, 188, 12)))
i.shine("M96 176C90 136 100 104 128 88", 166, 90); i.save("CornKernel_1")

i = Icon(); i.leaf(262, 128, 170, 62, -26); i.leaf(250, 128, 160, 60, 204)
def berry(i, x, y, r):
    i.part(E(x, y, r), "#6C82EA", "#4656B8", (18, 18))
    p = " ".join(f"{f(x+14+(r*.40 if k%2==0 else r*.19)*math.sin(k*math.pi/5))},{f(y+8-(r*.40 if k%2==0 else r*.19)*math.cos(k*math.pi/5))}" for k in range(10))
    i.add(f'<polygon points="{p}" fill="#35408F" stroke="#35408F" stroke-width="12" stroke-linejoin="round"/>'); i.round_shine(x, y, r, k=.72, w=16)
berry(i, 352, 218, 104); berry(i, 156, 232, 110); berry(i, 268, 370, 108); i.save("blueberry")

i = Icon(); cs = [(178, 196), (256, 184), (334, 196), (136, 262), (216, 262), (296, 262), (376, 262), (176, 334), (256, 336), (336, 334), (216, 402), (296, 402), (256, 446)]
i.outline("".join(E(x, y, 46 if y < 440 else 34) for x, y in cs))
for x, y in cs: r = 46 if y < 440 else 34; i.part(E(x, y, r), "#F05A7E", "#C42C58", (11, 11), 0)
for x, y in cs[:2]+cs[3:5]: i.add(dot(x-16, y-16, 10, "#FEFEFE"))
i.rope("M256 120L256 64", 22, LEAF, LEAFS)
i.leaf(256, 128, 158, 46, 14, w=26); i.leaf(256, 128, 158, 46, 166, w=26); i.leaf(256, 124, 112, 38, 62, w=20); i.leaf(256, 124, 112, 38, 118, w=20); i.save("raspberry")

i = Icon(); d = "M256 40C290 84 430 130 430 280C430 390 350 456 256 456C162 456 82 390 82 280C82 130 222 84 256 40Z"
i.part(d, "#E8944A", "#BF6526", rot=(-28, 256, 262), inside=line("M256 60C190 150 176 260 196 360M256 60C322 150 336 260 316 360M256 60L256 360", "#CF7833", 14)
       + fill("M60 380C120 330 160 372 206 350C240 336 272 336 306 350C352 372 392 330 452 380L452 500L60 500Z", "#F6CF97")
       + dots("#E3AE6B", (190, 410, 12), (240, 424, 12), (296, 412, 12)))
i.shine("M112 250C116 212 136 178 166 156", 196, 138); i.save("hazelnut")

i = Icon()
def date(i, x, y, a, l=164, h=88):
    i.part(E(x, y, l, h), "#C9683A", "#97421F", (20, 20), rot=(a, x, y), inside=line(f"M{x-96} {y-18}C{x-40} {y-42} {x+20} {y-4} {x+84} {y-26}M{x-70} {y+26}C{x-20} {y+8} {x+30} {y+44} {x+100} {y+18}", "#AB502A", 14)
           + fill(E(x+l, y, 34, 46), "#F0C98B"))
date(i, 184, 208, -64); i.shine("M128 232C132 194 144 160 164 130", 182, 106, 20, 12)
date(i, 312, 338, 24); i.shine("M222 286C250 278 280 280 308 290", 340, 304, 20, 12); i.save("dates")

# ---- week 11-20
i = Icon(); d = "M256 130C300 96 482 104 482 280C482 400 380 462 256 462C132 462 30 400 30 280C30 104 212 96 256 130Z"
i.part(d, "#F75B4A", "#CB3329", inside=spots(340, 378, "#E2443A", .9)); i.shine("M66 322C62 284 70 250 90 226", 112, 204)
i.rope("M256 120C256 90 266 70 284 56", 24, LEAF, LEAFS)
i.part("M256 104C290 96 340 104 378 138C340 142 316 146 300 156C304 184 296 208 280 232C268 212 258 198 252 176C232 190 206 198 172 196C184 176 194 164 206 152C184 146 160 146 134 152C158 112 214 96 256 104Z", LEAF, LEAFS, (10, 12), 24); i.save("tomato")

i = Icon(); i.rope("M262 110C262 80 252 60 236 44", 22, "#9A6B45", "#75492B"); i.leaf(272, 98, 170, 52, -18)
i.part("M250 112C330 84 430 150 430 282C430 400 350 480 256 480C162 480 82 400 82 282C82 150 170 84 250 112Z", "#8D6FDB", "#6246AC", inside=line("M254 112C330 190 336 350 268 480", "#6E52BC", 16) + dots("#7A5DCB", (178, 390, 15), (214, 424, 12), (140, 350, 12)))
i.shine("M122 282C122 232 138 196 168 172", 200, 156); i.save("plum")

i = Icon(); i.rope("M256 122C256 92 250 72 240 54", 24, "#9A6B45", "#75492B"); i.leaf(262, 104, 184, 58, -20)
i.part("M256 128C330 88 474 130 474 290C474 402 368 462 256 482C144 462 38 402 38 290C38 130 182 88 256 128Z", "#FFB585", "#F4825A", inside=fill(E(384, 330, 110, 120), "#FF9F72") + line("M256 128C206 200 206 320 256 400", "#F4825A", 18) + spots(366, 360, "#F98F64", .8))
i.shine("M80 288C82 240 98 208 126 186", 158, 170); i.save("peach")

i = Icon(); i.rope("M236 104L236 66", 24, "#9A6B45", "#75492B"); i.leaf(244, 92, 176, 54, -16)
i.part(E(236, 286, 200, 190), "#FFA63D", "#F07C1E", inside=spots(196, 392, "#F58E2B", .85)); i.round_shine(236, 286, 200, 190)
i.part("M286 330L482 330C482 420 440 480 384 480C328 480 286 420 286 330Z", "#FFF0D2", "#FFF0D2", (0, 0), 26, inside=fill("M306 330L462 330C460 408 428 454 384 454C340 454 308 408 306 330Z", "#FFB347") + line("M384 330L384 456M384 330L334 428M384 330L434 428", "#FFF0D2", 10)); i.save("orange")

i = Icon(); d = "M256 36C322 36 332 116 356 190C376 246 420 274 420 344C420 426 348 480 256 480C164 480 92 426 92 344C92 274 136 246 156 190C180 116 190 36 256 36Z"
i.part(d, "#3E9A55", "#28713C", (18, 18)); 
i.part("M256 72C300 72 304 142 326 204C344 256 384 288 384 344C384 406 328 446 256 446C184 446 128 406 128 344C128 288 168 256 186 204C208 142 212 72 256 72Z", "#EEF0A2", "#CBDD6E", (16, 16), 0)
i.part(E(256, 338, 78, 82), "#A9703F", "#7E4D27", (14, 14), 14); i.add(line("M206 332C208 310 218 296 232 288", "#FEFEFE", 16)); i.shine("M206 220C216 192 220 166 226 136", 236, 104, 18, 11); i.save("avocado2")

i = Icon(); i.part("M330 44C420 50 484 124 478 226C470 360 372 470 222 474C112 478 34 424 34 336C34 236 118 236 170 160C210 100 250 40 330 44Z", "#CFA26C", "#A67843", inside=dots("#B5884F", (200, 250, 15), (300, 180, 17), (382, 262, 15), (276, 320, 19), (170, 380, 16), (376, 160, 12), (330, 392, 13), (118, 330, 11)))
i.shine("M222 154C244 122 268 98 298 88", 332, 84); i.save("potato")

i = Icon(); i.part("M30 256C80 150 180 128 280 142C360 154 420 200 486 256C420 312 360 358 280 370C180 384 80 362 30 256Z", "#DA5A80", "#A73459", rot=(-48, 268, 246), inside=line("M150 200C166 192 184 188 200 190M250 300C270 304 290 302 306 296M330 214C346 218 360 226 370 236M220 246L250 246M360 290L380 278", "#B8416A", 14))
i.shine("M196 214C216 182 242 152 272 130", 304, 110)
i.part(E(176, 390, 142, 86), "#DA5A80", "#A73459", (0, 14)); i.part(E(176, 376, 122, 66), "#FFC05A", "#F39A34", (12, 12), 0, inside=dots("#F7A940", (140, 372, 10), (182, 394, 11), (216, 366, 10), (174, 350, 8))); i.save("sweet_potato")

# ---- week 21-30
i = Icon(); i.rope("M150 104C140 78 124 62 100 52", 30, "#56B567", "#35894A")
i.part("M140 120C200 70 270 96 300 160C330 222 460 246 460 356C460 432 396 480 316 480C190 480 90 330 96 200C98 166 110 140 140 120Z", "#A366DB", "#7439AA", inside=dots("#8D50C6", (330, 420, 16), (374, 392, 18), (286, 396, 13), (398, 344, 13)))
i.shine("M160 292C176 334 196 364 222 388", 252, 410)
i.part("M108 108C150 64 226 70 268 116C292 142 296 176 288 206C262 190 240 186 222 190C216 222 200 246 176 264C166 236 152 220 132 214C116 230 100 238 78 240C70 190 78 140 108 108Z", LEAF, LEAFS, (14, 14), 26); i.save("eggplant")

i = Icon(); i.part(E(316, 190, 164, 158), "#A87850", "#7C5233", inside=line("M230 90C250 74 280 62 306 60M420 250C436 230 444 206 444 184M330 110C350 116 366 126 380 140", "#8F6240", 14)); i.add(dots("#5E3B22", (330, 156, 17), (384, 176, 17), (352, 212, 17))); i.shine("M196 154C206 124 226 100 252 86", 286, 74)
i.part(E(178, 330, 148, 146), "#A87850", "#7C5233", (14, 14)); i.part(E(178, 330, 118, 116), "#FFFFFF", "#E3E6EA", (14, 14), 0); i.part(E(182, 336, 72, 68), "#D5E3EC", "#B4C9D8", (-12, -12), 0); i.save("coconut")

i = Icon(); i.part("M190 300L322 300C322 350 336 380 350 440C354 466 338 480 314 480L198 480C174 480 158 466 162 440C176 380 190 350 190 300Z", "#C4DF86", "#94B955", inside=line("M226 380L220 440M286 380L292 440", "#A9CB69", 14))
i.part(E(256, 128, 98)+E(150, 176, 84)+E(362, 176, 84)+E(108, 262, 72)+E(404, 262, 72)+E(200, 272, 86)+E(312, 272, 86), "#58BC5C", "#378F43", inside=line("M196 214C214 236 240 240 262 226M308 176C318 200 340 210 364 202M130 268C146 286 168 288 186 278M300 296C322 306 344 300 358 284", "#419C4B", 15))
i.shine("M92 184C98 152 118 130 144 122", 186, 84); i.save("broccoli")

i = Icon(); i.rope("M416 96L450 62", 24, "#7DBB55", "#568E38")
i.part("M10 256C10 206 50 184 110 184L402 184C462 184 502 206 502 256C502 306 462 328 402 328L110 328C50 328 10 306 10 256Z", "#5DB356", "#378840", rot=(-45, 256, 256), inside=line("M70 236L150 236M196 226L290 226M340 238L430 238M120 280L210 280M260 286L340 286", "#A6DB7F", 12))
i.shine("M138 298L250 186", 280, 156, 20, 12)
i.part(E(366, 372, 104), "#5DB356", "#378840", (10, 10)); i.part(E(366, 372, 82), "#DDF2AE", "#BFE088", (12, 12), 0)
i.add("".join(f'<ellipse cx="366" cy="336" rx="9" ry="17" fill="#8FC05C" transform="rotate({a} 366 372)"/>' for a in range(0, 360, 60))); i.save("cucumber")

i = Icon(); i.part(E(256, 262, 218, 212), "#B45CB4", "#823686", inside=line("M256 474C250 380 262 300 330 220M286 300C330 300 370 280 398 246M268 360C320 372 370 360 416 330M256 440C200 400 150 330 146 240M160 300C126 296 100 280 80 258M196 382C160 386 126 374 104 354M330 220C326 176 300 140 262 118", "#E9B9E6", 15)
    + line("M330 220C250 200 190 160 150 70M330 220C380 180 410 140 420 90", "#823686", 13)); i.round_shine(256, 262, 218, 212, k=.84, a0=186, a1=220, a2=234); i.save("red_cabbage")

i = Icon(); i.rope("M226 100L226 56M160 52C200 60 260 56 300 44", 22, "#A9B94A", "#7E8E2C")
net = "".join(line(f"M{x} 60C{x+70} 200 {x+70} 360 {x} 490", "#EDF0A8", 9)+line(f"M{x+60} 60C{x-10} 200 {x-10} 360 {x+60} 490", "#EDF0A8", 9) for x in range(-20, 440, 92))
i.part(E(226, 282, 192, 188), "#BFCF52", "#94A632", inside=net); i.round_shine(226, 282, 192, 188)
i.part("M196 316L482 316C482 412 420 474 339 474C258 474 196 412 196 316Z", "#E3E58A", "#BFCF52", (0, 10), 26); i.part("M218 316L460 316C458 398 408 450 339 450C270 450 220 398 218 316Z", "#FFB65C", "#F5923C", (12, 12), 0)
i.add(fill("M282 316L396 316C392 350 370 366 339 366C308 366 286 350 282 316Z", "#FFD98F") + "".join(f'<ellipse cx="{x}" cy="{y}" rx="7" ry="13" fill="#FFF3D0"/>' for x, y in [(312, 334), (339, 344), (366, 334)])); i.save("honey_melon")

i = Icon()
i.part("M256 34C300 20 350 40 360 84C404 92 424 136 410 176C436 214 430 260 402 286C404 360 396 480 330 480L182 480C116 480 108 360 110 286C82 260 76 214 102 176C88 136 108 92 152 84C162 40 212 20 256 34Z", "#A8D65C", "#79AF38", inside=line("M170 120C164 170 170 220 186 262M342 120C348 170 342 220 326 262", "#8DC246", 15))
i.part("M256 116C300 130 330 170 326 226C366 290 374 400 330 480L182 480C138 400 146 290 186 226C182 170 212 130 256 116Z", "#C9E97F", "#9CCB52", (16, 0), 0)
i.part("M256 250C300 290 338 400 312 480L200 480C174 400 212 290 256 250Z", "#FFFFFF", "#DDE8DC", (16, 0), 0); i.add(line("M256 160L256 270M256 236L222 200M256 236L290 200", "#F4FBE4", 14)); i.add(line("M240 350L232 446M272 350L280 446", "#D3E0D2", 11))
i.shine("M126 246C118 222 120 202 130 186", 136, 146); i.save("cabbage")

i = Icon()
for a, l in [(-150, 150), (-30, 150), (-122, 150), (-58, 150), (-90, 158)]: i.leaf(256, 196, l, 46, a, w=26)
g = "".join(line(f"M{x} 160L{x+340} 500M{x+340} 160L{x} 500", "#E8952B", 11) for x in range(-190, 420, 76))
i.part("M256 176C350 176 394 230 394 326C394 424 344 480 256 480C168 480 118 424 118 326C118 230 162 176 256 176Z", "#FFD04A", "#F5A52B", inside=g); i.shine("M150 320C150 276 164 244 190 226", 222, 214); i.save("pineapple")

i = Icon(); i.add(line("M84 430L40 440M84 430L52 468M84 430L82 480", INK, 34) + line("M84 430L40 440M84 430L52 468M84 430L82 480", "#E9DDB8", 12))
i.part("M262 220C280 130 300 70 330 34C360 60 350 130 330 210Z", "#3FA45A", "#2A7D42", (12, 0), 26); i.part("M292 250C380 232 440 212 478 182C452 152 382 160 302 182Z", "#3FA45A", "#2A7D42", (0, 14), 26)
i.part("M250 226C300 140 370 80 446 66C432 142 372 212 286 262Z", "#6CC66E", "#43984E", (16, 16), 26, inside=line("M268 244C320 180 370 130 430 82", "#4FAA59", 12))
i.part("M84 372L238 216C262 202 312 250 296 274L140 428C110 456 56 402 84 372Z", "#F7FBEA", "#CFDDB4", (16, 16), inside=fill("M196 180L330 314L262 372L140 246Z", "#CDE99B") + line("M130 392L250 272", "#C4D7A4", 11)); i.shine("M110 372L176 306", 202, 280, 18, 11); i.save("leek")

i = Icon(); i.rope("M250 210C262 150 300 110 356 84M250 210C240 160 226 130 196 104", 16, "#7CC25F", "#558F3E", 22)
i.leaf(338, 92, 144, 48, -18, "#8FD27A", "#5DA850", 26); i.leaf(300, 142, 150, 46, 14, "#8FD27A", "#5DA850", 26); i.leaf(204, 114, 140, 48, 214, "#8FD27A", "#5DA850", 26)
i.rope("M240 440C236 460 226 472 206 482", 16, "#F1CFA2", "#CC9A66", 22)
i.part("M240 200C290 176 404 196 404 312C404 400 330 446 240 448C150 446 76 400 76 312C76 196 190 176 240 200Z", "#F6DCB4", "#D8A874", inside=line("M100 330C130 344 160 346 188 342M280 392C310 390 336 380 358 364M300 240C326 246 350 260 366 280M130 396C150 404 170 408 190 408", "#E0B684", 14)); i.shine("M118 306C120 270 136 244 162 230", 194, 220); i.save("yam")

# ---- week 31-40, baby
i = Icon(); i.part("M382 46C392 28 432 28 436 50C438 74 432 92 438 116C492 250 420 420 250 466C170 486 84 474 48 436C30 414 40 388 68 384C220 372 340 290 366 150C372 112 372 74 382 46Z", "#FAD841", "#F5A52B", (22, 22), inside=line("M412 130C420 250 330 380 150 420", "#FCB72C", 13) + fill("M360 20L450 20L450 84L360 84Z", "#8A9A3C") + fill("M20 380L86 380L70 480L20 480Z", "#7A5B34"))
i.shine("M196 370C274 340 334 290 364 226", 382, 186, 20, 12); i.save("banana")

i = Icon()
for a, l, h in [(-100, 190, 50), (8, 190, 50), (-74, 210, 54), (-18, 210, 54), (-46, 214, 58)]: i.leaf(300, 214, l, h, a, w=26)
i.part("M286 184C322 196 340 222 342 252C330 340 220 420 60 474C48 478 36 466 42 454C96 300 186 184 286 184Z", "#FFFFFF", "#CBD8E2", (20, 20), inside=line("M150 330L176 344M210 262L242 280M230 356L252 336M120 402L138 410", "#D5E0E8", 12)); i.add(line("M176 292C196 262 220 240 246 228", "#DDE9F2", 18)); i.save("radish")

i = Icon()
i.part("M322 40C380 18 420 56 420 96C476 106 494 164 466 206C486 260 452 306 404 308C376 352 316 356 284 326C236 344 196 316 196 272C158 236 164 180 204 156C204 104 252 72 290 84C296 62 306 48 322 40Z", "#7CCB62", "#4F9E45", inside=line("M290 210C310 190 312 150 306 120M330 176C370 176 400 160 416 136M296 214C340 230 380 236 420 226M256 250C250 220 238 200 224 190M262 254C290 276 316 292 340 296", "#F2688A", 13))
i.rope("M66 446C140 380 230 280 360 130", 30, "#F2688A", "#BF3A60"); i.add(line("M196 272C158 236 164 180 204 156", "#7CCB62", 0)); i.add(line("M230 284C262 252 320 184 362 128", "#F2688A", 22)); i.shine("M206 218C206 200 214 188 226 180", 252, 124, 18, 12); i.save("chard")

i = Icon(); i.part("M20 262C24 214 60 196 110 200C160 180 210 196 262 186C330 174 400 180 452 208C490 226 500 270 474 298C430 336 360 330 300 338C230 350 160 340 104 332C54 328 18 304 20 262Z", "#D9AE80", "#AD7D4D", rot=(-46, 256, 262),
    inside=line("M116 200C132 240 132 290 112 334M214 192C230 240 230 300 212 344M318 182C334 230 336 290 320 338M410 190C424 230 424 280 412 326", "#B98A5A", 13) + line("M160 236L178 236M150 290L170 292M260 230L282 230M250 292L274 292M360 226L380 226M362 286L382 286M448 250L462 252M62 262L80 262", "#99693C", 12)); i.shine("M108 340C140 308 172 278 204 244", 232, 214, 20, 12); i.save("yam_root")

i = Icon(); i.rope("M412 98L446 58", 30, "#8C9A4A", "#667330")
i.part("M8 262C8 190 66 158 140 158C200 158 230 172 290 164C330 158 366 156 400 160C462 166 500 206 500 262C500 322 456 362 392 362C330 362 300 352 240 358C200 362 170 364 136 364C62 364 8 330 8 262Z", "#B7E08C", "#86B95C", rot=(-46, 250, 262), inside=dots("#9CCB72", (150, 320, 12), (196, 298, 14), (246, 322, 12), (300, 296, 14), (346, 322, 12), (400, 300, 14), (110, 290, 11))); i.shine("M112 322C140 278 176 236 214 196", 246, 162); i.save("winter_melon")

i = Icon()
def tuft(i, x, y): i.part(f"M{x} {y-74}L{x+24} {y-40}L{x+56} {y-44}L{x+50} {y-12}L{x+78} {y+10}L{x+48} {y+26}L{x+40} {y+54}L{x} {y+46}L{x-40} {y+54}L{x-48} {y+26}L{x-78} {y+10}L{x-50} {y-12}L{x-56} {y-44}L{x-24} {y-40}Z", "#58BC5C", "#378F43", (12, 12), 26, inside=line(f"M{x} {y+40}L{x} {y-20}M{x} {y+20}L{x-28} {y+4}M{x} {y+20}L{x+28} {y+4}", "#419C4B", 10))
i.rope("M190 420C180 300 150 220 120 150", 44, "#A8D65C", "#79AF38"); i.rope("M322 420C332 300 362 220 392 150", 44, "#A8D65C", "#79AF38")
tuft(i, 112, 116); tuft(i, 400, 116)
i.part("M150 300C180 270 206 250 220 160L292 160C306 250 332 270 362 300C366 400 350 480 310 480L202 480C162 480 146 400 150 300Z", "#C2E67C", "#8CBF48", (18, 14), inside=line("M216 470C212 380 226 280 238 200M296 470C300 380 286 280 274 200", "#99CB55", 14)); tuft(i, 256, 92); i.shine("M178 324C176 356 178 384 182 408", 188, 440, 18, 11); i.save("celery")

i = Icon(); i.rope("M230 80L230 46", 28, "#9A6B45", "#75492B"); i.leaf(240, 62, 140, 42, -6, w=26)
bump = "".join(E(226+166*math.cos(t*math.pi/11), 284+172*math.sin(t*math.pi/11), 27) for t in range(22)) + E(226, 284, 172, 178)
pts = [(x+(22 if r % 2 else 0), 130+r*40) for r in range(9) for x in range(60, 420, 44)]
i.part(bump, "#B9BE45", "#8A9128", inside="".join(dot(x, y, 8, "#8A9128") for x, y in pts)); i.shine("M84 270C90 220 108 184 138 160", 172, 142)
i.part("M210 326L482 326C482 416 424 476 346 476C268 476 210 416 210 326Z", "#B9BE45", "#8A9128", (0, 10), 26); i.part("M232 326L460 326C458 400 412 450 346 450C280 450 234 400 232 326Z", "#FFD34F", "#F5AE30", (12, 12), 0)
i.add("".join(f'<ellipse cx="{x}" cy="{y}" rx="14" ry="22" fill="#E8912A" transform="rotate({a} {x} {y})"/>' for x, y, a in [(284, 362, 24), (346, 384, 0), (408, 362, -24)])); i.save("jackfruit")

i = Icon()
i.part("M300 190C270 130 300 60 350 62C370 28 430 24 446 66C490 80 492 142 456 164C452 214 390 246 330 220Z", "#58BC5C", "#378F43", (18, 18), inside=line("M320 200C360 160 390 130 424 96M356 164L352 110M372 148L432 150", "#F58AA0", 13))
i.rope("M176 452C250 380 330 300 384 226", 46, "#F0768E", "#C23A58"); i.rope("M78 400C160 330 240 260 316 186", 60, "#F0768E", "#C23A58")
i.add(line("M112 384C180 326 240 274 300 216", "#D9506C", 9)+line("M214 432C270 378 326 320 370 262", "#D9506C", 8)+line("M70 392L88 412", "#FCE0D0", 30)); i.shine("M150 318C176 296 204 270 230 246", 256, 222, 15, 9); i.save("rhabarber")

i = Icon(); i.rope("M256 130C256 96 266 70 292 50", 38, "#6FB65A", "#478A3A")
i.part(E(120, 298, 90, 150)+E(392, 298, 90, 150), "#F58A2E", "#D2661A", (20, 20)); i.part(E(186, 296, 92, 168)+E(326, 296, 92, 168), "#FF9E3F", "#E87B22", (20, 20), 0); i.part(E(256, 296, 74, 174), "#FFB050", "#F58A2E", (16, 12), 0)
i.add(line("M196 160C160 230 160 370 200 446M316 160C352 230 352 370 312 446M118 170C78 230 78 370 122 430M394 170C434 230 434 370 390 430", "#C95F18", 12)); i.shine("M62 290C62 252 70 224 86 204", 106, 176, 20, 12); i.save("pumpkin")

i = Icon(); st = "".join(line(f"M{x} 40C{x+k} 160 {x+k} 330 {x} 470", "#2C7E3C", 26) for x, k in [(226, 0), (150, -60), (302, 60), (90, -90), (362, 90)])
i.part(E(226, 246, 194, 206), "#6CC45C", "#3F9440", inside=st); i.round_shine(226, 246, 194, 206)
i.part("M160 320L484 320C484 420 412 480 322 480C232 480 160 420 160 320Z", "#4FAE4E", "#2C7E3C", (0, 10), 26); i.part("M182 320L462 320C458 408 398 456 322 456C246 456 186 408 182 320Z", "#E9F5C4", "#E9F5C4", (0, 0), 0); i.part("M200 320L444 320C438 396 388 436 322 436C256 436 206 396 200 320Z", "#F75B5B", "#D53A44", (12, 12), 0)
i.add("".join(f'<ellipse cx="{x}" cy="{y}" rx="8" ry="14" fill="#3B2A2C" transform="rotate({a} {x} {y})"/>' for x, y, a in [(252, 352, 20), (300, 370, 8), (346, 370, -8), (392, 352, -20), (322, 408, 0)])); i.save("watermelon")

i = Icon(); i.part("M256 32C346 32 396 100 392 190C420 250 420 320 398 380C376 446 324 480 256 480C188 480 136 446 114 380C92 320 92 250 120 190C116 100 166 32 256 32Z", "#F9A8BC", "#E77F9B", inside=line("M396 250C330 300 230 350 118 360M150 412C210 420 270 400 320 364", "#E77F9B", 15))
i.part("M256 78C326 78 356 130 346 190C336 250 296 276 256 296C216 276 176 250 166 190C156 130 186 78 256 78Z", "#FFE0CC", "#F8C3A8", (12, 12), 0)
i.add(line("M200 182C206 172 222 172 228 182M284 182C290 172 306 172 312 182", "#6B4A4A", 11)+line("M234 222C244 236 268 236 278 222", "#E0607E", 11)+dots("#FFAFA6", (198, 212, 14), (314, 212, 14))); i.shine("M122 300C122 324 126 346 134 366", 148, 398, 18, 11)
for x, y, k in [(60, 90, 1), (452, 90, 1)]: i.part(f"M{x} {y+30}C{x-50} {y-6} {x-26} {y-42} {x} {y-16}C{x+26} {y-42} {x+50} {y-6} {x} {y+30}Z", "#FF7D92", "#E0546E", (6, 6), 18)
i.save("baby")

i = Icon(); L = "M406.490832,407.204669 C466.299688,347.841721 492.197442,268.946348 482.468073,197.84832 L482.515303,197.863945 C482.515303,197.863945 474.061142,133.391316 485.223153,103.842662 C500.919239,77.7473419 492.591025,54.3709351 475.462297,37.369912 C458.33357,20.3845148 434.78157,12.1183923 408.505976,27.6974549 C378.735367,38.7762466 313.778447,30.3851166 313.778447,30.3851166 L313.778447,30.4163685 C242.146361,20.7751633 162.674105,46.4642092 102.865249,105.842783 C43.0406503,165.20573 17.1586396,244.085477 26.8722652,315.183506 L26.8407786,315.183506 C26.8407786,315.183506 35.294939,379.656136 24.1329283,409.204789 C8.43684278,435.284483 16.7650567,458.66089 33.893784,475.661913 C51.0067679,492.662936 74.5587679,500.929059 100.850105,485.349996 C130.620714,474.271205 195.577634,482.662335 195.577634,482.662335 L195.561891,482.615457 C267.193976,492.272288 346.681976,466.567616 406.490832,407.204669"
i.part(L, "yellow", "", inside=dots("#FFAA00", (330, 330, 15), (270, 372, 15), (346, 262, 13), (210, 400, 12), (290, 310, 12))); i.save("lemon")
i = Icon(); i.rope("M256 130C256 96 266 70 290 46", 26, "#9A6B45", ""); i.leaf(250, 108, 170, 54, 206)
i.part("M256 138C330 86 470 118 470 270C470 390 390 480 316 480C290 480 276 468 256 468C236 468 222 480 196 480C122 480 42 390 42 270C42 118 182 86 256 138Z", "apple", ""); i.save("apple")
i = Icon(); i.rope("M356 120C360 90 372 66 392 48", 24, "#9A6B45", ""); i.leaf(374, 92, 140, 46, 22)
i.part("M376 124C450 150 470 250 420 340C370 430 250 490 130 476C60 468 30 430 50 396C74 360 120 356 146 300C180 220 270 90 376 124Z", "yellow", "", inside=fill("M470 200C420 330 300 440 130 440L300 520L520 420Z", "#FF5500").replace("#FF5500", "#FAAC28")); i.save("mango")

# ---- crop every icon to its drawing (square, 3 units margin), so nothing is cut off
S = 356; fs = sorted(OUT.glob("*.svg"), key=lambda p: p.name.lower())
fs = [p for p in fs if 'viewBox="0 0 512 512"' in p.read_text(encoding="utf-8")]
h = f'<body style="margin:0;background:#000;font-size:0;width:{S*7}px">'
for p in fs:
    h += (p.read_text(encoding="utf-8").replace('width="512" height="512" viewBox="0 0 512 512"', f'width="{S}" height="{S}" viewBox="-100 -100 712 712"')
          .replace('id="', 'id="'+p.stem).replace("url(#", "url(#"+p.stem))
with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
    tmp = pathlib.Path(tmp); (tmp/"fit.html").write_text(h, encoding="utf-8")
    subprocess.run([EDGE, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--user-data-dir={tmp}\\edge", f"--screenshot={tmp}\\fit.png",
                    f"--window-size={S*7},{S*6}", (tmp/"fit.html").as_uri()], capture_output=True, check=True)
    im = Image.open(tmp/"fit.png").convert("L").point(lambda v: 255 if v > 4 else 0); im.load()
for k, p in enumerate(fs):
    x, y = k % 7*S, k//7*S; b = [v*2-100 for v in im.crop((x, y, x+S, y+S)).getbbox()]
    s = max(b[2]-b[0], b[3]-b[1])+6; cx, cy = (b[0]+b[2])/2, (b[1]+b[3])/2
    p.write_text(p.read_text(encoding="utf-8").replace('viewBox="0 0 512 512"', f'viewBox="{cx-s/2:g} {cy-s/2:g} {s:g} {s:g}"'), encoding="utf-8")
print(len(fs), "icons in", OUT)
