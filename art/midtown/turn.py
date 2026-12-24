# Step 1: turns the raw NYC footprints (b.json from https://data.cityofnewyork.us/resource/5zhs-2jue.json, Midtown box) so avenues run straight, and draws them.
import json,math
from PIL import Image,ImageDraw,ImageFont
b=json.load(open('b.json')); print(len(b))
O=(40.7644,-73.9730) # 5th & 59th
kx=111320*math.cos(math.radians(40.757)); ky=110950
def en(lat,lon): return ((lon-O[1])*kx,(lat-O[0])*ky)
e,n=en(40.7484,-73.9846) # down 5th to 34th
L=math.hypot(e,n); sv=(e/L,n/L); su=(-sv[1],sv[0]) # south along avenues, east along streets
if su[0]<0: su=(-su[0],-su[1])
def uv(lat,lon):
    e,n=en(lat,lon); return (e*su[0]+n*su[1], e*sv[0]+n*sv[1])
print('59->34 length',L)
for k,p in {"8&59":(40.7681,-73.9819),"Times Sq 7&45":(40.7580,-73.9855),"Herald 6&34":(40.7497,-73.9878),"Chrysler":(40.7516,-73.9755),"GrandCentral":(40.7527,-73.9772),"ESB":(40.7484,-73.9857),"30Rock":(40.7590,-73.9794),"UN":(40.7489,-73.9680),"432Park":(40.7616,-73.9719),"HudsonYards30":(40.7539,-74.0009),"10&42":(40.7597,-73.9955),"Bryant":(40.7536,-73.9832),"OneVand":(40.7530,-73.9787)}.items(): print(k,[round(x) for x in uv(*p)])
out=[]
for q in b:
    h=float(q.get('height_roof') or 0)*.3048
    for poly in q['the_geom']['coordinates']:
        ring=[uv(y,x) for x,y in poly[0]]
        out.append((h,ring,int(q.get('construction_year') or 0)))
json.dump(out,open('uv.json','w'))
# picture: 1 px = 2.2 m
sc=2.2; W,H=int(3400/sc),int(3000/sc); im=Image.new('RGB',(W,H),(225,225,220)); d=ImageDraw.Draw(im)
for h,r,y in sorted(out,key=lambda t:t[0]):
    c=(int(235-min(h/250,1)*200),int(200-min(h/250,1)*170),int(160-min(h/250,1)*40)); d.polygon([((u+1900)/sc,(v+600)/sc) for u,v in r],fill=c)
im.save('midtown.png')
