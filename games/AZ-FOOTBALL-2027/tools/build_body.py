# يبني مجسم اللاعب من أصول MakeHuman المرخصة CC0: يشغَّل: python3 -I build_body.py <makehuman/data> <out.json>
import json,sys,heapq,numpy as np
D=sys.argv[1]+'/'; OUT=sys.argv[2]
V=[];g=None;faces={}
for l in open(D+'3dobjs/base.obj'):
    if l.startswith('v '): V.append([float(x) for x in l.split()[1:4]])
    elif l.startswith('g '): g=l.split()[1]
    elif l.startswith('f '): faces.setdefault(g,[]).append([int(x.split('/')[0])-1 for x in l.split()[1:]])
V=np.array(V); N=len(V)
def tris(groups):
    out=[]
    for n in groups:
        for f in faces[n]:
            for i in range(1,len(f)-1): out.append((f[0],f[i],f[i+1]))
    return out
body=tris(['body']); eyes=tris(['helper-l-eye','helper-r-eye'])
skel=json.load(open(D+'rigs/default.mhskel')); W=json.load(open(D+'rigs/default_weights.mhw'))['weights']
# 0 وسط 1 صدر 2 راس 3,4 فخذ (شمال،يمين) 5,6 ساق 7,8 قدم 9,10 عضد 11,12 ساعد
def bone_of(n):
    s=1 if n.endswith('.R') else 0; b=n.split('.')[0]
    if b in('root','pelvis','spine05'): return 0
    if b.startswith('spine') or b in('clavicle','shoulder01','breast','neck01'): return 1
    if b.startswith('neck'): return 13
    if b.startswith('upperleg'): return 3+s
    if b.startswith('lowerleg'): return 5+s
    if b.startswith('foot'): return 7+s
    if b.startswith('toe'): return 16+s
    if b.startswith('upperarm'): return 9+s
    if b.startswith('lowerarm'): return 11+s
    if b.startswith('wrist') or b.startswith('finger') or b.startswith('metacarpal'): return 14+s
    return 2
WT=np.zeros((N,18))
for n,lst in W.items():
    for i,w in lst: WT[i,bone_of(n)]+=w
for i,_ in [(i,0) for t in eyes for i in t]: WT[i]=0; WT[i,2]=1
s=WT.sum(1); WT[s>0]/=s[s>0,None]; WT[s==0,0]=1
def target(name):
    T=np.zeros((N,3))
    for l in open(D+'targets/macrodetails/'+name):
        if l[0] in '#\n': continue
        p=l.split(); T[int(p[0])]=[float(x) for x in p[1:4]]
    return T
muscle=target('universal-male-young-maxmuscle-averageweight.target')
def joint(P,bone,end='head'): return P[skel['joints'][skel['bones'][bone][end]]].mean(0)
used=np.unique(np.array(body+eyes))
def rot_between(a,b):
    a=a/np.linalg.norm(a); b=b/np.linalg.norm(b); v=np.cross(a,b); c=a@b
    K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]])
    return np.eye(3)+K+K@K/(1+c)
def variant(eth):
    P=V+0.75*muscle+target(eth)
    lo=P[used][:,1].min(); hi=P[used][:,1].max(); k=1.80/(hi-lo)
    conv=lambda p: np.stack([p[...,2]*k,(p[...,1]-lo)*k,-p[...,0]*k],-1)
    Q=conv(P)
    J={n:conv(joint(P,n)) for n in ['upperarm01.L','upperarm01.R','lowerarm01.L','lowerarm01.R','wrist.L','wrist.R','upperleg01.L','upperleg01.R','lowerleg01.L','lowerleg01.R','foot.L','foot.R','neck01','spine04','oris01','eye.R','head','toe2-1.L','toe2-1.R']}
    down=np.array([0,-1.0,0])
    for s,suf in [(0,'.L'),(1,'.R')]:
        for chain,bones in [(('upperarm01','lowerarm01','wrist'),(9+s,11+s,14+s)),(('upperleg01','lowerleg01','foot'),(3+s,5+s,7+s,16+s))]:
            a,b,c=[n+suf for n in chain]
            R1=rot_between(J[b]-J[a],down); w=WT[:,list(bones)].sum(1)[:,None]
            pivot=J[a].copy()
            Q=Q+w*((Q-pivot)@R1.T+pivot-Q)
            J[b]=R1@(J[b]-pivot)+pivot; J[c]=R1@(J[c]-pivot)+pivot
            if chain[0]=='upperleg01': J['toe2-1'+suf]=R1@(J['toe2-1'+suf]-pivot)+pivot
            R2=rot_between(J[c]-J[b],down); w2=WT[:,list(bones[1:])].sum(1)[:,None]
            pv=J[b].copy()
            Q=Q+w2*((Q-pv)@R2.T+pv-Q); J[c]=R2@(J[c]-pv)+pv
            if chain[0]=='upperleg01': J['toe2-1'+suf]=R2@(J['toe2-1'+suf]-pv)+pv
    return Q,J
