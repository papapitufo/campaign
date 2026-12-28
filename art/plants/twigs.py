# Leafy twigs for the trees of Meridian, laid out from scanned single leaves (ambientCG LeafSet, CC0). One sheet, 4 x 4 cells, stem at the bottom of each.
# rows: broad (plane tree), small (elm, locust), blossom (cherry), needles x2 + ivy x2.   Run: python twigs.py <folder with LeafSets unpacked> <out png>
import sys, glob, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
from scipy import ndimage
SRC, OUT = sys.argv[1:3]; N = 512; K = 2; random.seed(5); sheet = Image.new("RGBA", (N * 4, N * 4), (0, 0, 0, 0))

def leaves(n, least=.004):
    c = Image.open(glob.glob(f"{SRC}/{n}/*_Color.jpg")[0]).convert("RGB"); o = Image.open(glob.glob(f"{SRC}/{n}/*_Opacity.jpg")[0]).convert("L"); a = np.array(o) > 100
    lab, k = ndimage.label(ndimage.binary_dilation(a, iterations=3)); out = []; im = c.copy(); im.putalpha(o)
    for s in ndimage.find_objects(lab):
        h, w = s[0].stop - s[0].start, s[1].stop - s[1].start
        if h * w > least * a.size: out.append(im.crop((s[1].start, s[0].start, s[1].stop, s[0].stop)))
    print(n, len(out), [q.size for q in out][:4]); return out

def place(cv, leaf, foot, ang, size, tone, warm): # foot = where the stalk joins, ang = the way the leaf points, 0 up, clockwise
    q = leaf.copy(); q.thumbnail((size, size), Image.LANCZOS); w, h = q.size
    a = q.getchannel("A"); rgb = ImageEnhance.Brightness(q.convert("RGB")).enhance(tone); r, g, b = rgb.split(); r = r.point(lambda v: min(255, int(v * warm))); q = Image.merge("RGB", (r, g, b)); q.putalpha(a)
    pad = Image.new("RGBA", (2 * max(w, h) * 2, 2 * max(w, h) * 2), (0, 0, 0, 0)); m = pad.width // 2; pad.paste(q, (m - w // 2, m - h)); pad = pad.rotate(-ang, Image.BICUBIC, center=(m, m))
    sh = Image.new("RGBA", pad.size, (8, 14, 4, 0)); sh.putalpha(pad.getchannel("A").filter(ImageFilter.GaussianBlur(5)).point(lambda v: int(v * .55)))
    at = (int(foot[0] - m), int(foot[1] - m)); under = cv.getchannel("A"); lay = Image.new("RGBA", cv.size, (0, 0, 0, 0)); lay.paste(sh, (at[0] + 3, at[1] + 7)); la = np.minimum(np.array(lay.getchannel("A")), np.array(under)); lay.putalpha(Image.fromarray(la)); cv.alpha_composite(lay) # shade only what is there
    lay = Image.new("RGBA", cv.size, (0, 0, 0, 0)); lay.paste(pad, at); cv.alpha_composite(lay)

def stem(cv, pts, w0, w1, col):
    d = ImageDraw.Draw(cv)
    for i in range(len(pts) - 1): t = i / len(pts); d.line([pts[i], pts[i + 1]], fill=col, width=max(2, int(w0 + (w1 - w0) * t))); 

def walk(p, ang, long, n, bend): # a slightly crooked line
    pts = [p]; c = random.uniform(-bend, bend)
    for i in range(n): ang += c + random.uniform(-4, 4); p = (p[0] + math.sin(math.radians(ang)) * long / n, p[1] - math.cos(math.radians(ang)) * long / n); pts.append(p)
    return pts, ang

