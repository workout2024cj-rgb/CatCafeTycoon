"""Draws every original sprite for Cozy Cat Cafe into assets/art/.
Run: python3 tools/make_art.py   (needs Pillow)
Replace any PNG by hand to swap the art; keep the same size and file name."""
import os, random
from PIL import Image, ImageDraw
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "art")
os.makedirs(OUT, exist_ok=True)
LINE = "#5a3a3c"
def rgb(h):
    if isinstance(h, tuple): return h
    h = h.lstrip("#"); return tuple(int(h[i:i+2], 16) for i in range(0, len(h), 2)) + ((255,) if len(h) == 6 else ())
def mix(a, b, t):
    a, b = rgb(a), rgb(b); return tuple(int(a[i]+(b[i]-a[i])*t) for i in range(3)) + (255,)
def dark(c, t=.25): return mix(c, "#4a2840", t)
def lite(c, t=.35): return mix(c, "#fff8ec", t)
class S:
    def __init__(s, w, h):
        s.im = Image.new("RGBA", (w, h)); s.d = ImageDraw.Draw(s.im); s.w, s.h = w, h
    def r(s, x0, y0, x1, y1, c): s.d.rectangle((x0, y0, x1, y1), fill=rgb(c)); return s
    def rr(s, x0, y0, x1, y1, c, k=2): s.d.rounded_rectangle((x0, y0, x1, y1), k, fill=rgb(c)); return s
    def e(s, x0, y0, x1, y1, c): s.d.ellipse((x0, y0, x1, y1), fill=rgb(c)); return s
    def p(s, c, *pts):
        for q in pts: s.d.point(q, fill=rgb(c))
        return s
    def poly(s, c, *pts): s.d.polygon(pts, fill=rgb(c)); return s
    def l(s, c, *pts, w=1): s.d.line(pts, fill=rgb(c), width=w); return s
    def outline(s, c=LINE):
        a = s.im.load(); src = s.im.copy().load(); c = rgb(c)
        for y in range(s.h):
            for x in range(s.w):
                if src[x, y][3] == 0 and any(0 <= x+i < s.w and 0 <= y+j < s.h and src[x+i, y+j][3] > 200 for i, j in ((1,0),(-1,0),(0,1),(0,-1))): a[x, y] = c
        return s
    def on(s, o, x=0, y=0): s.im.alpha_composite(o.im, (x, y)); return s
    def flip(s): s.im = s.im.transpose(Image.FLIP_LEFT_RIGHT); s.d = ImageDraw.Draw(s.im); return s
    def save(s, n): s.im.save(os.path.join(OUT, n + ".png"), optimize=True); return s

