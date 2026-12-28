# يبني مجسمات اللاعبين من أصول MakeHuman المرخصة CC0:
# python3 -I build_body.py <makehuman/data> <body.json> <مجلد الملابس والشعر> <hero.json>
import json,sys,heapq,numpy as np
D=sys.argv[1]+'/'; OUT=sys.argv[2]; ITEMS=sys.argv[3]+'/'; HERO=sys.argv[4]
V=[];VT=[];g=None;faces={};fuv={}
for l in open(D+'3dobjs/base.obj'):
    if l.startswith('v '): V.append([float(x) for x in l.split()[1:4]])
    elif l.startswith('vt '): a=l.split(); VT.append([float(a[1]),1.0-float(a[2])])
    elif l.startswith('g '): g=l.split()[1]
    elif l.startswith('f '):
        c=[x.split('/') for x in l.split()[1:]]
        faces.setdefault(g,[]).append([int(x[0])-1 for x in c]); fuv.setdefault(g,[]).append([int(x[1])-1 for x in c])
V=np.array(V); N=len(V)
def tris(groups):
    out=[]
    for n in groups:
        for f in faces[n]:
            for i in range(1,len(f)-1): out.append((f[0],f[i],f[i+1]))
    return out
body=tris(['body']); eyes=tris(['helper-l-eye','helper-r-eye'])
def corner_uvs(groups):
    out=[]
    for n in groups:
        for f in fuv[n]:
            for i in range(1,len(f)-1): out.append((f[0],f[i],f[i+1]))
    return out
body_uv=corner_uvs(['body']); eyes_uv=corner_uvs(['helper-l-eye','helper-r-eye'])
vts={}
for t,u in zip(body+eyes,body_uv+eyes_uv):
    for v,w in zip(t,u): vts.setdefault(v,set()).add(w)
## يقسم الرؤوس عند فواصل الخريطة: لكل ركن أقرب إحداثي لباقي المثلث
def split(T,exact=None):
    keys={};out=[]
    for k,t in enumerate(T):
        if exact: pick=exact[k]
        else:
            first=[min(vts[v]) for v in t]
            mid=np.mean([VT[w] for w in first],axis=0)
            pick=[min(vts[v],key=lambda w: float(((np.array(VT[w])-mid)**2).sum())) for v in t]
        for v,w in zip(t,pick):
            out.append(keys.setdefault((v,w),len(keys)))
    order=list(keys)
    return [v for v,w in order],[VT[w] for v,w in order],out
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
    down=np.array([0,-1.0,0]); ops=[]
    for s,suf in [(0,'.L'),(1,'.R')]:
        for chain,bones in [(('upperarm01','lowerarm01','wrist'),(9+s,11+s,14+s)),(('upperleg01','lowerleg01','foot'),(3+s,5+s,7+s,16+s))]:
            a,b,c=[n+suf for n in chain]
            R1=rot_between(J[b]-J[a],down); w=WT[:,list(bones)].sum(1)[:,None]
            pivot=J[a].copy()
            ops.append((list(bones),R1,pivot))
            Q=Q+w*((Q-pivot)@R1.T+pivot-Q)
            J[b]=R1@(J[b]-pivot)+pivot; J[c]=R1@(J[c]-pivot)+pivot
            if chain[0]=='upperleg01': J['toe2-1'+suf]=R1@(J['toe2-1'+suf]-pivot)+pivot
            R2=rot_between(J[c]-J[b],down); w2=WT[:,list(bones[1:])].sum(1)[:,None]
            pv=J[b].copy()
            ops.append((list(bones[1:]),R2,pv))
            Q=Q+w2*((Q-pv)@R2.T+pv-Q); J[c]=R2@(J[c]-pv)+pv
            if chain[0]=='upperleg01': J['toe2-1'+suf]=R2@(J['toe2-1'+suf]-pv)+pv
    def place(X,w): # نقط جديدة (ملابس وشعر) بأوزانها في نفس الوضع
        Y=conv(X)
        for bones,R,pivot in ops:
            m=w[:,bones].sum(1)[:,None]
            Y=Y+m*((Y-pivot)@R.T+pivot-Y)
        return Y
    BUILD.append((P,place))
    return Q,J
