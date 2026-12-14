import wave,math,array
def render(name,notes,step,duration):
 buf=[0.0]*int(duration*22050)
 for i,n in enumerate(notes):
  if not n:continue
  for j in range(int(22050*min(2,step*4))):
   t=j/22050
   phase=math.tau*440*2**((n-69)/12)*t
   buf[(int(i*step*22050)+j)%len(buf)]+=min(1,t*150)*math.exp(-t*2.7/step)*(math.sin(phase)+.32*math.sin(phase*2)+.14*math.sin(phase*3))
 with wave.open(name+'.wav','wb') as f:
  f.setparams((1,2,22050,0,'NONE',''))
  f.writeframes(array.array('h',[int(x*6800) for x in buf]).tobytes())
for name,notes in [('move',[79]),('cancel',[69,62]),('confirm',[74,81]),('arrival',[74,78,81,86])]:
 render(name,notes,.09,.09*(len(notes)+3))
render('summer',[50,69,74,0,76,78,81,0,47,78,76,74,69,0,66,0,43,71,74,76,78,0,76,74,45,69,71,0,64,66,69,0,50,78,81,86,83,81,78,0,47,74,76,78,71,0,69,0,43,66,69,71,74,0,76,0,45,69,76,74,69,66,64,0],.375,24)