ETH=['caucasian-male-young.target','african-male-young.target','asian-male-young.target']
VAR=[variant(e) for e in ETH]
P0,J0=VAR[0]
# القدم تتنعم عشان تبقى جزمة من غير صوابع
nb={}
for t in body:
    for i in range(3): nb.setdefault(t[i],set()).update((t[(i+1)%3],t[(i+2)%3]))
for vi,(P,J) in enumerate(VAR):
    foot=[i for i in nb if P[i,1]<0.075]
    for it in range(14):
        new={i:P[list(nb[i])].mean(0) for i in foot}
        for i in foot: P[i]=P[i]*0.35+new[i]*0.65
# ---------- تقليل المضلعات (نص حافة) ----------
def decimate(T,P,target_n):
    T=[list(t) for t in T]; alive=[True]*len(T)
    vt={}
    for k,t in enumerate(T):
        for i in t: vt.setdefault(i,set()).add(k)
    Q={i:np.zeros((4,4)) for i in vt}
    for t in T:
        a,b,c=P[t]; n=np.cross(b-a,c-a); L=np.linalg.norm(n)
        if L<1e-12: continue
        n/=L; p=np.append(n,-n@a); K=np.outer(p,p)*L
        for i in t: Q[i]+=K
    imp={}
    for i in vt:
        x,y,z=P[i]; w=1.0
        if WT[i,2]>0.5: w=3.0
        if WT[i,2]>0.5 and x>0.06: w=9.0
        if WT[i,14]+WT[i,15]>0.6 and y<0.9: w=1.3
        imp[i]=w
    def cost(u,v):
        h=np.append(P[v],1); return (h@(Q[u]+Q[v])@h)*imp[u]+np.sum((P[u]-P[v])**2)*2e-5*imp[u]
    ver={i:0 for i in vt}; H=[]
    def push(u):
        for k in vt[u]:
            for v in T[k]:
                if v!=u: heapq.heappush(H,(cost(u,v),u,v,ver[u],ver[v]))
    for u in vt: push(u)
    count=len(T)
    while count>target_n and H:
        c,u,v,a,b=heapq.heappop(H)
        if u not in vt or v not in vt or ver[u]!=a or ver[v]!=b: continue
        bad=False
        nu={x for k in vt[u] for x in T[k]}-{u}; nv={x for k in vt[v] for x in T[k]}-{v}
        if len(nu&nv)>2: continue
        for k in vt[u]:
            if v in T[k]: continue
            old=P[T[k]]; new=P[[v if x==u else x for x in T[k]]]
            n0=np.cross(old[1]-old[0],old[2]-old[0]); n1=np.cross(new[1]-new[0],new[2]-new[0])
            if n0@n1<0.25*np.linalg.norm(n0)*np.linalg.norm(n1): bad=True;break
        if bad: continue
        for k in list(vt[u]):
            if v in T[k]:
                alive[k]=False; count-=1
                for x in T[k]:
                    if x!=u: vt[x].discard(k)
            else:
                T[k]=[v if x==u else x for x in T[k]]; vt[v].add(k)
        Q[v]+=Q[u]; del vt[u]; ver[v]+=1
        push(v)
    return [t for k,t in enumerate(T) if alive[k]]
low=decimate(body,P0,5600)
print('tris',len(body),'->',len(low))
def normals(P,T):
    n=np.zeros((N,3))
    A=np.array(T)
    fn=np.cross(P[A[:,1]]-P[A[:,0]],P[A[:,2]]-P[A[:,0]])
    for k in range(3): np.add.at(n,A[:,k],fn)
    L=np.linalg.norm(n,axis=1); n[L>0]/=L[L>0,None]
    return n
def ramp(x,a,b): return np.clip((x-a)/(b-a),0,1)
allT=low+decimate(eyes,P0,len(eyes))
idx=sorted({i for t in allT for i in t}); remap={i:k for k,i in enumerate(idx)}
isEye=np.zeros(N); 
for t in eyes:
    for i in t: isEye[i]=1
