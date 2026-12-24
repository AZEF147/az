import json,csv,re,unicodedata,datetime,sys
TODAY=datetime.date(2026,12,24)
G='/home/claude/repo/games/AZ-FOOTBALL-2027/data/world.json'
def age(d):
    try: b=datetime.date.fromisoformat(d[:10]); return (TODAY-b).days//365
    except Exception: return 25
def norm(s):
    s=unicodedata.normalize('NFKD',s).encode('ascii','ignore').decode().lower()
    s=re.sub(r'[^a-z0-9 ]',' ',s)
    drop={'fc','cf','sc','afc','ac','as','ss','ssc','us','club','calcio','sk','fk','rc','cd','ca','sv','vfl','vfb','tsg','ud','sd','rcd','de','sad','1','05','07','04','1899','1909','1913','1901','29','de','futbol'}
    return ' '.join(w for w in s.split() if w not in drop)
ALIAS={'atletico madrid':'atletico madrid','bayern munchen':'bayern munchen','internazionale milano':'internazionale milano','olympique marseille':'olympique marseille','strasbourg':'strasbourg alsace','sporting cp':'sporting clube portugal','benfica':'sport lisboa e benfica','sl benfica':'sport lisboa e benfica','atalanta bergamo':'atalanta','psv eindhoven':'psv','feyenoord':'feyenoord rotterdam','ajax':'ajax','bayer leverkusen':'bayer leverkusen','olympique lyonnais':'olympique lyonnais','lens':'racing lens','real betis':'real betis balompie','real sociedad':'real sociedad','rennais':'stade rennais','celta vigo':'celta vigo','monaco':'monaco'}
STARS={"Haaland":91,"Mbapp":91,"Lamine Yamal":90,"Demb":89,"Bellingham":89,"Vinícius":89,"Harry Kane":90,"Rodrigo Hernández":89,"Pedri":89,"Vitinha":88,"Raphinha":88,"Saka":87,"Rice":87,"Wirtz":87,"Musiala":87,"Olise":88,"Kvaratskhelia":88,"Van Dijk":86,"Virgil":86,"Courtois":88,"Donnarumma":87,"Alisson":86,"Hakimi":87,"Valverde":87,"Palmer":86,"Saliba":87,"Gabriel Magalh":86,"Lautaro":87,"Isak":86,"Salah":86,"Messi":86,"Ronaldo dos Santos":82,"Cristiano Ronaldo":82,"Lewandowski":84,"Neuer":84,"Bruno Fernandes":86,"B.Fernandes":86,"Odegaard":85,"Ødegaard":85,"Foden":85,"Cherki":85,"Trézéguet":76,"Emam Ashour":76,"Zizo":76,"Marmoush":82}
def star(n):
    for k,v in STARS.items():
        if k.lower() in n.lower(): return v
    return 0