# ------------------------------------------------------------------ room
def room():
    T, W, H = 24, 16, 7; ox, oy = 8, 60
    s = S(W*T+16, oy+H*T+8); rnd = random.Random(4)
    s.r(0, 0, s.w, s.h, "#8a5a50")
    # wallpaper with soft stripes and tiny paws
    s.r(ox, 6, ox+W*T-1, 40, "#fbdcd6")
    for x in range(ox, ox+W*T, 16): s.r(x, 6, x+7, 40, "#f8d0cd")
    for i, x in enumerate(range(ox+4, ox+W*T-4, 16)):
        y = 14 if i % 2 else 28
        s.p("#f0b4b8", (x, y), (x-1, y-2), (x+1, y-2), (x-2, y-1), (x+2, y-1))
    s.r(ox, 0, ox+W*T-1, 5, "#a86f5c"); s.r(ox, 5, ox+W*T-1, 6, "#c98f74")
    # wainscot
    s.r(ox, 40, ox+W*T-1, 59, "#fff1dd"); s.r(ox, 40, ox+W*T-1, 41, "#d9a884"); s.r(ox, 42, ox+W*T-1, 42, "#fffaf0")
    for x in range(ox, ox+W*T, 12): s.r(x, 43, x, 55, "#ecd3b8")
    s.r(ox, 56, ox+W*T-1, 59, "#c98f74"); s.r(ox, 56, ox+W*T-1, 56, "#e0ae8c")
    # honey floorboards
    tones = ["#e6b987", "#e2b27e", "#eabf8f", "#dfad79"]
    for row in range(H*T//8):
        y = oy+row*8; x = ox - rnd.randint(0, 30)
        while x < ox+W*T:
            n = rnd.randint(34, 58); c = rnd.choice(tones); a, b = max(x, ox), min(x+n-1, ox+W*T-1)
            if b > a:
                s.r(a, y, b, y+7, c); s.r(a, y, b, y, lite(c, .22)); s.r(a, y+7, b, y+7, dark(c, .16)); s.r(b, y, b, y+7, dark(c, .2))
                for _ in range(2):
                    g = rnd.randint(a, b); s.r(g, y+rnd.randint(2, 5), min(g+rnd.randint(3, 9), b), 0, c) if 0 else s.l(dark(c, .07), (g, y+3+_*2), (min(g+rnd.randint(3, 9), b), y+3+_*2))
            x += n
    # soft contact shadow under the wall
    sh = Image.new("RGBA", (W*T, 5), (90, 40, 50, 38)); s.im.alpha_composite(sh, (ox, oy))
    # kitchen tiles
    for ty in range(2):
        for tx in range(5):
            for i in range(2):
                for j in range(2):
                    x, y = ox+tx*T+i*12, oy+ty*T+j*12
                    c = "#fbeee2" if (i+j) % 2 else "#f3d2d0"
                    s.r(x, y, x+11, y+11, c); s.r(x, y+11, x+11, y+11, dark(c, .1)); s.r(x+11, y, x+11, y+11, dark(c, .1))
    s.im.alpha_composite(sh.crop((0, 0, 120, 5)), (ox, oy))
    # shelf with jars in the kitchen
    s.r(ox+10, 34, ox+108, 36, "#a86f5c"); s.r(ox+10, 34, ox+108, 34, "#d09a7c")
    for i, c in enumerate(["#8a5a44", "#e79aa6", "#9cbf86", "#f2cf8d", "#b9a3dc", "#e7a978", "#fff6e6"]):
        x = ox+14+i*13; s.rr(x, 25, x+8, 33, "#fffaf2", 1); s.r(x+1, 28, x+7, 32, c); s.r(x+1, 23, x+7, 25, "#c98f74"); s.p("#ffffff", (x+2, 27))
    # door (tiles 13-14)
    x = ox+13*T-2
    s.r(x-2, 11, x+29, 59, "#8a5a44"); s.r(x, 13, x+27, 59, "#e79aa6"); s.r(x, 13, x+27, 13, "#f9c4c9")
    s.rr(x+4, 17, x+23, 37, "#8a5a44", 1); s.r(x+5, 18, x+22, 36, "#bfe0ea"); s.poly("#dff2f6", (x+6, 35), (x+14, 18), (x+18, 18), (x+10, 35)); s.r(x+13, 18, x+14, 36, "#e79aa6")
    s.r(x+5, 42, x+22, 54, "#db8595"); s.r(x+5, 42, x+22, 42, "#c56f80"); s.r(x+23, 43, x+25, 45, "#f7d98a")
    # doormat
    s.rr(ox+13*T-1, oy+3, ox+13*T+25, oy+16, "#b98a63", 2); s.rr(ox+13*T+1, oy+5, ox+13*T+23, oy+14, "#d7a97e", 1)
    cx = ox+13*T+12; s.r(cx-2, oy+9, cx+2, oy+12, "#8a5a44"); s.p("#8a5a44", (cx-3, oy+7), (cx-1, oy+6), (cx+1, oy+6), (cx+3, oy+7))
    # window frames (glass is drawn live by the game)
    for wx in (6, 10): window(s, ox+wx*T-10, 11)
    # framed pictures
    for px, c in ((ox+8*T+18, "#c9b6e4"),): 
        s.r(px, 15, px+18, 33, "#a86f5c"); s.r(px+2, 17, px+16, 31, c); s.e(px+5, 21, px+13, 29, "#fff4e0"); s.poly("#fff4e0", (px+5, 24), (px+5, 19), (px+9, 22)); s.poly("#fff4e0", (px+13, 24), (px+13, 19), (px+9, 22)); s.p(LINE, (px+7, 25), (px+11, 25))
    s.save("room")
def window(s, x, y):
    s.r(x-2, y-2, x+45, y+27, "#8a5a44"); s.r(x-1, y-1, x+44, y+26, "#fff4e0"); s.r(x+1, y+1, x+42, y+24, (0, 0, 0, 0))
    s.r(x+21, y+1, x+22, y+24, "#fff4e0"); s.r(x+1, y+12, x+42, y+12, "#fff4e0")
    s.r(x-4, y+27, x+47, y+29, "#d9a884"); s.r(x-4, y+27, x+47, y+27, "#f1c9a6")
    for side in (0, 1):  # curtains
        for i in range(9):
            h = 26 - i*i//5; c = "#f2a9b4" if i % 3 else "#e58f9f"; q = x-3+i if side == 0 else x+46-i
            s.r(q, y-3, q, y-3+h, c)
    s.r(x-6, y-5, x+49, y-4, "#a86f5c")

# ------------------------------------------------------------------ furniture
THEMES = {
 "strawberry": ("#f0a3b1", "#d97c91", "#ffe3e5", "#f5b5c0"),
 "cream":      ("#f3dfbc", "#d3b48b", "#fffaf0", "#eedbc6"),
 "honey":      ("#dba066", "#b57545", "#fbe0b4", "#ecb978"),
 "lavender":   ("#c7b2e6", "#9c84c6", "#f1e9fc", "#d3c0f0")}
WORN = ("#b9977c", "#8f6d58", "#d9c3aa", "#bfa58c")
def stool(t, nm, worn):
    a, b, f, g = t; s = S(24, 26)
    for x in (6, 16): s.r(x, 17, x+1, 23, b)
    s.r(7, 20, 16, 20, dark(b, .2)); s.e(4, 9, 19, 18, b); s.e(4, 7, 19, 16, a); s.e(6, 8, 17, 14, lite(a, .25))
    if worn: s.l(b, (8, 10), (12, 13)); s.p(b, (14, 10), (15, 11))
    s.outline().save(nm)
def chair(t, nm):
    a, b, f, g = t; s = S(24, 30)
    s.rr(4, 2, 19, 16, b, 4); s.rr(6, 4, 17, 14, f, 3); s.r(6, 12, 17, 14, g)
    s.poly(a, (10, 6), (11, 7), (12, 7), (13, 6), (14, 7), (14, 8), (12, 11), (11, 11), (9, 8), (9, 7))
    for x in (5, 17): s.r(x, 21, x+1, 27, b)
    s.rr(3, 14, 20, 23, a, 3); s.rr(4, 13, 19, 20, f, 3); s.r(5, 19, 18, 20, g)
    s.outline().save(nm)
def table(t, nm, worn):
    a, b, f, g = t; s = S(28, 30)
    s.r(12, 17, 15, 26, b); s.e(7, 24, 20, 28, b)
    s.e(1, 8, 26, 22, b); s.e(1, 5, 26, 19, a); s.e(4, 7, 23, 17, lite(a, .22))
    if worn: s.l(b, (7, 11), (12, 15)); s.l(b, (17, 9), (20, 11)); 
    else:
        s.e(5, 7, 22, 16, f); s.e(8, 9, 19, 14, lite(f, .5))
        for x in (3, 7, 12, 17, 21): s.r(x, 17-(x in (3, 21))*2, x+2, 19-(x in (3, 21))*2, f)
    s.outline().save(nm)
def counter(t, nm):
    a, b, f, g = t; s = S(26, 32)
    s.r(1, 10, 24, 30, a); s.r(1, 28, 24, 30, b); s.r(4, 14, 21, 25, lite(a, .2)); s.r(4, 14, 21, 14, b); s.r(4, 14, 4, 25, b)
    s.e(11, 19, 15, 22, b); s.p(b, (10, 18), (12, 17), (14, 17), (16, 18))
    s.r(1, 4, 24, 11, f); s.r(1, 10, 24, 11, g); s.r(1, 4, 24, 4, "#ffffff")
    return s.outline().save(nm)
def lamp(t, nm):
    a, b, f, g = t; s = S(24, 40)
    s.r(11, 16, 12, 35, b); s.e(6, 33, 17, 38, b); s.e(7, 32, 16, 36, a)
    s.poly(f, (7, 3), (16, 3), (20, 16), (3, 16)); s.r(3, 15, 20, 16, a); s.poly("#fff6cf", (9, 5), (13, 5), (14, 14), (8, 14))
    s.outline().save(nm)
def plant(t, nm):
    a, b, f, g = t; s = S(24, 36)
    G, D, L = "#84ad72", "#5f8a5c", "#aacb91"
    for i, (x, y) in enumerate([(3, 10), (13, 9), (7, 3), (2, 16), (14, 16), (8, 13)]):
        s.e(x, y, x+8, y+9, D if i < 2 else G); s.e(x+1, y+1, x+5, y+4, L)
    s.poly(a, (5, 23), (18, 23), (16, 34), (7, 34)); s.r(4, 21, 19, 24, f); s.r(7, 32, 16, 34, b); s.r(4, 24, 19, 24, g)
    s.outline("#48523f" if 0 else LINE).save(nm)
def tower(t, nm):
    a, b, f, g = t; s = S(28, 52)
    s.rr(2, 43, 25, 50, b, 2); s.rr(2, 41, 25, 47, f, 2)
    for y in range(12, 42, 3): s.r(8, y, 12, y+1, "#e8cfa8"); s.r(8, y+2, 12, y+2, "#c9a97c")
    for y in range(26, 42, 3): s.r(18, y, 21, y+1, "#e8cfa8"); s.r(18, y+2, 21, y+2, "#c9a97c")
    s.rr(13, 24, 26, 30, a, 2); s.rr(13, 22, 26, 27, f, 2)
    s.rr(1, 10, 19, 16, a, 3); s.rr(1, 6, 19, 13, f, 3); s.e(4, 7, 16, 11, g)
    s.l("#e79aa6", (23, 31), (23, 35)); s.e(21, 35, 25, 39, "#d9738a")
    s.outline().save(nm)
def bed(t, nm):
    a, b, f, g = t; s = S(28, 22)
    s.e(1, 4, 26, 20, b); s.e(1, 2, 26, 17, a); s.e(5, 5, 22, 15, dark(g, .1)); s.e(5, 6, 22, 16, f)
    for x in (3, 8, 13, 18, 23): s.p(lite(a, .5), (x, 17 if 5 < x < 22 else 13))
    s.outline().save(nm)
def rug(t, nm):
    a, b, f, g = t; s = S(72, 48)
    s.rr(1, 1, 70, 46, a, 12); s.rr(4, 4, 67, 43, f, 10); s.rr(7, 7, 64, 40, g, 8); s.rr(9, 9, 62, 38, f, 7)
    s.e(28, 21, 43, 32, g)
    for x, y in ((23, 16), (30, 11), (37, 11), (44, 16)): s.e(x, y, x+5, y+7, g)
    s.save(nm)
def post(t, nm):
    a, b, f, g = t; s = S(24, 34)
    s.rr(3, 27, 20, 32, b, 2); s.rr(3, 25, 20, 30, a, 2)
    for y in range(6, 27, 3): s.r(9, y, 14, y+1, "#ead3ae"); s.r(9, y+2, 14, y+2, "#c9a97c")
    s.rr(6, 2, 17, 7, f, 2); s.r(7, 6, 16, 7, g); s.outline().save(nm)
def bookshelf(t, nm):
    a, b, f, g = t; s = S(26, 42); rnd = random.Random(2)
    s.r(1, 2, 24, 40, a); s.r(1, 38, 24, 40, b); s.r(1, 2, 24, 3, lite(a))
    for y in (5, 16, 27):
        s.r(3, y, 22, y+9, dark(b, .35)); x = 3
        while x < 21:
            w = rnd.randint(2, 3); h = rnd.randint(6, 8); c = rnd.choice(["#e79aa6", "#c9b6e4", "#9cbf86", "#f2cf8d", "#fff4e0", "#d9738a"])
            if x+w > 22: break
            s.r(x, y+9-h, x+w-1, y+9, c); s.p(lite(c, .6), (x, y+11-h)); x += w + (rnd.random() < .2)
    s.outline().save(nm)
def furniture():
    for n, t in list(THEMES.items()):
        stool(t, "stool_"+n, True); chair(t, "chair_"+n); table(t, "table_"+n, True); table(t, "bistro_"+n, False)
        counter(t, "counter_"+n); lamp(t, "lamp_"+n); plant(t, "plant_"+n); tower(t, "tower_"+n); bed(t, "bed_"+n)
        rug(t, "rug_"+n); post(t, "post_"+n); bookshelf(t, "bookshelf_"+n)
    stool(WORN, "stool_worn", True); table(WORN, "table_worn", True); bed(WORN, "bed_worn")
def stations():
    def base():
        s = S(26, 42); a, b = "#e9b489", "#b57a5a"
        s.r(1, 20, 24, 40, a); s.r(1, 38, 24, 40, b); s.r(4, 25, 21, 35, lite(a, .25)); s.r(4, 25, 21, 25, b); s.r(12, 29, 13, 31, b)
        s.r(1, 15, 24, 21, "#fff4e0"); s.r(1, 20, 24, 21, "#e6ccb0"); return s
    s = base(); s.rr(4, 3, 21, 17, "#e58f9f", 2); s.r(4, 3, 21, 5, "#f9c4c9"); s.r(7, 9, 18, 16, "#6b4550"); s.r(6, 7, 19, 8, "#c56f80"); s.r(11, 9, 14, 10, "#e8e0da"); s.p("#fff6cf", (7, 5)); s.p("#a8d59a", (17, 5)); s.r(9, 15, 16, 16, "#cbb8b4")
    s.outline().save("st_coffee")
    s = base(); s.e(6, 6, 19, 17, "#c9b6e4"); s.e(8, 7, 14, 11, "#e6dbf6"); s.r(10, 4, 15, 6, "#a891d0"); s.r(12, 2, 13, 4, "#a891d0"); s.l("#c9b6e4", (19, 12), (22, 8), w=2); s.d.arc((2, 8, 8, 15), 60, 300, fill=rgb("#a891d0"), width=2)
    s.outline().save("st_tea")
    s = base(); s.r(1, 20, 24, 40, "#f6e6d2"); s.r(1, 38, 24, 40, "#cba98b"); s.r(4, 26, 21, 36, "#6b4550"); s.r(6, 28, 19, 34, "#8a5a5a"); s.r(4, 23, 21, 24, "#e58f9f"); s.r(3, 14, 22, 18, "#6b4550")
    s.rr(6, 6, 19, 16, "#d9738a", 2); s.r(6, 6, 19, 8, "#f2a9b4"); s.r(8, 8, 17, 9, "#7a4a38"); s.r(20, 9, 24, 10, "#8a5a44"); s.outline().save("st_stove")
    s = S(26, 42); s.r(1, 8, 24, 40, "#f2a9b4"); s.r(1, 38, 24, 40, "#c56f80"); s.r(1, 8, 24, 12, "#fff4e0"); s.r(4, 15, 21, 16, "#c56f80")
    for x in (6, 12, 18): s.p("#c56f80", (x, 10), (x+1, 10))
    s.rr(4, 19, 21, 34, "#6b4550", 2); s.rr(6, 21, 19, 32, "#f2a35e", 1); s.r(6, 27, 19, 27, "#8a5a5a"); s.e(8, 23, 12, 26, "#fbe0b4"); s.e(14, 23, 18, 26, "#fbe0b4"); s.r(5, 17, 20, 18, "#fffaf0")
    s.outline().save("st_oven")
    s = S(26, 42); s.rr(2, 2, 23, 40, "#cfe3d4", 3); s.r(2, 38, 23, 40, "#9dbda6"); s.r(2, 17, 23, 18, "#9dbda6"); s.r(4, 8, 5, 14, "#fffaf0"); s.r(4, 21, 5, 29, "#fffaf0")
    s.r(12, 6, 18, 11, "#fff4e0"); s.p("#d9738a", (14, 8), (16, 8), (15, 9)); s.r(11, 22, 16, 27, "#f9d9a8"); s.outline().save("st_fridge")
def objects():
    for o in (0, 1):
        s = S(34, 22); s.l("#8a5a44", (17, 0), (6, 6)); s.l("#8a5a44", (17, 0), (28, 6)); c = "#a9cf98" if o else "#e79aa6"
        s.rr(1, 6, 32, 20, "#8a5a44", 2); s.rr(3, 8, 30, 18, c, 1)
        F = {"O": ("###", "#.#", "#.#", "#.#", "###"), "P": ("###", "#.#", "###", "#..", "#.."), "E": ("###", "#..", "##.", "#..", "###"), "N": ("#.#", "###", "###", "###", "#.#"), "C": ("###", "#..", "#..", "#..", "###"), "L": ("#..", "#..", "#..", "#..", "###"), "S": ("###", "#..", "###", "..#", "###"), "D": ("##.", "#.#", "#.#", "#.#", "##.")}
        w = "OPEN" if o else "CLOSED"; x = 17-len(w)*2
        for ch in w:
            for j, r in enumerate(F[ch]):
                for i, q in enumerate(r):
                    if q == "#": s.p("#fffaf0" if not o else "#4d6b48", (x+i, 11+j))
            x += 4
        s.save("sign_open" if o else "sign_closed")
    s = S(26, 24); s.poly("#d9ac7c", (2, 9), (23, 9), (22, 22), (3, 22)); s.r(3, 9, 22, 12, "#8f5a3e"); s.poly("#e9c497", (2, 9), (0+1, 14), (5, 14), (6, 9)); s.poly("#e9c497", (23, 9), (24, 14), (20, 14), (19, 9)); s.r(11, 13, 14, 21, "#f2d7ae"); s.outline().save("box")
    rnd = random.Random(8)
    for k in range(3):
        s = S(22, 16)
        for _ in range(7):
            x, y = rnd.randint(2, 13), rnd.randint(4, 9); s.e(x, y, x+rnd.randint(4, 7), y+rnd.randint(3, 5), rnd.choice(["#b9a49c", "#c9b7ae", "#a8928c"]))
        for _ in range(4): s.p("#e3d6cd", (rnd.randint(4, 17), rnd.randint(5, 11)))
        s.save(f"dust{k}")
    s = S(14, 12); s.e(1, 1, 11, 10, "#e58f9f"); s.d.arc((2, 0, 14, 11), 90, 200, fill=rgb("#f9c4c9")); s.l("#f9c4c9", (3, 7), (8, 2)); s.l("#c56f80", (5, 9), (10, 5)); s.outline().save("yarn")
    s = S(12, 30); s.r(5, 0, 6, 20, "#c58647"); s.r(3, 19, 8, 21, "#d9738a"); s.poly("#f2cf8d", (3, 22), (8, 22), (10, 28), (1, 28)); s.l("#d9a95f", (4, 23), (3, 28)); s.l("#d9a95f", (7, 23), (8, 28)); s.outline().save("broom")
def items():
    def cup(liq, body, nm, extra=None):
        s = S(18, 18); s.e(1, 12, 15, 16, "#fff4e0"); s.d.arc((10, 6, 16, 12), 270, 90, fill=rgb(body), width=2); s.rr(3, 5, 12, 14, body, 2); s.e(3, 3, 12, 8, lite(body)); s.e(4, 4, 11, 7, liq)
        if extra: extra(s)
        s.outline().save(nm)
    cup("#6e4334", "#f7b8c2", "it_coffee"); cup("#d99a4e", "#d3c0f0", "it_tea"); cup("#8d5440", "#f9d9a8", "it_cocoa", lambda s: (s.r(5, 4, 6, 5, "#fff8ec"), s.r(8, 5, 9, 6, "#fff8ec")))
    cup("#c99872", "#fff4e0", "it_latte", lambda s: s.p("#fff8ec", (6, 5), (7, 6), (8, 5), (7, 5)))
    def cookies(c, chip, nm):
        s = S(18, 18); s.e(0+1, 9, 16, 16, "#fff4e0"); s.e(2, 5, 9, 12, c); s.e(8, 6, 15, 13, c); s.e(5, 2, 12, 9, lite(c, .15))
        for q in ((7, 5), (10, 4), (9, 7), (4, 9), (11, 10), (13, 9)): s.p(chip, q)
        s.outline().save(nm)
    cookies("#e6b06c", "#a8683f", "it_cookies"); cookies("#8d5440", "#f9d9a8", "it_choc_cookies")
    def jar(c, nm, sack=False):
        s = S(18, 18)
        if sack: s.rr(3, 5, 14, 16, "#ecd0a6", 3); s.r(5, 2, 12, 5, "#d9ac7c"); s.e(6, 8, 11, 13, c)
        else: s.rr(4, 5, 13, 16, "#fffaf2", 2); s.r(5, 8, 12, 15, c); s.r(4, 2, 13, 5, "#c98f74")
        s.outline().save(nm)
    jar("#6e4334", "in_beans", True); jar("#8fb57c", "in_tea"); jar("#8d5440", "in_cocoa"); jar("#fffaf0", "in_flour", True); jar("#f7b8c2", "in_sugar")
    s = S(18, 18); s.poly("#fffaf0", (4, 7), (8, 2), (13, 7), (13, 16), (4, 16)); s.r(4, 10, 13, 13, "#a9c9ea"); s.outline().save("in_milk")
    s = S(18, 18); s.rr(2, 8, 15, 14, "#f7d98a", 1); s.r(2, 8, 15, 9, "#fdf0bd"); s.r(10, 8, 15, 14, "#fffaf0"); s.outline().save("in_butter")
    # Cat Dollar: ears break the top border
    G, C = "#b9d9ad", "#f7f2dc"
    s = S(40, 26); s.poly("#7fae7c", (12, 6), (13, 0), (19, 5)); s.poly("#7fae7c", (27, 6), (26, 0), (20, 5)); s.p("#f7b8c2", (14, 3), (14, 4), (25, 3), (25, 4))
    s.rr(1, 5, 38, 24, "#7fae7c", 2); s.rr(2, 6, 37, 23, C, 1); s.r(4, 8, 35, 21, G)
    for x, y in ((7, 11), (32, 11), (7, 18), (32, 18)): s.p("#8fbf8a", (x, y+1), (x-1, y), (x+1, y), (x, y-1), (x, y))
    s.e(12, 7, 27, 22, "#fff4e0"); s.p(LINE, (16, 13), (16, 14), (23, 13), (23, 14)); s.p("#e58f9f", (19, 16), (20, 16)); s.p(LINE, (18, 18), (21, 18), (19, 17), (20, 17)); s.p("#f7b8c2", (14, 16), (25, 16))
    for q in ((9, 15, 13, 15), (9, 18, 13, 17), (26, 15, 30, 15), (26, 17, 30, 18)): s.l("#8a7a5c", q[:2], q[2:])
    for x in (4, 35):
        for y in (8, 21): s.p("#e8bf5a", (x, y))
    s.outline("#4f7a52").save("bill")
    s = S(13, 12); s.e(1, 1, 6, 6, "#ee7f95"); s.e(6, 1, 11, 6, "#ee7f95"); s.poly("#ee7f95", (1, 5), (11, 5), (6, 10)); s.p("#ffd9de", (3, 3), (4, 2)); s.outline("#a8485f").save("heart")
    s = S(12, 11); s.e(3, 5, 8, 9, "#e58f9f")
    for x, y in ((1, 3), (4, 1), (7, 1), (9, 3)): s.r(x, y, x+1, y+1, "#e58f9f")
    s.save("paw")
    s = S(9, 9); s.l("#fff6cf", (4, 0), (4, 8)); s.l("#fff6cf", (0, 4), (8, 4)); s.r(3, 3, 5, 5, "#ffffff"); s.save("sparkle")
    s = S(15, 15); s.poly("#f7cf6b", (7, 1), (9, 5), (13, 6), (10, 9), (11, 13), (7, 11), (3, 13), (4, 9), (1, 6), (5, 5)); s.p("#fff3c4", (6, 5), (5, 7)); s.outline("#a8743c").save("star"); g = s.im.convert("LA").convert("RGBA"); s.im = Image.blend(g, Image.new("RGBA", g.size, (255, 235, 220, 255)), .5); s.im.putalpha(g.getchannel("A")); s.save("star_off")
    s = S(26, 24); s.rr(1, 1, 24, 18, "#fffaf0", 5); s.poly("#fffaf0", (9, 18), (16, 18), (12, 22)); s.outline().save("bubble")
    s = S(9, 13); s.r(3, 1, 5, 7, "#e58f9f"); s.r(3, 10, 5, 11, "#e58f9f"); s.save("bang")
    g = Image.new("RGBA", (64, 64)); q = g.load()
    for y in range(64):
        for x in range(64):
            d = ((x-31.5)**2+(y-31.5)**2)**.5/32; v = max(0, 1-d)
            q[x, y] = (255, 206, 140, int(255*v*v*.8))
    g.save(os.path.join(OUT, "glow.png"))
    g = Image.new("RGBA", (24, 10)); d = ImageDraw.Draw(g); d.ellipse((1, 1, 22, 8), fill=(80, 40, 50, 60)); g.save(os.path.join(OUT, "shadow.png"))

# ------------------------------------------------------------------ people: 9 frames of 24x36
# down0 down1 down2 | up0 up1 up2 | side0 side1 side2   (side faces right)
def person(nm, skin, hair, style, shirt, legs, apron=None, acc=None):
    sheet = S(24*9, 36); hd, sd = dark(hair, .22), dark(shirt, .2); skd = mix(skin, "#c0605a", .28)
    for i in range(9):
        view, f = ("down", "up", "side")[i//3], i % 3; s = S(24, 36); bob = 1 if f else 0
        # legs
        if view != "side":
            for k, x in enumerate((8, 13)):
                up = 2 if f == k+1 else 0; s.r(x, 27, x+2, 33-up, legs); s.r(x, 32-up, x+2, 33-up, dark("#8a5a44", .3))
        else:
            for x in ((10, 12) if f == 0 else (7, 14) if f == 1 else (9, 12)): s.r(x, 27, x+2, 33, legs); s.r(x, 32, x+3, 33, dark("#8a5a44", .3))
        y = -bob
        # back hair
        if style in ("long", "wavy") and view != "up": s.rr(5, 8+y, 18, 23+y, hd, 4)
        # body
        b0, b1 = (6, 17) if view != "side" else (8, 16)
        s.rr(b0, 18+y, b1, 29+y, shirt, 3); s.r(b0+1, 27+y, b1-1, 29+y, sd)
        sw = (0, 1, -1)[f]
        if view != "side":
            for k, x in enumerate((4, 18)): s.rr(x, 19+y, x+2, 25+y+(sw if k else -sw), sd, 1); s.r(x, 25+y+(sw if k else -sw), x+2, 26+y+(sw if k else -sw), skin)
        else: s.rr(11+sw*2, 20+y, 13+sw*2, 25+y, sd, 1); s.r(11+sw*2, 25+y, 13+sw*2, 26+y, skin)
        if apron:
            if view == "down": s.r(8, 21+y, 15, 29+y, apron); s.p(dark(apron, .15), *[(x, 29+y) for x in range(8, 16)]); s.r(9, 18+y, 9, 21+y, apron); s.r(14, 18+y, 14, 21+y, apron); s.r(11, 25+y, 12, 26+y, "#e58f9f"); s.p("#e58f9f", (10, 24+y), (13, 24+y))
            elif view == "up": s.r(6, 23+y, 17, 24+y, apron); s.r(10, 25+y, 13, 27+y, apron)
            else: s.r(13, 21+y, 16, 29+y, apron)
        # head
        s.e(4, 4+y, 19, 20+y, skin); 
        if view == "down":
            if style != "bald":
                s.d.chord((3, 1+y, 20, 19+y), 180, 360, fill=rgb(hair)); s.r(3, 9+y, 4, 14+y, hair); s.r(19, 9+y, 20, 14+y, hair)
                if style == "short": s.poly(hair, (5, 9+y), (12, 9+y), (6, 12+y))
                if style in ("bob", "long", "wavy"): s.r(3, 10+y, 5, 17+y, hair); s.r(18, 10+y, 20, 17+y, hair); s.poly(hair, (5, 10+y), (15, 10+y), (5, 13+y))
                if style == "bun": s.poly(hair, (5, 9+y), (18, 9+y), (18, 12+y)); 
                if style == "curly":
                    for q in ((2, 6), (5, 2), (10, 0), (15, 2), (17, 6)): s.e(q[0], q[1]+y if q[1]+y >= 0 else 0, q[0]+5, q[1]+5+y, hair)
                s.d.arc((5, 3+y, 18, 14+y), 215, 275, fill=lite(hair, .3))
            else: s.r(3, 10+y, 4, 15+y, hair); s.r(19, 10+y, 20, 15+y, hair)
            s.r(8, 12+y, 8, 14+y, LINE); s.r(15, 12+y, 15, 14+y, LINE); s.p("#fff8ec", (8, 12+y), (15, 12+y))
            s.r(6, 15+y, 7, 16+y, skd); s.r(16, 15+y, 17, 16+y, skd); s.r(11, 16+y, 12, 16+y, dark(skin, .4))
            if acc == "beard": s.rr(7, 16+y, 16, 21+y, "#f3ece4", 3); s.r(11, 17+y, 12, 17+y, skd)
            if acc == "glasses": s.d.rectangle((6, 11+y, 10, 15+y), outline=rgb("#7a5a6a")); s.d.rectangle((13, 11+y, 17, 15+y), outline=rgb("#7a5a6a")); s.r(11, 12+y, 12, 12+y, "#7a5a6a")
        elif view == "up":
            if style != "bald": s.e(3, 1+y, 20, 19+y, hair); s.d.arc((6, 4+y, 17, 15+y), 210, 300, fill=lite(hair, .3))
            else: s.r(4, 11+y, 19, 16+y, hair)
            if style in ("long", "wavy", "bob"): s.rr(3, 8+y, 20, (24 if style != "bob" else 19)+y, hair, 4)
            if style == "curly":
                for q in ((2, 6), (5, 2), (10, 0), (15, 2), (17, 6), (3, 11), (16, 11)): s.e(q[0], max(0, q[1]+y), q[0]+5, q[1]+5+y, hair)
        else:
            if style != "bald":
                s.d.chord((3, 1+y, 20, 19+y), 160, 350, fill=rgb(hair)); s.rr(3, 7+y, 9, (23 if style in ("long", "wavy") else 18 if style == "bob" else 14)+y, hair, 2); s.d.arc((5, 3+y, 17, 14+y), 215, 275, fill=lite(hair, .3))
                if style == "curly":
                    for q in ((2, 6), (5, 2), (10, 0), (14, 2), (2, 10)): s.e(q[0], max(0, q[1]+y), q[0]+5, q[1]+5+y, hair)
            else: s.r(4, 10+y, 7, 15+y, hair)
            s.r(16, 12+y, 16, 14+y, LINE); s.r(14, 15+y, 15, 16+y, skd); s.p(skd, (20, 14+y))
            if acc == "beard": s.rr(13, 16+y, 18, 21+y, "#f3ece4", 2)
            if acc == "glasses": s.d.rectangle((14, 11+y, 18, 15+y), outline=rgb("#7a5a6a")); s.r(9, 12+y, 13, 12+y, "#7a5a6a")
        if style == "bun": s.e(8, max(0, -1+y), 15, 5+y, hair)
        if acc and acc.startswith("#"):  # hat
            c = acc; s.d.chord((3, 0, 20, 15+y), 180, 360, fill=rgb(c)); s.r(3, 7+y, 20, 8+y, dark(c, .2)); 
            if view == "side": s.r(18, 8+y, 22, 9+y, dark(c, .2))
        s.outline(); sheet.im.paste(s.im, (i*24, 0))
    sheet.save(nm)
def people():
    person("p_player", "#f6cfae", "#8a4f3d", "bob", "#f2a9b4", "#7f6a9c", "#fff4e0")
    person("p_alder", "#eec3a2", "#e8e0da", "bald", "#8fae84", "#7a5d4c", acc="beard")
    person("p_priya", "#c08660", "#3f2a35", "long", "#f2b45f", "#5f6f9c")
    person("p_tomas", "#e6b48f", "#6b3f2f", "wavy", "#8bb7c4", "#6d5a55", acc="#8c4f63")
    person("p_marcus", "#8f5b43", "#2f2229", "short", "#dfe6f0", "#59607d", acc="glasses")
    person("p_mei", "#f6d3b2", "#352733", "bun", "#e98a7d", "#8a5a6a")
    person("p_dottie", "#f3cdb0", "#d9cfe0", "curly", "#c9a3dc", "#8b6a9c", acc="glasses")
    person("p_elena", "#d9a17c", "#5a3530", "bun", "#9fd0c8", "#6f97a8")
    person("p_hugo", "#f0c6a4", "#b5633c", "short", "#7d6f9c", "#574a55", acc="glasses")
    person("p_kit", "#a86f4f", "#e07f93", "curly", "#f6d67a", "#5c6a5e")
    person("p_wren", "#dba882", "#cfc6c2", "short", "#5f7fa3", "#4f566e", acc="#46597f")
    person("p_juniper", "#7d4d3a", "#33242c", "wavy", "#a7c98f", "#8a6a4f")
    person("p_guest0", "#f4d0b0", "#e0b060", "long", "#f7b8c2", "#8fa3c4")
    person("p_guest1", "#b97f5a", "#4a2f2c", "short", "#f1a874", "#6a6f8c")
    person("p_guest2", "#efc4a0", "#7a3f4a", "bob", "#a9cf98", "#9a7a6a")
    person("p_guest3", "#94603f", "#2f2229", "bun", "#d3c0f0", "#7a6a8c")
    person("p_guest4", "#f2cba9", "#a8683f", "curly", "#fff0d6", "#6f8c86")
    person("p_guest5", "#d8a27c", "#39303c", "short", "#e58f9f", "#5a5a72", acc="#f2cf8d")

# ------------------------------------------------------------------ cats: 14 frames of 30x26
FR = ["walk0", "walk1", "walk2", "sit0", "sit1", "blink", "sleep0", "sleep1", "loaf", "groom0", "groom1", "play0", "play1", "stretch"]
def cat(nm, fur, belly, stripe, eye, pattern, longhair=False):
    sheet = S(30*len(FR), 26); D = dark(fur, .2)
    def ears(s, x, y, w=14):
        s.poly(fur, (x, y+5), (x+1, y-2), (x+6, y+2)); s.poly(fur, (x+w-1, y+5), (x+w-2, y-2), (x+w-7, y+2)); s.p("#f2a9b4", (x+2, y+1), (x+2, y+2), (x+w-3, y+1), (x+w-3, y+2))
    def face(s, x, y, closed=False, look=0):
        e0, e1 = x+3+look, x+10+look
        if closed: s.r(e0, y+6, e0+1, y+6, LINE); s.r(e1-1, y+6, e1, y+6, LINE)
        else:
            s.r(e0, y+4, e0+1, y+6, LINE); s.r(e1-1, y+4, e1, y+6, LINE)
            s.p("#fffaf0", (e0, y+5), (e1-1, y+5)); s.p(eye, (e0, y+6), (e0+1, y+6), (e1-1, y+6), (e1, y+6))
        s.p("#f2a9b4", (x+1+look, y+7), (x+12+look, y+7))
        s.p("#e58f9f", (x+6+look, y+7), (x+7+look, y+7)); s.p(D, (x+6+look, y+8), (x+7+look, y+8))
    def headf(s, x, y, closed=False, look=0):  # 14x11 front head
        ears(s, x, y); s.e(x, y, x+13, y+10, fur)
        s.e(x+4+look, y+6, x+9+look, y+10, belly)
        if pattern == "tabby": s.r(x+6, y, x+7, y+2, stripe); s.p(stripe, (x+4, y+1), (x+9, y+1), (x, y+5), (x+1, y+5), (x+12, y+5), (x+13, y+5), (x+1, y+7), (x+12, y+7))
        if pattern == "nose": s.e(x+4+look, y+3, x+9+look, y+8, stripe)
        face(s, x, y, closed, look)
    def bodymarks(s, x0, y0, x1, y1):
        if pattern == "tabby":
            for x in range(x0+2, x1-1, 4): s.l(stripe, (x, y0), (x, y0+3))
    for i, f in enumerate(FR):
        s = S(30, 26)
        if f.startswith("walk") or f in ("stretch", "play1"):
            k = int(f[-1]) if f.startswith("walk") else 0; dy = (0, -1, 0)[k] if k < 3 else 0
            tip = (3, 1, 4)[k]
            s.l(D, (5, 15), (3, 11), (tip, 6), w=3); s.r(tip-1, 4, tip+1, 6, stripe if pattern != "solid" else fur)
            legx = ((6, 9, 16, 19), (5, 11, 14, 20), (7, 8, 17, 18))[k]
            if f == "stretch":
                s.poly(fur, (4, 11), (10, 10), (22, 17), (22, 22), (5, 19)); s.r(5, 17, 7, 24, D); s.r(9, 17, 10, 24, fur); s.r(18, 21, 27, 24, fur); s.r(25, 24, 28, 24, belly); headf(s, 14, 11, True)
            else:
                for j, x in enumerate(legx): s.r(x, 18, x+1, 24, D if j % 2 else fur); s.r(x, 24, x+1, 24, belly)
                s.rr(4, 11+dy, 21, 20+dy, fur, 5); s.r(8, 19+dy, 18, 20+dy, belly); bodymarks(s, 5, 11+dy, 18, 20)
                if longhair: s.r(6, 21+dy, 16, 21+dy, D)
                headf(s, 14, 4+dy, False, 1)
        elif f.startswith("sleep"):
            b = 1 if f == "sleep1" else 0
            s.e(3, 10-b, 26, 24, fur); bodymarks(s, 8, 10-b, 20, 22); s.d.arc((3, 11, 26, 25), 20, 150, fill=D, width=3); headf(s, 13, 12, True)
        elif f == "loaf":
            s.rr(4, 13, 25, 24, fur, 6); bodymarks(s, 6, 13, 24, 20); s.r(9, 23, 20, 24, belly); headf(s, 8, 6, False)
        else:
            up = f == "sit1"
            s.l(D, (20, 23), (25, 22), (26, 16 if up else 19), w=3)
            s.e(7, 11, 22, 25, fur); s.e(11, 14, 18, 24, belly); bodymarks(s, 8, 14, 11, 20); bodymarks(s, 17, 14, 22, 20)
            s.r(10, 20, 12, 24, fur); s.r(17, 20, 19, 24, fur); s.r(10, 24, 12, 24, belly); s.r(17, 24, 19, 24, belly)
            if f.startswith("groom"):
                headf(s, 8, 4+(f == "groom1"), True); s.r(16, 12-(f == "groom1"), 19, 19, fur); s.e(15, 10+(f == "groom1"), 19, 14+(f == "groom1"), belly); s.p("#ee7f95", (15, 12))
            elif f == "play0": headf(s, 6, 4, False); s.l(fur, (20, 16), (26, 9), w=3); s.r(25, 7, 27, 9, belly)
            else: headf(s, 8, 3, f == "blink")
        s.outline(); sheet.im.paste(s.im, (i*30, 0))
    sheet.save(nm)
def cats():
    cat("c_biscuit", "#eda55c", "#fff1dc", "#cf7d3c", "#8fb57c", "tabby")
    cat("c_pudding", "#f7e2bd", "#fffaf0", "#e3bd8a", "#7fb0cf", "solid")
    cat("c_smudge", "#a9a5b4", "#ece8ee", "#6d6678", "#f2cf6d", "nose")
room(); furniture(); stations(); objects(); items(); people(); cats()
def icon():
    c = Image.open(os.path.join(OUT, "c_biscuit.png")).crop((90, 0, 120, 26)); s = S(32, 32); s.rr(0, 0, 31, 31, "#f7b8c2", 6); s.e(3, 18, 28, 30, "#ffe3e5"); s.im.alpha_composite(c, (1, 4)); s.im.resize((256, 256), 0).save(os.path.join(OUT, "icon.png"))
icon()
