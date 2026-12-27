import csv,json,math,re,unicodedata,datetime,collections,copy,sys
csv.field_size_limit(10**9)
DS='football-datasets/datalake/transfermarkt/'
FJ='football.json/'
W='data/world.json'
TODAY=datetime.date(2026,12,27)
d=json.load(open(W))
d['leagues']=d['leagues'][:10]
P=list(csv.DictReader(open(DS+'player_profiles/player_profiles.csv')))
mv={r['player_id']:float(r['value'] or 0) for r in csv.DictReader(open(DS+'player_latest_market_value/player_latest_market_value.csv'))}
byclub=collections.defaultdict(list); names={}
for x in P:
    byclub[x['current_club_id']].append(x); names[x['current_club_id']]=x['current_club_name']
youth=re.compile(r'( U-?\d\d| B$| II$| C$| 2$|Youth|Yth|Reserves|Primavera|Sub-| Jugend| Jgd|Academy| Am\.| Res\.| Next Gen)')
DROP=set('fc cf sc afc ac as ss ssc us club calcio sk fk rc cd ca sv vfl vfb tsg ud sd rcd de do da del sad ec cr se saf kv kvc krc kaa rsc rfc futbol football futebol clube esporte sport association asociacion atletico athletic sporting deportivo social y e 1 04 05 07 1846 1860 1899 1903 1904 1905 1906 1907 1909 1910 1911 1913 1919 spvgg fsv msv bv cfc ff if bk kf nk pae fbc acf uc s a r c f o'.split())
KEEP=set('atletico athletic sporting deportivo'.split())
def toks(s,keep=False):
    s=unicodedata.normalize('NFKD',s).encode('ascii','ignore').decode().lower()
    s=re.sub(r'\(\d+\)','',s); s=re.sub(r'[^a-z0-9 ]',' ',s)
    return set(w for w in s.split() if w not in DROP or (keep and w in KEEP))
CL=[(i,n,toks(n),toks(n,True),len(byclub[i])) for i,n in names.items() if n and not youth.search(n)]
MANUAL=json.load(open('data/add_leagues_manual.json'))
def match(name,used):
    if name in MANUAL: return MANUAL[name]
    a,ak=toks(name),toks(name,True)
    best=None
    for i,n,b,bk,cnt in CL:
        if i in used or not a or not b or cnt<8: continue
        if not (a<=b or b<=a): continue
        sc=(len(a&b)/len(a|b), len(ak&bk)/max(1,len(ak|bk)), cnt)
        if not best or sc>best[0]: best=(sc,i)
    return best[1] if best else None

def load(f): return json.load(open(FJ+f))['matches']
def teams(f):
    t=[]
    for m in load(f):
        for k in('team1','team2'):
            if m[k] not in t: t.append(m[k])
    return t
def table(f):
    s=collections.Counter(); gd=collections.Counter()
    for m in load(f):
        sc=m.get('score') or []
        ft=sc.get('ft') if isinstance(sc,dict) else sc
        s[m['team1']]+=0; s[m['team2']]+=0
        if not ft: continue
        a,b=ft; gd[m['team1']]+=a-b; gd[m['team2']]+=b-a
        if a>b: s[m['team1']]+=3
        elif b>a: s[m['team2']]+=3
        else: s[m['team1']]+=1; s[m['team2']]+=1
    return sorted(s,key=lambda t:(-s[t],-gd[t]))

def same(a,b):
    x,y=toks(a,True),toks(b,True)
    if not x or not y: return a==b
    if ('b' in a.split()) != ('b' in b.split()): return False
    return x<=y or y<=x
class Names(set):
    def __contains__(s,n): return any(same(n,m) for m in s)
    def __or__(s,o): return Names(set.union(s,o))
# أسماء أندية الدرجة الأولى الحالية (كما في ملفات openfootball) لاستبعادها من الدرجات الأقل
cur={c:Names(teams('2026-27/%s.1.json'%c)) for c in ['en','es','de','it','fr']}
lists={}
lists['en2']=teams('2026-27/en.2.json')
for c in ['es','de','it','fr']:
    old=teams('2025-26/%s.2.json'%c)
    down=[t for t in teams('2025-26/%s.1.json'%c) if t not in cur[c]]
    lists[c+'2']=[t for t in old if t not in cur[c]]+down
upper=cur['en']|Names(lists['en2'])
t3=table('2025-26/en.3.json'); t4=table('2025-26/en.4.json')
down2=[t for t in teams('2025-26/en.2.json') if t not in upper]
stay3=[t for t in t3 if t not in upper]
lists['en3']=stay3[:-4]+down2+t4[:4]
lists['en4']=[t for t in t4 if t not in upper and t not in Names(lists['en3'])]+stay3[-4:]
for k,f in [('be','2025-26/be.1'),('sco','2025-26/sco.1'),('gr','2025-26/gr.1'),('at','2025-26/at.1'),('at2','2025-26/at.2'),('br','2025/br.1'),('br2','2025/br.2'),('ar','2025/ar.1'),('co','2025/co.1'),('us','2025/mls'),('jp','2025/jp.1'),('cn','2025/cn.1')]:
    lists[k]=teams(f+'.json')
