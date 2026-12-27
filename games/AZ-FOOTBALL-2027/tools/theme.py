# أغنية اللعبة بالعربي: لحن ملاعب أصلي متولد بالكود، والكلام بصوت piper العربي (ar_JO-kareem، رخصة MIT)
# التشغيل: SHERPA=<مجلد sherpa-onnx> VOICE=<مجلد vits-piper-ar_JO-kareem-medium> python3 -I tools/theme.py
import numpy as np, wave
R=22050; BPM=126; B=60/BPM; BARS=20
N=int(BARS*4*B*R); out=np.zeros(N+R*2)
rng=np.random.default_rng(7)
def f(m): return 440*2**((m-69)/12)
def env(n,a=0.01,r=0.08):
    e=np.ones(n); A=min(n,int(a*R)); Rn=min(n,int(r*R))
    e[:A]*=np.linspace(0,1,A); e[n-Rn:]*=np.linspace(1,0,Rn); return e
def put(t,x): i=int(t*R); out[i:i+len(x)]+=x
def saw(m,d,h=8):
    t=np.arange(int(d*R))/R
    return sum(np.sin(2*np.pi*f(m)*k*t)/k for k in range(1,h+1))*0.6
def kick():
    t=np.arange(int(.25*R))/R; return np.sin(2*np.pi*(50*t+55*(1-np.exp(-t*30))/30*2))*np.exp(-t*14)
def snare():
    t=np.arange(int(.18*R))/R; return (rng.standard_normal(len(t))*.7+np.sin(2*np.pi*190*t)*.4)*np.exp(-t*24)
def hat():
    t=np.arange(int(.05*R))/R; x=rng.standard_normal(len(t)); return np.diff(x,prepend=0)*np.exp(-t*70)
def choir(m,d):
    # صوت "أوه" جماعي: توافقيات موزونة على رنين الحرف
    t=np.arange(int(d*R))/R; y=np.zeros(len(t))
    for v in range(7):
        f0=f(m)*(1+rng.normal(0,.006)); vib=1+.008*np.sin(2*np.pi*(5+rng.random())*t+rng.random()*6)
        ph=2*np.pi*np.cumsum(f0*vib)/R
        for k in range(1,14):
            fr=f0*k; amp=(np.exp(-((fr-520)/160)**2)+.6*np.exp(-((fr-900)/180)**2)+.05)/k**.6
            y+=amp*np.sin(k*ph+rng.random()*6)
    return y/9*env(len(t),.05,.12)
def clap():
    t=np.arange(int(.14*R))/R; x=rng.standard_normal(len(t)); x=np.diff(x,prepend=0)
    g=sum(np.where(t>=d,np.exp(-(t-d)*55),0) for d in (0,.012,.024)); return x*g*.6
def brass(m,d):
    t=np.arange(int(d*R))/R; y=np.zeros(len(t))
    for det in (-.004,0,.004):
        for k in range(1,10): y+=np.sin(2*np.pi*f(m)*(1+det)*k*t)/k**1.1
    return y/4*env(len(t),.03,.09)
def whistle(d):
    t=np.arange(int(d*R))/R; return np.sin(2*np.pi*np.cumsum(2900+120*np.sin(2*np.pi*38*t))/R)*env(len(t),.01,.04)
def crowd(d):
    n=int(d*R); x=rng.standard_normal(n); x=np.convolve(x,np.ones(9)/9,'same')-np.convolve(x,np.ones(60)/60,'same')
    return x*(.8+.2*np.sin(2*np.pi*.7*np.arange(n)/R))
# Dm - Bb - F - C
chords=[(38,[62,65,69]),(34,[62,65,70]),(41,[60,65,69]),(36,[60,64,67])]
anthem=[[(0,74,1),(1,74,.5),(1.5,77,.5),(2,81,2)],[(0,82,1.5),(1.5,81,.5),(2,77,2)],[(0,81,1),(1,77,1),(2,72,1),(3,77,1)],[(0,79,1.5),(1.5,76,.5),(2,72,2)]]
VOCAL={2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19}  # الموازير اللي فيها كلام (المزيكا تهدى فيها)
put(0.0,whistle(.22)*.16); put(.32,whistle(.55)*.18)
put(0,crowd(N/R)*.07)
for bar in range(BARS):
    t0=bar*4*B; root,tri=chords[bar%4]
    # دب دب تشك: إيقاع المدرجات
    for b in (0,.5,2,2.5): put(t0+b*B,kick()*.85)
    for b in (1,3):
        put(t0+b*B,clap()*.55); put(t0+b*B,snare()*.3)
    for h in range(8): put(t0+h*B/2,hat()*.1)
    for e in range(8):
        put(t0+e*B/2,saw(root+(12 if e%2 else 0),B/2*.85,6)*env(int(B/2*.85*R))*.2)
    for n in tri:
        put(t0,brass(n-12,B*3.8)*.05)
    for (b,n,d) in anthem[bar%4]:
        if bar not in VOCAL:
            put(t0+b*B,brass(n,d*B*.95)*.2); put(t0+b*B,brass(n-12,d*B*.95)*.12); put(t0+b*B,choir(n-12,d*B*.95)*.75)
        else:
            put(t0+b*B,brass(n-12,d*B*.6)*.045)
    if bar in (1,5,11,15):
        for k in range(8): put(t0+(2+k/4)*B,snare()*(.1+k*.045))
        put(t0+2*B,crowd(2*B)*np.linspace(0,.3,int(2*B*R))[:int(2*B*R)])