BUILD=[]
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
        if WT[i,2]>0.5 and x>0.06: w=40.0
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
low=decimate(body,P0,6800)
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
idx,uvs,tri_out=split(allT)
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
out['tris']=tri_out; out['uv']=np.round(np.array(uvs),5).ravel().tolist()
out['bones']=order.ravel().tolist(); out['weights']=np.round(wv,4).ravel().tolist()
out['mask']=np.round(np.stack([WT[A][:,9:13].sum(1)+WT[A][:,14]+WT[A][:,15],WT[A][:,3:9].sum(1)+WT[A][:,16]+WT[A][:,17],WT[A][:,2]+WT[A][:,13],isEye[A]],1),3).ravel().tolist()
json.dump(out,open(OUT,'w'),separators=(',',':'))
j=out['variants'][0]['joints'];print(len(idx),'verts',{k:j[k] for k in j}, out['variants'][0]['top'])

# ---------- المجسم البشري الكامل: للقايمة والمقابلات والشاشات القريبة ----------
def weights_of(A):
    order=np.argsort(-A,axis=1)[:,:4]; w=np.take_along_axis(A,order,1); w/=np.maximum(w.sum(1),1e-9)[:,None]
    return order.ravel().tolist(), np.round(w,4).ravel().tolist()
def item(path):
    lines=open(ITEMS+path+'.mhclo',errors='ignore').read().split('\n')
    scale={};ref=[];delete=set();mode=None
    for l in lines:
        p=l.split()
        if not p: continue
        if p[0] in('x_scale','y_scale','z_scale'): scale[p[0][0]]=(int(p[1]),int(p[2]),float(p[3]))
        elif p[0]=='verts': mode='v'
        elif p[0]=='delete_verts': mode='d'
        elif mode=='v' and p[0].isdigit():
            if len(p)==1: ref.append(([int(p[0])]*3,[1.0,0,0],[0,0,0]))
            else: ref.append(([int(x) for x in p[:3]],[float(x) for x in p[3:6]],[float(x) for x in p[6:9]]))
        elif mode=='d' and p[0].isdigit():
            i=0
            while i<len(p):
                if i+2<len(p) and p[i+1]=='-': delete.update(range(int(p[i]),int(p[i+2])+1)); i+=3
                else: delete.add(int(p[i])); i+=1
        elif mode=='v' and not p[0].lstrip('-').isdigit(): mode=None
    obj=path.rsplit('/',1)[0]+'/'
    for l in lines:
        if l.startswith('obj_file'): obj+=l.split()[1]
    ivt=[];cv=[];cu=[];n=0
    for l in open(ITEMS+obj,errors='ignore'):
        if l.startswith('v '): n+=1
        elif l.startswith('vt '): a=l.split(); ivt.append([float(a[1]),1.0-float(a[2])])
        elif l.startswith('f '):
            c=[x.split('/') for x in l.split()[1:]]
            for i in range(1,len(c)-1):
                t=(c[0],c[i],c[i+1]); cv.append([int(x[0])-1 for x in t]); cu.append([int(x[1])-1 for x in t])
    assert len(ref)==n,(path,len(ref),n)
    R=np.array([r[0] for r in ref]); Wg=np.array([r[1] for r in ref]); Of=np.array([r[2] for r in ref],float)
    keys={};tri=[]
    for a,b in zip(cv,cu):
        for v,w in zip(a,b): tri.append(keys.setdefault((v,w),len(keys)))
    return dict(R=R,W=Wg,O=Of,scale=scale,delete=delete,order=list(keys),uv=[ivt[w] for v,w in keys],tris=tri,cv=cv,n=n)
def fit(it,vi,push=0.0):
    P_raw=RAW[vi]; R=it['R']
    s=np.array([abs(P_raw[it['scale'][a][0]][k]-P_raw[it['scale'][a][1]][k])/it['scale'][a][2] for k,a in enumerate('xyz')])
    X=(P_raw[R]*it['W'][:,:,None]).sum(1)+it['O']*s
    w=np.maximum((WT[R]*it['W'][:,:,None]).sum(1),0); w/=np.maximum(w.sum(1),1e-9)[:,None]
    Y=BUILD[vi][1](X,w)
    A=np.array(it['cv']); n=np.zeros((it['n'],3))
    fn=np.cross(Y[A[:,1]]-Y[A[:,0]],Y[A[:,2]]-Y[A[:,0]])
    for k in range(3): np.add.at(n,A[:,k],fn)
    n/=np.maximum(np.linalg.norm(n,axis=1),1e-9)[:,None]
    Y=Y+n*push
    o=[v for v,_ in it['order']]
    bones,wt=weights_of(w[o])
    return {'pos':np.round(Y[o],4).ravel().tolist(),'nrm':np.round(n[o],3).ravel().tolist(),'uv':np.round(np.array(it['uv']),5).ravel().tolist(),'bones':bones,'weights':wt,'tris':it['tris']}