# ---------- الدوريات ----------
ELITE={'Real Madrid CF':86,'FC Barcelona':86,'Manchester City FC':85,'FC Bayern München':86,'Paris Saint-Germain FC':86,'Arsenal FC':85,'Liverpool FC':84,'FC Internazionale Milano':83,'Club Atlético de Madrid':83,'Chelsea FC':82,'Manchester United FC':81,'Tottenham Hotspur FC':80,'Newcastle United FC':80,'Aston Villa FC':80,'Borussia Dortmund':81,'Bayer 04 Leverkusen':80,'AC Milan':81,'Juventus FC':81,'SSC Napoli':82,'RB Leipzig':79,'AS Monaco FC':78,'Sport Lisboa e Benfica':79,'FC Porto':79,'Sporting Clube de Portugal':80,'PSV':78,'AFC Ajax':76,'Feyenoord Rotterdam':77,'AS Roma':80,'Atalanta BC':79,'Athletic Club':79,'Villarreal CF':79,'Real Betis Balompié':78,'Olympique de Marseille':79,'Olympique Lyonnais':78,'Lille OSC':78,'الأهلي':76,'الزمالك':73,'بيراميدز':74,'الهلال':81,'النصر':80,'الاتحاد':78,'الأهلي السعودي':79,'القادسية':76,'Galatasaray SK':80,'Fenerbahçe SK':79,'Beşiktaş JK':76,'Trabzonspor':75}
COL={'Real Madrid':'#f4f4f4','Barcelona':'#a50044','Manchester City':'#6cabdd','Bayern':'#dc052d','Paris Saint-Germain':'#14306b','Arsenal':'#ef0107','Liverpool':'#c8102e','Internazionale':'#0b4ea2','Atlético de Madrid':'#cb3524','Chelsea':'#034694','Manchester United':'#da291c','Tottenham':'#f4f4f4','Newcastle':'#202020','Villa':'#670e36','Dortmund':'#fde100','Leverkusen':'#e32221','AC Milan':'#b3121d','Juventus':'#f4f4f4','Napoli':'#12a0d7','الأهلي':'#c8102e','الزمالك':'#f4f4f4','بيراميدز':'#1c3f94','الهلال':'#005baa','النصر':'#fbe122','الاتحاد':'#f6c40f','الأهلي السعودي':'#0f7a3d','Galatasaray':'#a90432','Fenerbahçe':'#0b2a6f','Porto':'#1f4fa3','Benfica':'#e83030','Sporting Clube de Portugal':'#00804b','Ajax':'#d2122e','PSV':'#ed1c24','Roma':'#8e1f2f','Lazio':'#87d8f7','Everton':'#003399','Leeds':'#f4f4f4','Sunderland':'#eb172b','Brighton':'#0057b8','Fulham':'#f4f4f4','Brentford':'#e30613','Forest':'#dd0000','Crystal':'#1b458f','Bournemouth':'#da291c','Ipswich':'#3a64a3','Hull':'#f5a12d','Coventry':'#62b5e5','Marseille':'#2faee0','Lyon':'#f4f4f4','Monaco':'#e63031','Fiorentina':'#482e92','Atalanta':'#1e71b8','Como':'#0a3d91','Athletic Club':'#ee2523','Villarreal':'#ffe667','Sevilla':'#f4f4f4','Valencia':'#f4f4f4','Betis':'#00954c'}
def color(n,i):
    for k in sorted(COL,key=len,reverse=True):
        if k==n or (ord(k[0])<128 and k in n): return COL[k]
    return ["#d62828","#1d4ed8","#f4f4f4","#15803d","#111111","#facc15","#7c3aed","#ea580c","#38bdf8","#9f1239"][i%10]
def teams(f):
    t=[]
    for m in json.load(open(f))['matches']:
        for k in('team1','team2'):
            if m[k] not in t: t.append(m[k])
    return t
L=[]
def league(i,name,country,names,base):
    L.append({"id":i,"name":name,"country":country,"clubs":[{"name":n,"color":color(n,j),"str":ELITE.get(n,base+(j*7)%5-2),"players":[]} for j,n in enumerate(names)]})
F='football.json/2026-27/'
league('en','الدوري الإنجليزي','England',teams(F+'en.1.json'),76)
league('es','الدوري الإسباني','Spain',teams(F+'es.1.json'),75)
league('de','الدوري الألماني','Germany',teams(F+'de.1.json'),74)
league('it','الدوري الإيطالي','Italy',teams(F+'it.1.json'),74)
league('fr','الدوري الفرنسي','France',teams(F+'fr.1.json'),73)
league('nl','الدوري الهولندي','Netherlands',teams(F+'nl.1.json'),70)
league('pt','الدوري البرتغالي','Portugal',teams(F+'pt.1.json'),70)
league('eg','الدوري المصري','Egypt',"الأهلي,الزمالك,بيراميدز,المصري,الاتحاد السكندري,سموحة,إنبي,سيراميكا كليوباترا,البنك الأهلي,زد,بتروجت,الجونة,طلائع الجيش,غزل المحلة".split(','),66)
league('sa','الدوري السعودي','Saudi Arabia',"الهلال,النصر,الاتحاد,الأهلي السعودي,القادسية,الشباب,الاتفاق,التعاون,الفتح,الفيحاء,الخليج,الخلود,نيوم,الحزم".split(','),72)
league('tr','الدوري التركي','Turkey',["Galatasaray SK","Fenerbahçe SK","Beşiktaş JK","Trabzonspor","Başakşehir FK","Samsunspor","Göztepe SK","Konyaspor","Kasımpaşa SK","Çaykur Rizespor","Alanyaspor","Gaziantep FK","Eyüpspor","Kocaelispor"],71)

