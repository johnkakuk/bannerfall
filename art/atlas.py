"""Build Bannerfall's stylized Japan atlas and shared terrain markers with Pillow."""
from PIL import Image, ImageDraw, ImageFilter, ImageChops
from random import Random
from math import sin, cos, pi, hypot
from pathlib import Path

out = Path(__file__).parent
rng = Random(1573)
R = rng.randint
size = (640, 1440)
land = Image.new('L', size)
pen = ImageDraw.Draw(land)

def coast(a, b, rough):
    x, y = a
    dx, dy = b[0]-x, b[1]-y
    if hypot(dx,dy) < 5:
        return [a]
    k = rng.uniform(-rough, rough)
    mid = (x+dx/2-dy*k, y+dy/2+dx*k)
    return coast(a,mid,rough)+coast(mid,b,rough)

def island(points):
    pen.polygon([p for a,b in zip(points,points[1:]+points[:1])
                 for p in coast(a,b,.18)],255)

# Ezo, the long spine of Honshu, Shikoku and Kyushu. Kansai is enlarged for play.
island([(377,40),(434,82),(489,104),(535,105),(571,76),(559,124),(604,155),
        (552,182),(496,198),(452,245),(392,206),(367,235),(325,233),(344,256),
        (318,283),(281,251),(302,210),(281,172),(333,180),(353,145),(328,112),
        (369,117)])
island([(303,298),(346,316),(374,275),(422,283),(404,310),(442,306),(490,323),
        (518,384),(491,423),(529,449),(513,508),(573,531),(592,596),(560,648),
        (591,683),(550,719),(546,691),(502,714),(566,760),(556,838),(522,862),
        (503,826),(482,849),(461,823),(436,853),(454,909),(481,952),(426,1037),
        (386,1012),(352,1063),(285,1028),(258,977),(212,945),(189,971),(166,929),
        (132,876),(85,928),(32,956),(22,874),(54,826),(38,786),(101,744),(192,720),
        (173,668),(203,596),(251,573),(226,538),(224,486),(258,510),(275,539),
        (317,493),(303,446),(322,408),(285,395),(307,368)])
island([(44,1051),(116,1016),(162,1028),(200,997),(266,1049),(290,1098),
        (246,1158),(212,1120),(162,1121),(131,1148),(124,1104),(72,1092)])
island([(60,1131),(88,1146),(126,1136),(159,1168),(229,1176),(266,1220),
        (243,1250),(272,1261),(232,1317),(244,1351),(181,1392),(172,1343),
        (148,1363),(131,1391),(75,1348),(89,1281),(59,1254),(103,1232),
        (76,1198),(44,1234),(25,1178)])
for x,y,r in [(244,438,14),(141,966,14),(159,993,7),(99,965,5),(56,1006,5),
              (296,1115,5),(274,1390,8),(47,1285,8),(274,297,5),(590,93,6)]:
    island([(x+cos(a)*r,y+sin(a)*r*1.55) for a in range(6)])
# Inland lake and rivers
pen.polygon([(339,666),(364,686),(354,724),(328,748),(335,707),(324,695)],0)
rivers=[[(417,142),(393,171),(351,207),(321,212)],
        [(379,580),(351,558),(305,550),(287,516)],
        [(296,862),(264,884),(216,877),(177,909),(157,923)],
        [(257,1064),(224,1089),(168,1069),(119,1094)],
        [(212,1256),(171,1293),(103,1307),(75,1292)]]
channels=[]
for path in rivers:
    for a,b in zip(path,path[1:]):
        channels.append(coast(a,b,.12)+[b])

