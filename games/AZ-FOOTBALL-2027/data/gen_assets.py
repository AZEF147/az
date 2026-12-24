import wave,struct,random,math,sys
from PIL import Image,ImageDraw,ImageFont
G='games/AZ-FOOTBALL-2027/'
R=22050
def save(n,s):
    w=wave.open(G+'audio/'+n+'.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
    w.writeframes(b''.join(struct.pack('<h',int(max(-1,min(1,x))*32000)) for x in s)); w.close()
random.seed(3)
def noise(sec,a,swell):
    n=int(R*sec); y=0; z=0; out=[]
    for i in range(n):
        x=random.uniform(-1,1); y+=0.18*(x-y); z+=0.02*(y-z)
        out.append((y-z)*a*swell(i/n))
    return out
c=noise(4,1.1,lambda t:0.75+0.15*math.sin(t*math.tau*3)+0.1*math.sin(t*math.tau*7))
f=2000
for i in range(f): 
    k=i/f; c[i]=c[i]*k+c[-f+i]*(1-k)
save('crowd',c[:-f])
save('goal',noise(3.5,2.6,lambda t:min(1,t*8)*(1-t*0.7)))
save('kick',[math.sin(i*math.tau*(140-i*0.02)/R)*math.exp(-i/600)*0.9 for i in range(2600)])
def wh(sec): return [0.4*math.sin(i*math.tau*2350/R+2*math.sin(i*math.tau*38/R))*min(1,i/200,(sec*R-i)/400) for i in range(int(sec*R))]
save('whistle',wh(0.55))
img=Image.new('RGB',(1280,720),(8,18,31)); d=ImageDraw.Draw(img)
B='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
d.ellipse((560,130,720,290),outline=(53,208,127),width=8)
d.text((640,210),'Az',font=ImageFont.truetype(B,76),fill=(255,255,255),anchor='mm')
d.text((640,400),'AZ FOOTBALL 2027',font=ImageFont.truetype(B,88),fill=(255,255,255),anchor='mm')
d.text((640,500),'AZ FUTURE STUDIO',font=ImageFont.truetype(B,40),fill=(53,208,127),anchor='mm')
img.save(G+'splash.png')