# ---------- لاعبو الدوري الإنجليزي (موسم 26/27) ----------
tm={r['id']:r['name'] for r in csv.DictReader(open('fpl/data/2026-27/teams.csv'))}
full={"Man City":"Manchester City FC","Man Utd":"Manchester United FC","Spurs":"Tottenham Hotspur FC","Nott'm Forest":"Nottingham Forest FC"}
en={c['name']:c for c in L[0]['clubs']}
def club_en(s):
    if s in full: return en[full[s]]
    return next(c for n,c in en.items() if n.startswith(s) or s in n)
fplnames=[]
for r in csv.DictReader(open('fpl/data/2026-27/players_raw.csv')):
    pos={'1':'GK','2':'DF','3':'MF','4':'FW'}.get(r['element_type'])
    if not pos or r.get('status')=='u': continue
    c=club_en(tm[r['team']])
    fn=r['first_name']+' '+r['second_name']; web=r['web_name']
    nm=web if len(fn)>20 else fn
    fplnames.append(set(norm(fn).split()))
    rt=star(fn) or star(web)
    if not rt:
        cost=int(r['now_cost'])/10; mins=int(r.get('minutes') or 0)
        rt=round(c['str']-8+min(cost-4,6)*2.2+min(mins,1400)/250)
    c['players'].append({"name":nm,"pos":pos,"rating":max(55,min(92,rt)),"age":age(r.get('birth_date') or '')})

def add(club,lst):
    c=next(c for l in L for c in l['clubs'] if c['name']==club)
    for n,p,r,a in lst: c['players'].append({"name":n,"pos":p,"rating":r,"age":a})
EXTRA={'FC Internazionale Milano':[("Nicolò Barella","MF",87,29),("Alessandro Bastoni","DF",86,27),("Federico Dimarco","DF",85,29)],
 'Real Madrid CF':[("Eduardo Camavinga","MF",83,24),("Trent Alexander-Arnold","DF",85,28),("Dean Huijsen","DF",83,21)]}
# ---------- قوائم كأس العالم 2026 ----------
AR={'Czech Republic':('التشيك',74),'Mexico':('المكسيك',78),'South Africa':('جنوب أفريقيا',71),'South Korea':('كوريا الجنوبية',77),'Bosnia and Herzegovina':('البوسنة',73),'Canada':('كندا',75),'Qatar':('قطر',68),'Switzerland':('سويسرا',80),'Brazil':('البرازيل',85),'Haiti':('هايتي',66),'Morocco':('المغرب',83),'Scotland':('اسكتلندا',75),'Australia':('أستراليا',73),'Paraguay':('باراغواي',75),'Turkey':('تركيا',79),'United States':('أمريكا',77),'Curaçao':('كوراساو',66),'Ecuador':('الإكوادور',77),'Germany':('ألمانيا',84),'Ivory Coast':('كوت ديفوار',77),'Japan':('اليابان',79),'Netherlands':('هولندا',84),'Sweden':('السويد',77),'Tunisia':('تونس',72),'Belgium':('بلجيكا',82),'Egypt':('مصر',77),'Iran':('إيران',73),'New Zealand':('نيوزيلندا',66),'Cape Verde':('الرأس الأخضر',70),'Saudi Arabia':('السعودية',71),'Spain':('إسبانيا',88),'Uruguay':('أوروغواي',80),'France':('فرنسا',89),'Iraq':('العراق',69),'Norway':('النرويج',81),'Senegal':('السنغال',80),'Algeria':('الجزائر',77),'Argentina':('الأرجنتين',88),'Austria':('النمسا',77),'Jordan':('الأردن',69),'Colombia':('كولومبيا',81),'DR Congo':('الكونغو الديمقراطية',72),'Portugal':('البرتغال',86),'Uzbekistan':('أوزبكستان',70),'Croatia':('كرواتيا',80),'England':('إنجلترا',87),'Ghana':('غانا',73),'Panama':('بنما',70)}
NC={'Brazil':'#facc15','Argentina':'#75c7f0','France':'#1e3a8a','Spain':'#c1121f','England':'#f4f4f4','Germany':'#f4f4f4','Portugal':'#9f1239','Netherlands':'#ea580c','Egypt':'#c1121f','Morocco':'#c1121f','Saudi Arabia':'#15803d','Algeria':'#f4f4f4','Japan':'#1e40af','Uruguay':'#38bdf8','Colombia':'#facc15','Belgium':'#b91c1c','Croatia':'#ef4444'}
idx={}
for l in L:
    if l['id'] in('en',): continue
    for c in l['clubs']: idx[(l['country'],norm(c['name']))]=c
