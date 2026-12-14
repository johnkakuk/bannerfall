"""Generate replaceable summer tiles and character frames. Run from art/."""
from PIL import Image,ImageDraw
import random,math
random.seed(31)
R=random.randint
def start(w,h):
 global im,d
 im=Image.new('RGBA',(w,h));d=ImageDraw.Draw(im)
def poly(p,c): d.polygon(p,'#'+c)
def box(x,y,w,h,c): d.rectangle((x,y,x+w-1,y+h-1),'#'+c)
def oval(x,y,w,h,c): d.ellipse((x-w,y-h,x+w,y+h),'#'+c)
start(640,360)
box(0,0,640,360,'99cc66')
for _ in range(450):
 x,y=R(0,640),R(0,360)
 oval(x,y,R(5,40),R(3,19),random.choice(['aed564','9fce5f','8dc465']))
for x,y in [(187,141),(346,185),(232,239),(393,258),(323,65),(119,100),(500,152)]:
 for i in range(3):
  for j in range(3):
   a=x+i*13-j*9;b=y+i*4+j*6
   p=[(a,b),(a+12,b+4),(a+4,b+9),(a-8,b+5)]
   poly(p,random.choice(['d9e866','75b865','c7db49','81c79d']));d.line(p+[p[0]],'#618e4d')
def water(p):
 for i,c in enumerate(['49826d','f2dc91','81e0be','43babc','298fae']):
  poly([(x,y+i*2) for x,y in p],c)
water([(0,145),(36,157),(60,201),(106,214),(128,251),(110,285),(71,291),(36,338),(0,345)])
water([(640,103),(578,166),(589,224),(535,264),(560,298),(463,330),(468,360),(640,360)])
water([(397,0),(392,36),(421,61),(420,77),(443,61),(469,52),(478,14),(467,0)])
for w,c in [(10,'69a581'),(7,'84dfcd'),(4,'37a8b6')]:
 d.line([(421,71),(392,112),(341,131),(306,125),(249,156),(208,163),(153,213),(103,231)],'#'+c,w)
for _ in range(2600):
 x,y=R(0,639),R(0,359)
 if im.getpixel((x,y))[:3]==(41,143,174):box(x,y,R(2,9),1,'54bac9')
for x0,y0,num in [(22,42,9),(181,40,5),(510,42,6),(70,326,20),(448,280,4),(29,100,4),(514,119,3)]:
 for i in range(num):
  x=x0+i*24;y=y0+R(-9,14);h=R(22,51)
  poly([(x-36,y),(x-9,y-h+8),(x,y-h),(x+34,y)],'488665')
  poly([(x-36,y),(x-9,y-h+8),(x,y-h),(x-3,y-17),(x-12,y-21),(x-13,y-9)],'79af59')
for y in range(360):
 for _ in range(4):
  x=R(0,639)
  if im.getpixel((x,y))[1]<185 or im.getpixel((x,y))[2]>140:continue
  if math.sin(x/22)+math.cos(y/21)+math.sin((x+y)/33)<.42:continue
  h=R(4,10)
  oval(x,y,6,3,'4f9351')
  for a,b,c in [(0,0,'23684b'),(-1,-2,'388849'),(-2,-4,'62aa45'),(-3,-5,'a6d455')]:
   oval(x+a,y-h+b,max(2,h//2+b//2+1),max(2,h//2+b//2+2),c)
im.save('summer.png')
for i,name in enumerate(['kyoto','osaka','nara','otsu','iga']):
 start(48,48);oval(24,39,21,6,'345a45');oval(23,37,20,5,'e3cb89')
 for x,y,k in [(10,38,1),(36,38,1),(23,39,[3,4,3,2,2][i])]:
  for l in range(k):
   w=10-l;y0=y-l*7
   box(x-w+3,y0-8,2*w-6,8,'512f29');box(x-w+4,y0-7,2*w-8,5,'fff3ca' if i!=2 else 'df6441')
   for a in range(x-w+5,x+w-4,4):box(a,y0-6,2,4,'513635')
   poly([(x-w-1,y0-9),(x-4,y0-13),(x+4,y0-13),(x+w+1,y0-9),(x+w,y0-6),(x-w,y0-6)],'233648')
   box(x-w+2,y0-10,2*w-4,2,'537382' if i!=4 else 'c89743')
 box(22,39-7*k-10,2,6,'ffe187')
 im.save(name+'.png')
start(96,32)
for f in range(4):
 x=f*24;y=[1,0,1,0][f]
 oval(x+12,29,10,2,'354636')
 for a in [6,14]:box(x+a,24,5,5-(f==a//5)*2,'232334')
 box(x+4,y+14,16,11,'282132');box(x+6,y+15,12,8,'b43428')
 for a in [3,16]:
  box(x+a,y+15,5,6,'ef6337');box(x+a,y+18,5,1,'8b3030')
 box(x+7,y+21,10,2,'f5c45e');box(x+4,y+5,16,11,'222333')
 box(x+6,y+9,12,5,'fab278');box(x+8,y+10,2,3,'392434');box(x+14,y+10,2,3,'392434')
 box(x+2,y+7,20,3,'202539');box(x+6,y+3,12,4,'35475c')
 poly([(x+4,y),(x+12,y+5),(x+20,y),(x+16,y+7),(x+9,y+7)],'ffcc53')
im.save('samurai.png')