def twig(set_, size, shoots, per, tone=(.62, 1.0), wood=(70, 52, 34, 255), spread=(38, 72)):
    M = N * K; cv = Image.new("RGBA", (M, M), (0, 0, 0, 0)); main, _ = walk((M / 2, M - 4), random.uniform(-6, 6), M * .80, 14, 2.0); stem(cv, main, 13, 5, wood); jobs = []
    lines = [(main, 0)]
    for i in range(shoots):
        k = 2 + int(i * (len(main) - 4) / shoots); s = 1 if i % 2 else -1; pts, _ = walk(main[k], s * random.uniform(38, 62), M * random.uniform(.26, .40) * (1.05 - .45 * i / shoots), 7, 3.5); stem(cv, pts, 7, 3, wood); lines.append((pts, s))
    for pts, s in lines:
        n = per if s else per + 3
        for j in range(n):
            t = (j + .6) / n if s else .25 + .75 * (j + .6) / n; f = t * (len(pts) - 1); k = min(int(f), len(pts) - 2); p = tuple(pts[k][q] + (pts[k + 1][q] - pts[k][q]) * (f - k) for q in (0, 1))
            way = math.degrees(math.atan2(pts[k + 1][0] - pts[k][0], pts[k][1] - pts[k + 1][1])); side = 1 if j % 2 else -1; a = way + side * random.uniform(*spread) * (1 - .8 * (j == n - 1)); jobs.append((random.random() + t * .7, p, a))
    jobs.sort()
    for i, (_, p, a) in enumerate(jobs):
        reach = size * M; tip = (p[0] + math.sin(math.radians(a)) * reach * .9, p[1] - math.cos(math.radians(a)) * reach * .9)
        if not (4 < tip[0] < M - 4 and 4 < tip[1] < M - 4): continue
        t = i / len(jobs); place(cv, random.choice(set_), p, a, reach * random.uniform(.78, 1.12), (tone[0] + (tone[1] - tone[0]) * t) * random.uniform(.90, 1.10), random.uniform(.88, 1.10))
    return cv.resize((N, N), Image.LANCZOS)

broad = leaves("010"); small = [q for q in leaves("024")]; ivy = leaves("017"); fir = leaves("019"); elm = leaves("014")
for i in range(4): sheet.paste(twig(broad, .205, 6, 4, (.42, .80)), (i * N, 0))
for i in range(4): sheet.paste(twig(small + elm, .125, 8, 7, (.55, .92)), (i * N, N))
def petals(M=160): # one flower
    im = Image.new("RGBA", (M, M), (0, 0, 0, 0))
    for k in range(5):
        p = Image.new("RGBA", (M, M), (0, 0, 0, 0)); d = ImageDraw.Draw(p); d.ellipse((M * .34, M * .04, M * .66, M * .50), fill=(250, 205, 215, 255)); d.ellipse((M * .42, M * .30, M * .58, M * .52), fill=(226, 120, 150, 255)); d.polygon([(M * .47, 0), (M * .53, 0), (M * .5, M * .10)], fill=(0, 0, 0, 0))
        im.alpha_composite(p.filter(ImageFilter.GaussianBlur(1.5)).rotate(72 * k + random.uniform(-6, 6), Image.BICUBIC))
    d = ImageDraw.Draw(im)
    for k in range(9): a = random.uniform(0, 6.3); r = random.uniform(.03, .12) * M; x, y = M / 2 + math.cos(a) * r, M / 2 + math.sin(a) * r; d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=(240, 200, 90, 255))
    return im
flowers = [petals() for _ in range(6)]
for i in range(4): sheet.paste(twig(flowers, .10, 9, 9, (.74, 1.0), (62, 36, 30, 255), (10, 170)), (i * N, 2 * N))
def spray(): # needles: a scanned sprig along every shoot
    M = N * K; cv = Image.new("RGBA", (M, M), (0, 0, 0, 0)); g = [q.rotate(90, expand=True) for q in fir] # tips up
    for i in range(9): t = i / 9; s = 1 if i % 2 else -1; place(cv, random.choice(g), (M / 2, M * (.95 - .66 * t)), s * random.uniform(38, 58), M * (.50 - .20 * t), .55 + .35 * t, .95)
    place(cv, random.choice(g), (M / 2, M * .72), 0, M * .66, 1.0, .95); return cv.resize((N, N), Image.LANCZOS)
def mat(): # ivy: a sheet of overlapping leaves, thinner towards the edge
    M = N * K; cv = Image.new("RGBA", (M, M), (0, 0, 0, 0)); js = []
    for _ in range(150):
        x, y = random.random(), random.random(); e = min(x, 1 - x, y, 1 - y)
        if random.random() < min(1, .25 + e * 5): js.append((x, y))
    for i, (x, y) in enumerate(js): place(cv, random.choice(ivy), (x * M * .84 + M * .08, y * M * .80 + M * .04), 180 + random.uniform(-55, 55), M * random.uniform(.10, .17), .45 + .45 * i / len(js), random.uniform(.85, 1.0))
    return cv.resize((N, N), Image.LANCZOS)
sheet.paste(spray(), (0, 3 * N)); sheet.paste(spray(), (N, 3 * N)); sheet.paste(mat(), (2 * N, 3 * N)); sheet.paste(mat(), (3 * N, 3 * N))
sheet.save(OUT)