# ---------- الكلام ----------
# اسم اللعبة والشركة بصوت إنجليزي واضح (piper en_US joe، CC0)، وسطر عربي (ar_JO kareem)، من غير تقطيع الكلام
import subprocess, tempfile, os
SH=os.environ['SHERPA']; VEN=os.environ['VOICE_EN']; VAR_=os.environ['VOICE']; TMP=tempfile.mkdtemp()
def read(p):
    w=wave.open(p,'rb'); x=np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(float)/32768; w.close(); return x
def say(text,vdir,semi,slow=1.15):
    a,b=os.path.join(TMP,'a.wav'),os.path.join(TMP,'b.wav')
    model=[n for n in os.listdir(vdir) if n.endswith('.onnx')][0]
    subprocess.run([SH+'/bin/sherpa-onnx-offline-tts','--vits-model='+vdir+'/'+model,'--vits-tokens='+vdir+'/tokens.txt',
        '--vits-data-dir='+vdir+'/espeak-ng-data','--vits-length-scale=%.2f'%slow,'--output-filename='+a,text],check=True,capture_output=True,env={'LD_LIBRARY_PATH':SH+'/lib'})
    subprocess.run(['ffmpeg','-v','error','-y','-i',a,'-af','rubberband=pitch=%.4f:formant=preserved,highpass=f=100,equalizer=f=3000:t=q:w=1:g=3,acompressor=threshold=-18dB:ratio=3:makeup=3'%2**(semi/12),
        '-ar',str(R),'-ac','1','-c:a','pcm_s16le',b],check=True)
    y=read(b); i=np.nonzero(np.abs(y)>0.015)[0]; y=y[i[0]:i[-1]+1]
    return y*env(len(y),.008,.05)/(np.abs(y).max()+1e-6)
vox=np.zeros_like(out)
def mix(t,y,g):
    i=int(t*R); y=y[:len(vox)-i]; vox[i:i+len(y)]+=y*g
# (المازورة، الكلام، الصوت، علو النبرة، جمهور معاه؟)
LINES=[(2,"A.Z. Future Studio.",VEN,0,False),(4,"A.Z. Football, twenty twenty-seven.",VEN,0,False),
 (8,"العب يا بطل، الملعب ملعبك",VAR_,1,False),
 (12,"A.Z. Future Studio.",VEN,0,False),(14,"A.Z. Football, twenty twenty-seven.",VEN,0,False),
 (18,"A.Z. Football.",VEN,0,False)]
busy=np.zeros_like(out)
for bar,text,vd,semi,gang in LINES:
    t=bar*4*B; y=say(text,vd,semi); mix(t,y,.9)
    if gang:
        mix(t+.028,say(text,vd,semi-4),.18); mix(t+.018,say(text,vd,semi+3),.1)
    busy[int(t*R):int((t+len(y)/R+.25)*R)]=1
    print(bar,text,round(len(y)/R,2))
# بين السطور: الجمهور بيغني اللحن
for bar in (6,7,10,11,16,17,19):
    for (bt,nt,d) in anthem[bar%4]:
        put((bar*4+bt)*B,choir(nt-12,d*B*.95)*.6); put((bar*4+bt)*B,brass(nt,d*B*.95)*.14)
for d,g in [(.047,.12),(.113,.08),(B*.75,.07)]:
    D_=int(d*R); vox[D_:]+=vox[:-D_].copy()*g
duck=np.convolve(busy,np.ones(4000)/4000,'same')
out=out*(1-0.65*duck)*0.8+vox*1.1
out[:R*2]+=out[N:N+R*2]  # الذيل يرجع للأول عشان اللوب
out=out[:N]; out=np.tanh(out*1.1); out/=np.abs(out).max()/0.85
w=wave.open('/home/claude/repo/games/AZ-FOOTBALL-2027/audio/theme.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
w.writeframes((out*32767).astype('<i2').tobytes()); w.close(); print(N/R)