if 'us' in lists: pass

META={'en2':('الإنجليزي — الدرجة التانية','England',68,'en'),'en3':('الإنجليزي — الدرجة التالتة','England',63,'en2'),'en4':('الإنجليزي — الدرجة الرابعة','England',60,'en3'),
'es2':('الإسباني — الدرجة التانية','Spain',68,'es'),'de2':('الألماني — الدرجة التانية','Germany',67,'de'),'it2':('الإيطالي — الدرجة التانية','Italy',67,'it'),'fr2':('الفرنسي — الدرجة التانية','France',66,'fr'),
'be':('الدوري البلجيكي','Belgium',70,''),'sco':('الدوري الاسكتلندي','Scotland',66,''),'gr':('الدوري اليوناني','Greece',69,''),'at':('الدوري النمساوي','Austria',68,''),'at2':('النمساوي — الدرجة التانية','Austria',60,'at'),
'br':('الدوري البرازيلي','Brazil',74,''),'br2':('البرازيلي — الدرجة التانية','Brazil',65,'br'),'ar':('الدوري الأرجنتيني','Argentina',71,''),'co':('الدوري الكولومبي','Colombia',66,''),'us':('الدوري الأمريكي','United States',70,''),'jp':('الدوري الياباني','Japan',68,''),'cn':('الدوري الصيني','China',64,'')}
PAL=["#d62828","#1d4ed8","#f4f4f4","#15803d","#111111","#facc15","#7c3aed","#ea580c","#38bdf8","#9f1239","#0f766e","#be185d"]
def key(n): return unicodedata.normalize('NFKD',n).encode('ascii','ignore').decode().lower().replace('-',' ').strip() or n
have=set(key(p['name']) for l in d['leagues'] for c in l['clubs'] for p in c['players'])
used=set(); report=[]
# الأندية المحجوزة لدوريات الأولى الموجودة
for l in d['leagues']:
    for c in l['clubs']:
        i=match(c['name'],used)
        if i: used.add(i)
POS={'Goalkeeper':'GK','Defender':'DF','Midfield':'MF','Attack':'FW'}
for lid,(ar,country,base,up) in META.items():
    ns=list(dict.fromkeys(lists[lid]))
    clubs=[]
    for j,n in enumerate(ns):
        cid=match(n,used)
        if cid: used.add(cid)
        rows=sorted(byclub.get(cid,[]) if cid else [],key=lambda x:-mv.get(x['player_id'],0))
        vals=[mv.get(x['player_id'],0) for x in rows[:14] if mv.get(x['player_id'],0)>0]
        st=base-3
        if vals:
            val=62+9*math.log10(max(sum(vals)/len(vals),1e5)/1e5)
            st=int(round(max(base-5,min(base+6,0.6*val+0.4*base-1))))
        ps=[]
        for x in rows:
            if len(ps)>=22: break
            if x.get('date_of_death'): continue
            name=re.sub(r'\s*\(\d+\)$','',x['player_name']).strip(); pos=POS.get(x['main_position'])
            if not pos or not name or key(name) in have: continue
            try: age=(TODAY-datetime.date.fromisoformat(x['date_of_birth'][:10])).days//365
            except Exception: age=24
            if age>40 or age<15: continue
            v=mv.get(x['player_id'],0)
            r=st-7
            if v>0: r=0.65*(62+9*math.log10(max(v,1e5)/1e5))+0.35*(st-3)
            r=max(st-10,min(st+8,r))
            ps.append({'name':name,'pos':pos,'rating':int(max(50,min(85,round(r)))),'age':age}); have.add(key(name))
        clubs.append({'name':n,'color':PAL[(j*5+len(lid))%len(PAL)],'str':st,'players':ps})
        report.append((lid,n,names.get(cid,'-') if cid else '-',len(ps),st))
    if len(clubs)%2:
        clubs.remove(min(clubs,key=lambda c:(len(c['players']),c['str'])))
    L={'id':lid,'name':ar,'country':country,'clubs':clubs}
    if up: L['up']=up
    d['leagues'].append(L)
json.dump(d,open(W,'w'),ensure_ascii=False,separators=(',',':'))
for r in report: print(r[0],'|',r[1],'->',r[2],r[3],r[4])
print('leagues',len(d['leagues']),'clubs',sum(len(l['clubs']) for l in d['leagues']),'players',sum(len(c['players']) for l in d['leagues'] for c in l['clubs']))
