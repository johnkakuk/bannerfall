"""Independent graph and asset checks without the editor."""
from pathlib import Path
import re,ast,math,wave,struct
source=Path('travel.gd').read_text()
def data(key):
 return ast.literal_eval(re.search('const '+key+' = (.*)',source)[1].replace('Vector2',''))
points,roads=data('POINTS'),data('ROADS')
links=[]
for i,(x,y) in enumerate(points):
 adj=[a+b-i for a,b in roads if i in (a,b)]
 available=set()
 for u,v in [(1,0),(-1,0),(0,1),(0,-1)]:
  best=0;choice=i
  for j in adj:
   dx,dy=points[j][0]-x,points[j][1]-y
   score=(u*dx+v*dy)/math.hypot(dx,dy)
   if score>best:choice=j;best=score
  available.add(choice)
 assert set(adj)<=available,(i,adj,available)
 links.append(available)
for row in links:
 assert set.union(*(links[i] for i in row))==set(range(5))
for asset in Path('art').glob('*.png'):
 expected={'summer':(640,360),'samurai':(96,32)}.get(asset.stem,(48,48))
 assert struct.unpack('>II',asset.read_bytes()[16:24])==expected
for name in ['summer','arrival','move','confirm','cancel']:
 with wave.open('audio/'+name+'.wav') as f:assert f.getnframes()>0
print('All five origins, 25 town pairs, direct keyboard edges and asset formats passed')