def wash(scale):
    field = Image.frombytes('L',(640//scale,1440//scale),rng.randbytes((640//scale)*(1440//scale)))
    return field.resize(size,Image.Resampling.BICUBIC)

tone = Image.blend(wash(48),wash(12),.36)
img = Image.composite(Image.new('RGB',size,'#c4d7cc'),Image.new('RGB',size,'#92b8ba'),tone)
d = ImageDraw.Draw(img,'RGBA')
for y in range(0,1440,16):
    for x in range((y//16%2)*16-16,640,32):
        for r in (10,13,16):
            d.arc((x-r,y-r,x+r,y+r),205,335,fill=(255,248,211,40))
def stroke(mask,color):
    img.paste(color,(0,0,*size),mask)
for width,color in [(21,'#93b9b4'),(19,'#bfd7c8'),(11,'#789d9b'),(9,'#eae3bc'),(5,'#796748')]:
    stroke(land.filter(ImageFilter.MaxFilter(width)),color)
stroke(land,Image.composite(Image.new('RGB',size,'#f6e6b9'),Image.new('RGB',size,'#d4c993'),tone))
d = ImageDraw.Draw(img,'RGBA')
for x in range(0,640,80):
    d.line((x,0,x,1440),(70,83,65,32))
for y in range(0,1440,80):
    d.line((0,y,640,y),(70,83,65,32))
for x in range(0,640,80):
    for y in range(0,1440,80):
        d.line((x-3,y,x+3,y),(60,75,63,65))
        d.line((x,y-3,x,y+3),(60,75,63,65))
for channel in channels:
    d.line(channel,'#a8ac87',6)
    d.line(channel,'#699c9e',4)
    d.line(channel,'#b2d4c3',2)
# Ink ridges and clusters of tiny cedars.
inside = land.filter(ImageFilter.MinFilter(23))
for _ in range(128):
    x,y=R(0,639),R(0,1439)
    for i in range(R(8,24)):
        x+=R(-9,10)
        y+=R(1,5)
        if 0<x<640 and 0<y<1440 and inside.getpixel((x,y)):
            h=R(4,9)
            d.polygon([(x-3,y),(x,y-h),(x+3,y)],(77,113,78,116))
            d.line((x,y-h+2,x,y+2),(79,88,58,86))
for x,y,n in [(375,153,6),(389,376,6),(405,475,9),(403,649,8),(273,673,5),
              (119,788,6),(330,828,6),(314,974,5),(180,1060,5),(150,1210,7),(157,1300,5)]:
    for i in range(n):
        a=x+R(-28,28)
        b=y+i*7
        h=R(10,23)
        d.polygon([(a-h,b),(a,b-h),(a+h,b)],(151,134,84,75))
        d.polygon([(a-h,b),(a,b-h),(a-3,b-6),(a-6,b-7)],(255,247,205,163))
        d.line([(a-h,b),(a,b-h),(a+h,b)],(118,99,66,145))
        for j in range(3,h,4):
            d.line((a+j,b-h+j,a+j-3,b-h+j+5),(118,99,66,85))
# A compass rose in the northwest sea.
x,y=118,180
for r in (50,46,32,6):
    d.ellipse((x-r,y-r,x+r,y+r),outline=(62,97,93,156))
for i in range(8):
    a=i*pi/4
    def ray(t,r):
        return (x+sin(t)*r,y-cos(t)*r)
    tip=ray(a,65 if i%2==0 else 36)
    d.polygon([(x,y),ray(a-.65,10),tip],(53,86,84,200))
    d.polygon([(x,y),ray(a+.65,10),tip],(255,239,191,220))
d.ellipse((x-4,y-4,x+4,y+4),fill='#b26344')
d.line([(114,108),(114,98),(122,108),(122,98)],'#375856',2)
grain=wash(1).point(lambda v: 128+(v-128)*.08)
ImageChops.add(img,Image.merge('RGB',[grain]*3),offset=-128).save(out/'japan.png')

# Shared terrain icons. Same ground anchor as the existing town sprite.
sheet=Image.new('RGBA',(5*48,48))
for i in range(5):
    icon=Image.new('RGBA',(48,48))
    d=ImageDraw.Draw(icon)
    ink='#364748'
    def oval(x,y,w,h,color):
        d.ellipse((x-w,y-h,x+w,y+h),color)
    if i==4:
        for r,c in [(10,ink),(9,'#e8c47c'),(7,'#fff4d5'),(6,'#37769c'),(4,'#67c5dc')]:
            oval(24,37,r,r,c)
        oval(22,35,2,1,'#c4f6f4')
    else:
        for w,h,c in [(21,8,ink),(19,6,'#ffe4a2'),(17,5,'#749356')]:
            oval(24,37,w,h,c)
    if i==0:
        for x,y,h in [(12,35,19),(33,35,22),(22,39,29)]:
            d.rectangle((x-1,y-7,x+1,y),ink)
            for j in [2,1,0]:
                t=y-h+j*5
                w=5+j*2
                d.polygon([(x,t),(x-w,t+11),(x+w,t+11)],'#38735e',ink)
                d.polygon([(x,t+2),(x-w+2,t+9),(x,t+7)],'#8db768')
    if i==1:
        for x,h in [(13,17),(33,21),(22,30)]:
            d.polygon([(x-13,36),(x,36-h),(x+13,36)],'#657480',ink)
            d.polygon([(x-10,35),(x,39-h),(x-2,31)],'#a9aa99')
            d.polygon([(x,38-h),(x-5,46-h),(x-1,44-h),(x+3,47-h),(x+5,46-h)],'#fff6de')
    if i==2:
        for x,y in [(14,32),(30,28),(22,37)]:
            oval(x,y,12,6,ink)
            oval(x,y,11,5,'#94ab59')
            d.arc((x-10,y-4,x+10,y+6),190,345,'#e4d971',2)
        for x in [11,18,29,35]:
            d.line([(x-3,31),(x,36),(x+2,29)],'#446749')
            oval(x+2,29,1,2,'#ffec9a')
    if i==3:
        for w,c in [(12,ink),(9,'#bdebd9'),(6,'#448fa7')]:
            d.line([(26,19),(17,26),(30,34),(22,42)],c,w,joint='curve')
        d.arc((5,24,43,48),190,350,ink,6)
        d.arc((5,25,43,47),190,350,'#cc7447',3)
    sheet.paste(icon,(48*i,0))
sheet.save(out/'terrain.png')
