# The two title cards, as see-through pictures. Drawn at 2560x1440, then fitted.
import os,sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/fonts/'); F=sys.argv[1]+'/'; SIZE=(int(sys.argv[2]),int(sys.argv[3]))
B=lambda n:ImageFont.truetype(R+'BarlowCondensed-Bold.ttf',n); T=lambda n:ImageFont.truetype(R+'BarlowCondensed-SemiBold.ttf',n)
GOLD=(255,184,71,255); INK=(250,240,217,255)
def spaced(s,f,gap): return sum(f.getlength(c)+gap for c in s)-gap
def card(name,rows,size=(2560,1440)):
    im=Image.new('RGBA',size,(0,0,0,0)); d=ImageDraw.Draw(im); sh=Image.new('RGBA',size,(0,0,0,0)); e=ImageDraw.Draw(sh)
    for s,f,gap,y,c in rows:
        x=(size[0]-spaced(s,f,gap))/2
        for ch in s:
            e.text((x,y),ch,font=f,fill=(0,0,0,235),anchor='ls'); d.text((x,y),ch,font=f,fill=c,anchor='ls'); x+=f.getlength(ch)+gap
    dark=sh.filter(ImageFilter.GaussianBlur(26)); dark=Image.alpha_composite(dark,sh.filter(ImageFilter.GaussianBlur(8)))
    Image.alpha_composite(dark,im).resize(SIZE,Image.LANCZOS).save(F+name)
card('t_open.png',[('CAMPAIGN',B(330),34,760,GOLD),('16 ROBOTS.   ONE CITY.   LAST ONE RUNNING.',T(84),7,900,INK)])
card('t_end.png',[('CAMPAIGN',B(250),26,430,GOLD),('AN ORIGINAL ONLINE BATTLE ROYALE',T(74),7,545,INK),('IN DEVELOPMENT.  CAPTURED IN ENGINE.',T(46),5,632,INK)])