ccode={'ESP':'Spain','GER':'Germany','ITA':'Italy','FRA':'France','NED':'Netherlands','POR':'Portugal','TUR':'Turkey','EGY':'Egypt','KSA':'Saudi Arabia'}
ARCLUB={'al ahly':('Egypt','الأهلي'),'zamalek':('Egypt','الزمالك'),'pyramids':('Egypt','بيراميدز'),'al masry':('Egypt','المصري'),'enppi':('Egypt','إنبي'),'zed':('Egypt','زد'),'ceramica cleopatra':('Egypt','سيراميكا كليوباترا'),'al hilal':('Saudi Arabia','الهلال'),'al nassr':('Saudi Arabia','النصر'),'al ittihad':('Saudi Arabia','الاتحاد'),'al ahli':('Saudi Arabia','الأهلي السعودي'),'al qadsiah':('Saudi Arabia','القادسية'),'al shabab':('Saudi Arabia','الشباب'),'al ettifaq':('Saudi Arabia','الاتفاق'),'al taawoun':('Saudi Arabia','التعاون'),'al fateh':('Saudi Arabia','الفتح'),'neom':('Saudi Arabia','نيوم'),'al khaleej':('Saudi Arabia','الخليج'),'al fayha':('Saudi Arabia','الفيحاء')}
N=[];unmatched={}
for t in json.load(open('worldcup.json/2026/worldcup.squads.json')):
    ar,st=AR[t['name']]; ps=[]
    for p in t['players']:
        cl=p.get('club') or {}; cn=cl.get('name',''); country=ccode.get(cl.get('country',''))
        key=norm(cn); key=ALIAS.get(key,key)
        target=None
        if country in('Egypt','Saudi Arabia'):
            for k,(co,a) in ARCLUB.items():
                if co==country and norm(cn).startswith(norm(k)): target=idx[(co,norm(a) if norm(a) else '')] if False else next(c for l in L if l['country']==co for c in l['clubs'] if c['name']==a)
        elif country:
            target=idx.get((country,key))
            if not target:
                cands=[c for (co,k),c in idx.items() if co==country and k and key and (k in key or key in k)]
                if len(cands)==1: target=cands[0]
        st_club=target['str'] if target else st-1
        rt=star(p['name']) or max(58,min(86,round((st_club*0.6+st*0.4)+(2 if p['number']<=11 else -3))))
        q={"name":p['name'],"pos":p['pos'],"rating":rt,"age":age(p.get('date_of_birth',''))}
        ps.append(q)
        words=set(norm(p['name']).split())
        if target and not any(len(words&f)>=2 or (len(words)==1 and words<=f) for f in fplnames):
            target['players'].append(q)
        elif country: unmatched[cn]=unmatched.get(cn,0)+1
    N.append({"name":ar,"en":t['name'],"str":st,"color":NC.get(t['name'],color(t['name'],len(N))),"players":ps})
for k,v in EXTRA.items():
    c=next(c for l in L for c in l['clubs'] if c['name']==k)
    have={norm(p['name']) for p in c['players']}
    add(k,[x for x in v if norm(x[0]) not in have])
json.dump({"leagues":L,"nations":sorted(N,key=lambda n:-n['str'])},open(G,'w'),ensure_ascii=False,separators=(',',':'))
print('clubs',sum(len(l['clubs']) for l in L),'club players',sum(len(c['players']) for l in L for c in l['clubs']),'nations',len(N))
for l in L: print(l['id'],[len(c['players']) for c in l['clubs']])
print(sorted(unmatched.items(),key=lambda x:-x[1])[:30])
