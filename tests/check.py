"""Independent graph and asset checks without the editor."""
from pathlib import Path
import re,ast,wave,struct
source=Path('travel.gd').read_text()
def data(key):
 return ast.literal_eval(re.search('const '+key+r' = (\[.*?^\])',source,re.S|re.M)[1].replace('Vector2',''))
points,roads=data('POINTS'),data('ROADS')
count=len(points)
assert count==len(data("NAMES"))==len(data("TYPES"))==28
assert all(36<=x<=604 and 55<=y<=1408 for x,y in points)
assert len(set(points))==count
assert len(set(map(tuple,roads)))==len(roads)
assert all(0<=a<b<count for a,b in roads)
links=[set() for _ in points]
for a,b in roads:
 links[a].add(b)
 links[b].add(a)
for origin in range(count):
 seen={origin}
 stack=[origin]
 while stack:
  for neighbor in links[stack.pop()]-seen:
   seen.add(neighbor)
   stack.append(neighbor)
 assert len(seen)==count,origin
for name, dimensions in [('atlas',(836,1881)),('locations',(1536,1024))]:
 asset=Path('art')/(name+'.png')
 header=asset.read_bytes()[:26]
 assert struct.unpack('>II',header[16:24])==dimensions
 if name=='locations':assert header[25]==6
for asset in Path('art').glob('*.png'):
 if asset.stem in ('atlas','locations'):continue
 expected={'retainer':(1024,1536),'japan':(640,1440),'terrain':(240,48),'summer':(640,360),'samurai':(96,32)}.get(asset.stem,(48,48))
 assert struct.unpack('>II',asset.read_bytes()[16:24])==expected
for name in ['summer','arrival','move','confirm','cancel']:
 with wave.open('audio/'+name+'.wav') as f:assert f.getnframes()>0
print(f'{count} locations, {count**2} pairs, graph connectivity and asset formats passed')
