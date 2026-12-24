# Squeezes real Midtown Manhattan (NYC Open Data "BUILDING" footprints and roof heights) into the game's street grid.
# usage: python bake.py uv.json out.gd preview.png     (uv.json: [height m, [[east, south] metres from 5th Av & 59th St], year])
import json, math, sys
from PIL import Image, ImageDraw
real = json.load(open(sys.argv[1]))
AV = [(-196,-1760),(-138,-1403),(-78,-855),(-10,-307),(50,3),(104,313),(156,841),(196,1290)]
ST = [(-200,-900),(-130,-330),(-88,0),(-48,330),(-8,750),(32,1085),(72,1380),(112,1700),(152,2018),(194,2340)]
WIDE = {-88:7, 72:7, 152:7}
SCALE = 0.33
def warp(v, t):
    for (g0,r0),(g1,r1) in zip(t, t[1:]):
        if v <= r1: return g0+(v-r0)/(r1-r0)*(g1-g0)
    return g1+(v-r1)*0.13
def broadway(z): # centre line and half width
    pts = [(-96,-80),(-88,-78),(38,-44),(152,-10),(200,4)]
    for (z0,x0),(z1,x1) in zip(pts,pts[1:]):
        if z <= z1: return x0+(z-z0)/(z1-z0)*(x1-x0)
    return 4
def bw(z): return 9.5 if 2 < z < 70 else 6.0
keep = [ # room for the landmarks: x0 z0 x1 z1
 (-75,-215,47,-92),(-3,-3,43,27),(-3,79,43,107),(57,-43,76,-13),(15,159,43,188),(108,37,136,65),(60,37,118,65),(90,14,118,30),
 (-104,-124,-85,-95),(182,46,200,78),(-71,159,-44,190),(82,-81,97,-62),(-154,-60,-145,200)]
b = []
for h, ring, year in real:
    p = [(warp(u,AV), warp(v,ST)) for u, v in ring]
    x0,x1 = min(q[0] for q in p), max(q[0] for q in p); z0,z1 = min(q[1] for q in p), max(q[1] for q in p)
    b.append((x0,z0,x1,z1,h,year))
lots = []
def add(x0,z0,x1,z1):
    for k in keep: # cut away landmark ground
        if x0 < k[2] and x1 > k[0] and z0 < k[3] and z1 > k[1]:
            parts = [(x0,z0,k[0],z1),(k[2],z0,x1,z1),(x0,z0,x1,k[1]),(x0,k[3],x1,z1)]
            parts = [q for q in parts if q[2]-q[0] >= 9 and q[3]-q[1] >= 9]
            if not parts: return
            return add(*max(parts, key=lambda q:(q[2]-q[0])*(q[3]-q[1])))
    if z1 > -100: # Broadway
        m = [broadway(z) for z in (z0,z1)]; hw = max(bw(z0),bw(z1),bw((z0+z1)/2)); a, c = min(m)-hw, max(m)+hw
        if x0 < c and x1 > a:
            if a-x0 >= 8: add(x0,z0,a,z1)
            if x1-c >= 8: add(c,z0,x1,z1)
            return
    if (abs(x0)**4+abs(z0)**4)**.25 > 203 or (abs(x1)**4+abs(z1)**4)**.25 > 203 or (abs(x0)**4+abs(z1)**4)**.25 > 203 or (abs(x1)**4+abs(z0)**4)**.25 > 203: return
    area = 0; acc = []
    for q in b:
        w = min(x1,q[2])-max(x0,q[0]); d = min(z1,q[3])-max(z0,q[1])
        if w > 0 and d > 0: acc.append((q[4], w*d, q[5])); area += w*d
    if not acc: return
    acc.sort(reverse=True); s = 0; h, year = acc[0][0], acc[0][2]
    if h < 150 or acc[0][1] < 12:   # a real giant keeps its height; otherwise what is typical of the taller third
        for a in acc:
            s += a[1]
            if s >= area*0.30: h, year = a[0], a[2]; break
    lots.append([round(x0,1),round(z0,1),round(x1,1),round(z1,1),round(max(9.9,h*SCALE)),year])
for (ax,_),(bx,_) in zip(AV,AV[1:]):
    for (az,_),(bz,_) in zip(ST,ST[1:]):
        x0,x1 = ax+(7 if ax>-196 else 6), bx-(7 if bx<196 else 6); z0,z1 = az+WIDE.get(az,5), bz-WIDE.get(bz,5)
        rows = 2 if (z1-z0) > 22 else 1
        n = max(1, round((x1-x0)/15)); nz = 2
        if z1-z0 > 45: nz = 4
        for i in range(n):
            for j in range(nz):
                g = 0.0 if nz == 2 else 1.5
                add(x0+(x1-x0)*i/n, z0+(z1-z0)*j/nz, x0+(x1-x0)*(i+1)/n, z0+(z1-z0)*(j+1)/nz)
print(len(lots), 'lots; tallest', sorted(l[4] for l in lots)[-8:], 'low', sum(l[4] < 17 for l in lots))
o = open(sys.argv[2],'w')
o.write('class_name Midtown\n# Baked by art/midtown/bake.py from NYC Open Data building footprints: every lot has the relative height and age of the real one.\n# x0, z0, x1, z1, height, year\nconst LOTS := [\n')
for l in lots: o.write('\t[%s],\n' % ', '.join(map(str,l)))
o.write(']\n'); o.close()
im = Image.new('RGB',(1200,1200),(60,90,110)); d = ImageDraw.Draw(im); f = lambda x,z:((x+240)*2.5,(z+240)*2.5)
poly=[]
for i in range(200):
    a=i*math.tau/200; c,s=math.cos(a),math.sin(a); r=204/(abs(c)**4+abs(s)**4)**.25; poly.append(f(c*r,s*r))
d.polygon(poly,fill=(215,213,205)); 
for k in keep: d.rectangle([f(k[0],k[1]),f(k[2],k[3])],fill=(190,205,170))
for z in range(-96,200,2): d.ellipse([f(broadway(z)-2,z-2),f(broadway(z)+2,z+2)],fill=(240,190,60))
for l in lots:
    t=min(l[4]/90,1); d.rectangle([f(l[0]+.4,l[1]+.4),f(l[2]-.4,l[3]-.4)],fill=(int(235-t*200),int(200-t*170),int(160-t*40)))
im.save(sys.argv[3])