RAW=[V+0.75*muscle+target(e) for e in ETH]
ITEM={'suit':item('clothes/male_elegantsuit01/male_elegantsuit01'),'shoes':item('clothes/shoes01/shoes01'),
      'eyes':item('eyes/high_poly_eye/high_poly_eyes'),'brow':item('eyebrows/eyebrow001/eyebrow001'),
      'hair0':item('hair/short01/short01'),'hair1':item('hair/short02/short02'),'hair2':item('hair/short03/short03'),'hair3':item('hair/afro01/afro01')}
PUSH={'suit':0.003,'shoes':0.001}
hidden=ITEM['suit']['delete']|ITEM['shoes']['delete']
full_v,full_uv,full_t=split(body,body_uv)
bare=[(t,u) for t,u in zip(body,body_uv) if not all(i in hidden for i in t)]
bare_v,bare_uv,bare_t=split([t for t,u in bare],[u for t,u in bare])
hero={'variants':[]}
for vi,(P,J) in enumerate(VAR):
    n=normals(P,body)
    x,y,z=P[:,0],P[:,1],P[:,2]
    arm=WT[:,9:13].sum(1)+WT[:,14]+WT[:,15]; leg=WT[:,3:9].sum(1)+WT[:,16]+WT[:,17]; torso=WT[:,0]+WT[:,1]
    t=J['upperarm01.R'][1]-y
    off=torso*(0.012+0.006*ramp(1.25-y,0,0.2))*ramp(1.52-y,0,0.04)+arm*0.009*ramp(0.19-t,0,0.04)
    off+=leg*(0.012+0.022*ramp(0.80-y,0,0.24))*ramp(y,0.545,0.565)+leg*0.004*ramp(0.45-y,0,0.02)*ramp(y,0.09,0.11)+leg*0.007*ramp(0.095-y,0,0.015)
    parts={}
    for name,(vv,uu,tt),off_ in [('kit',(full_v,full_uv,full_t),off),('bare',(bare_v,bare_uv,bare_t),off*0)]:
        Pn=P+n*off_[:,None]; Pn[:,1]=np.maximum(Pn[:,1],0.0)
        if name=='kit': # الفانلة قماش مفرود: تنعيم الصدر والوسط
            chest=[i for i in nb if torso[i]>0.6 and 1.0<Pn[i,1]<1.46]
            for _ in range(160):
                new={i:Pn[list(nb[i])].mean(0) for i in chest}
                for i in chest: Pn[i]=Pn[i]*0.4+new[i]*0.6
            nw=normals(Pn,body); w_=ramp(Pn[:,1],1.0,1.1)*(1-ramp(Pn[:,1],1.36,1.46))*(torso>0.6)
            Pn=Pn+nw*(0.012*w_)[:,None]
        nn=normals(Pn,body); A=np.array(vv)
        bones,wt=weights_of(WT[A])
        parts[name]={'pos':np.round(Pn[A],4).ravel().tolist(),'nrm':np.round(nn[A],3).ravel().tolist(),'uv':np.round(np.array(uu),5).ravel().tolist(),'bones':bones,'weights':wt,'tris':tt,
          'mask':np.round(np.stack([WT[A][:,9:13].sum(1)+WT[A][:,14]+WT[A][:,15],WT[A][:,3:9].sum(1)+WT[A][:,16]+WT[A][:,17],WT[A][:,2]+WT[A][:,13],np.zeros(len(A))],1),3).ravel().tolist()}
    for name,it in ITEM.items():
        parts[name]=fit(it,vi,PUSH.get(name,0.0))
    hero['variants'].append({'joints':out['variants'][vi]['joints'],'parts':parts})
json.dump(hero,open(HERO,'w'),separators=(',',':'))
print('hero',{k:len(v['pos'])//3 for k,v in hero['variants'][0]['parts'].items()})