out={'variants':[]}
for P,J in VAR:
    n=normals(P,allT)
    x,y,z=P[:,0],P[:,1],P[:,2]
    arm=WT[:,9:13].sum(1)+WT[:,14]+WT[:,15]; leg=WT[:,3:9].sum(1)+WT[:,16]+WT[:,17]; head=WT[:,2]; torso=WT[:,0]+WT[:,1]
    sh_y=J['upperarm01.R'][1]; t=sh_y-y
    off=np.zeros(N)
    off+=torso*(0.012+0.006*ramp(1.25-y,0,0.2))*ramp(1.52-y,0,0.04)          # الفانلة
    off+=arm*0.009*ramp(0.19-t,0,0.04)                                          # الكم
    off+=leg*(0.012+0.022*ramp(0.80-y,0,0.24))*ramp(y,0.545,0.565)              # الشورت
    off+=leg*0.004*ramp(0.45-y,0,0.02)*ramp(y,0.09,0.11)                        # الشراب
    off+=(leg)*0.007*ramp(0.095-y,0,0.015)                                      # الجزمة
    off[isEye>0]=0
    Pn=P+n*off[:,None]
    Pn[:,1]=np.maximum(Pn[:,1],0.0)
    nn=normals(Pn,allT)
    A=np.array(idx)
    def jl(k): return [round(float(v),4) for v in J[k]]
    back=lambda yy: float(Pn[A][(np.abs(Pn[A][:,1]-yy)<0.04)&(np.abs(Pn[A][:,2])<0.06)&(torso[A]>0.5)][:,0].min())
    front=lambda yy: float(Pn[A][(np.abs(Pn[A][:,1]-yy)<0.04)&(np.abs(Pn[A][:,2])<0.04)&(torso[A]>0.5)][:,0].max())
    hands=WT[A][:,14:16].sum(1)>0.5
    out['variants'].append({
     'pos':np.round(Pn[A],4).ravel().tolist(),'nrm':np.round(nn[A],3).ravel().tolist(),
     'joints':{'spine':float(J['spine04'][1]) if 0.9<J['spine04'][1]<1.15 else 1.02,'neck':jl('neck01'),'hip':jl('upperleg01.R'),'knee':jl('lowerleg01.R'),'ankle':jl('foot.R'),
       'shoulder':jl('upperarm01.R'),'elbow':jl('lowerarm01.R'),'wrist':jl('wrist.R'),'mouth':jl('oris01'),'eye':jl('eye.R'),
       'head':jl('head'),'toe':jl('toe2-1.R'),
       'back':back(1.3),'back_hi':back(1.42),'front':front(1.34)},
     'top':float(Pn[A][:,1].max())})
    # الشعر: قشرة فوق الفروة
    ex,ey=float(J['eye.R'][0]),float(J['eye.R'][1])
    def scalp(i):
        px,py,pz=P[i]
        if head[i]<0.6 or isEye[i]: return False
        line=ey-0.035+np.clip((px-(ex-0.16))/0.13,0,1)*0.105
        if abs(pz)>0.062 and py<ey+0.028 and px>ex-0.17: return False
        return py>line
    src=[t for t in body if all(scalp(i) for i in t)]
    hi=sorted({i for t in src for i in t}); hm={i:k for k,i in enumerate(hi)}
    base_n=normals(P,body)
    styles=[]
    for st in range(4):
        pts=[]
        for i in hi:
            px,py,pz=P[i]; up=ramp(py,ey+0.05,ey+0.13); fr=ramp(px,ex-0.09,ex)
            th=[0.007+0.006*up,0.008+0.008*up+0.022*up*fr,0.0022,0.016+0.008*up][st]
            edge=ramp(py-(ey-0.035+np.clip((px-(ex-0.16))/0.13,0,1)*0.105),0,0.025)
            q=P[i]+base_n[i]*(0.0015+(th-0.0015)*edge)
            if st==1: q=q+np.array([0.006,0.008,0])*up*fr
            pts.append(q)
        styles.append(np.round(np.array(pts),4).ravel().tolist())
    ht=[(hm[a],hm[b],hm[c]) for a,b,c in src]
    out['variants'][-1]['hair']={'tris':[i for t in ht for i in t],'styles':styles}
A=np.array(idx)
order=np.argsort(-WT[A],axis=1)[:,:4]
wv=np.take_along_axis(WT[A],order,1); wv/=wv.sum(1)[:,None]
out['tris']=[remap[i] for t in allT for i in t]
out['bones']=order.ravel().tolist(); out['weights']=np.round(wv,4).ravel().tolist()
out['mask']=np.round(np.stack([WT[A][:,9:13].sum(1)+WT[A][:,14]+WT[A][:,15],WT[A][:,3:9].sum(1)+WT[A][:,16]+WT[A][:,17],WT[A][:,2]+WT[A][:,13],isEye[A]],1),3).ravel().tolist()
json.dump(out,open(OUT,'w'),separators=(',',':'))
j=out['variants'][0]['joints'];print(len(idx),'verts',{k:j[k] for k in j}, out['variants'][0]['top'])
