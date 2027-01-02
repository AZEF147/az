class_name Plus
extends RefCounted
## عمق مسيرة اللاعب (خطة الموسم، الأنشطة، المهارات الخاصة، الرعاة) وسوق الانتقالات

# ---------- خطة الموسم ----------
## [المفتاح، النص، المطلوب]
const PLANS := {
	"scorer": {"name": "هدّاف الفريق", "info": "سجّل وسيبك من أي حاجة تانية", "goals": [["goals", "أهداف", 14], ["apps", "مباريات", 22], ["avg", "متوسط التقييم", 6.8], ["train", "حصص تدريب", 8]]},
	"maestro": {"name": "عقل الملعب", "info": "مستوى ثابت وثقة المدرب", "goals": [["avg", "متوسط التقييم", 7.0], ["apps", "مباريات", 24], ["video", "جلسات تحليل", 6], ["trust", "ثقة المدرب", 70]]},
	"star": {"name": "نجم الجماهير", "info": "إعلام وجماهيرية وأهداف", "goals": [["fans", "الجماهيرية", 50], ["media", "ظهور إعلامي وخيري", 8], ["goals", "أهداف", 8], ["apps", "مباريات", 18]]},
	"rock": {"name": "أساسي لا يُستغنى عنه", "info": "التزام وانضباط", "goals": [["apps", "مباريات", 28], ["trust", "ثقة المدرب", 75], ["avg", "متوسط التقييم", 6.7], ["clean", "إنذارات (بحد أقصى)", 5]]},
	"complete": {"name": "لاعب متكامل", "info": "توازن بين التعب والراحة", "goals": [["train", "حصص تدريب", 10], ["rest", "أيام راحة", 4], ["avg", "متوسط التقييم", 6.8], ["apps", "مباريات", 20]]}}

static func fresh_stats() -> Dictionary:
	return {"apps": 0, "goals": 0, "rsum": 0.0, "train": 0, "rest": 0, "video": 0, "media": 0, "cards": 0}

## يكمل أي مفاتيح ناقصة (للحفظ القديم)
static func ensure() -> void:
	var c: Dictionary = Game.career
	var d := {"season_plan": "", "stats": fresh_stats(), "acted": "", "traits": [], "sponsor": {}, "captain": false,
		"free": [], "gone": [], "loaned": [], "loan_from": [], "contacted": "",
		"energy": 100, "posted": "", "followers": 1200, "assists": {}, "motm": {}, "titles": [], "moves": [],
		"party": "", "partied": 0, "ucl": {"alive": false, "stage": 0}, "meeting": false, "record": [0, 0, 0], "match_log": {}, "last_motm": ""}
	for k in d:
		if not c.has(k):
			c[k] = d[k]
	if c.free.is_empty():
		c.free = make_free(70)

static func target(g: Array) -> float:
	if g[0] == "goals":
		var k: float = {"FW": 1.0, "MF": 0.6, "DF": 0.25, "GK": 0.0}[Game.me().pos]
		return maxf(1.0, roundf(g[2] * k))
	return g[2]

static func value(key: String) -> float:
	var c: Dictionary = Game.career
	var s: Dictionary = c.stats
	match key:
		"avg":
			return snappedf(s.rsum / maf(s.apps), 0.1)
		"trust":
			return c.trust
		"fans":
			return c.fans
		"clean":
			return s.cards
	return s[key]

static func maf(n: int) -> float:
	return maxf(1.0, float(n))

## [[النص، الحالي، المطلوب، تحقق؟]]
static func objectives() -> Array:
	var out := []
	for g in PLANS[Game.career.season_plan].goals:
		var v := value(g[0])
		var t := target(g)
		var ok := v <= t if g[0] == "clean" else v >= t - 0.001
		if g[0] == "clean" and Game.career.stats.apps < 10:
			ok = false
		out.append([g[1], v, t, ok])
	return out

## تقرير آخر الموسم: النقاط تنزل هنا فقط
static func report() -> Dictionary:
	var m: Dictionary = Game.me()
	var lines := []
	var total := 0
	if Game.career.stats.apps >= 8:
		lines.append(["إتمام الموسم", 2])
	var done := 0
	if Game.career.season_plan != "":
		for o in objectives():
			if o[3]:
				done += 1
		lines.append(["أهداف الخطة المحققة (%d من 4)" % done, done * 2])
		if done == 4:
			lines.append(["مكافأة إنهاء الخطة كاملة", 3])
	lines.append(["مجهود التدريب", mini(4, int(m.xp / Game.xp_need()))])
	if m.age <= 21:
		lines.append(["موهبة صغيرة السن", 1])
	for l in lines:
		total += l[1]
	return {"lines": lines, "total": total}

static func claim() -> void:
	var r := report()
	var m: Dictionary = Game.me()
	m.points += r.total
	m.xp = m.xp % Game.xp_need()
	Game.news("نهاية الموسم: حصلت على %d نقطة تطوير" % r.total)
	Game.career.stats = fresh_stats()
	Game.career.season_plan = ""

# ---------- نشاط الأسبوع ----------
const ACTIVITIES := [
	{"id": "train", "name": "حصة فنية", "info": "خبرة أكتر", "stat": "train", "fx": {"xp": 25, "energy": -6}},
	{"id": "gym", "name": "صالة الجيم", "info": "خبرة مع مخاطرة إجهاد", "stat": "train", "fx": {"xp": 40, "morale": -3, "energy": -12}},
	{"id": "rest", "name": "راحة واستشفاء", "info": "ترجع طاقتك", "stat": "rest", "fx": {"energy": 30, "morale": 4}},
	{"id": "video", "name": "تحليل الفيديو", "info": "المدرب يلاحظ", "stat": "video", "fx": {"trust": 3, "xp": 8}},
	{"id": "media", "name": "لقاء تليفزيوني", "info": "جماهيرية", "stat": "media", "fx": {"fans": 4, "trust": -1}},
	{"id": "charity", "name": "زيارة خيرية", "info": "جماهيرية ومعنويات", "stat": "media", "fx": {"fans": 3, "morale": 3}},
	{"id": "team", "name": "خروجة مع الزملاء", "info": "جو الفريق", "stat": "", "fx": {"morale": 5, "trust": 1}},
	{"id": "ad", "name": "تصوير إعلان", "info": "فلوس (يحتاج جماهيرية 25)", "stat": "media", "fx": {"money": 30, "trust": -3, "fans": 2}}]

static func week_key() -> String:
	return "%d-%d" % [Game.career.season, int(Game.career.round)]

static func do_activity(a: Dictionary) -> String:
	var c: Dictionary = Game.career
	c.acted = week_key()
	if a.stat != "":
		c.stats[a.stat] += 1
	if a.id == "rest" and c.injury > 0 and randf() < 0.5:
		c.injury -= 1
	if a.id == "gym" and randf() < 0.04:
		c.injury = randi_range(1, 2)
		Game.save()
		return "إصابة في الجيم! غياب %d مباريات" % c.injury
	return a.name + ":  " + Game.apply(a.fx)

# ---------- مهارات خاصة ----------
const TRAITS := {
	"sniper": {"name": "قنّاص", "info": "+3 تسديد", "attr": "shoot"},
	"architect": {"name": "صانع ألعاب", "info": "+3 تمرير", "attr": "pass"},
	"rocket": {"name": "صاروخ", "info": "+3 سرعة", "attr": "pace"},
	"magician": {"name": "ساحر", "info": "+3 مراوغة", "attr": "dribble"},
	"iron": {"name": "جسم حديدي", "info": "إصابات أقل للنص", "attr": ""}}
const TRAIT_COST := 4

static func buy_trait(id: String) -> void:
	var m: Dictionary = Game.me()
	if m.points < TRAIT_COST or id in Game.career.traits:
		return
	m.points -= TRAIT_COST
	Game.career.traits.append(id)
	var a: String = TRAITS[id].attr
	if a != "":
		m[a] = mini(99, m[a] + 3)
		Game.recalc()
	Game.save()

# ---------- الرعاة (شركات خيالية) ----------
const SPONSORS := [
	{"name": "NileBoot", "fans": 15, "app": 2, "goal": 5},
	{"name": "Falcon Energy", "fans": 40, "app": 6, "goal": 14},
	{"name": "Orbit Wear", "fans": 70, "app": 15, "goal": 35}]

## بعد كل مباراة: أموال الراعي، الشارة، والأرقام القياسية الشخصية
static func after_match(goals: int, minutes: int, rating: float) -> void:
	var c: Dictionary = Game.career
	var m: Dictionary = Game.me()
	if minutes <= 0:
		return
	c.stats.apps += 1
	c.stats.goals += goals
	c.stats.rsum += rating
	if not c.sponsor.is_empty():
		m.money += c.sponsor.app + c.sponsor.goal * goals
	if rating >= 8.0 or goals >= 2:
		sponsor_reward(c, m)
	for n in [1, 10, 25, 50, 100, 200]:
		if goals > 0 and m.goals >= n and m.goals - goals < n:
			Game.award("الهدف رقم %d في المسيرة" % n, n, 3)
	for n in [1, 50, 100, 200, 300]:
		if m.apps == n:
			Game.award("المباراة رقم %d" % n, n / 2, 2)
	if not c.captain and c.trust >= 85 and m.apps >= 30:
		c.captain = true
		Game.award("شارة الكابتن", 50, 10)

## رعاة كبار مبيعرضوش غير على اللي بيتألق: عرضهم بيوصل بعد ماتش مميز
const ELITE := [{"name": "Aurum Sport", "fans": 0, "app": 25, "goal": 60, "sign": 120},
	{"name": "Pulse Cola", "fans": 0, "app": 55, "goal": 90, "sign": 250},
	{"name": "Titan Motors", "fans": 0, "app": 100, "goal": 150, "sign": 500}]

static func sponsor_reward(c: Dictionary, m: Dictionary) -> void:
	if not c.sponsor.is_empty():
		var bonus := int(c.sponsor.app) * 3
		m.money += bonus
		Game.news("مكافأة تألق من %s: %d ألف" % [c.sponsor.name, bonus])
	if not c.get("sponsor_offer", {}).is_empty():
		return
	for sp in ELITE:
		if int(sp.app) > int(c.sponsor.get("app", 0)):
			c["sponsor_offer"] = sp.duplicate()
			Game.news("عرض رعاية جديد من %s بعد أدائك المميز" % sp.name)
			return

static func answer_offer(accept: bool) -> void:
	var c: Dictionary = Game.career
	var sp: Dictionary = c.get("sponsor_offer", {})
	if sp.is_empty():
		return
	if accept:
		c.sponsor = sp
		Game.me().money += int(sp.sign)
		Game.news("وقّعت مع %s وأخدت %d ألف مقدم" % [sp.name, int(sp.sign)])
	c["sponsor_offer"] = {}
	Game.save()

# ---------- سوق الانتقالات ----------
const FIRST := ["Karim", "Mateo", "Luka", "Youssef", "Andre", "Marco", "Ivan", "Diego", "Sami", "Jonas", "Pedro", "Malik", "Nikola", "Emre", "Kofi", "Rafa", "Tarek", "Bruno", "Milan", "Arda"]
const LAST := ["Fernandez", "Mansour", "Kovac", "Okafor", "Lindberg", "Santos", "Haddad", "Novak", "Ricci", "Mensah", "Vidal", "Aydin", "Bakker", "Pereira", "Salem", "Keller", "Duarte", "Sow", "Moretti", "Nagy"]

## لاعبون أحرار خياليون
static func make_free(n: int) -> Array:
	var out := []
	var used := {}
	while out.size() < n:
		var nm := "%s %s" % [FIRST[randi() % FIRST.size()], LAST[randi() % LAST.size()]]
		if used.has(nm):
			continue
		used[nm] = true
		out.append({"name": nm, "pos": ["GK", "DF", "DF", "MF", "MF", "FW"][randi() % 6], "rating": randi_range(62, 79), "age": randi_range(18, 35)})
	return out

## كل اللاعبين: أندية + أحرار. status = club / loan / free
static var _cache: Array = []
static var _cache_key := ""

## القايمة كبيرة (آلاف اللاعيبة): بنبنيها مرة ونعيدها لحد ما حاجة تتغير
static func pool() -> Array:
	var c: Dictionary = Game.career
	var key := str([Game.world.leagues.size(), c.league, c.club, c.season,
		c.squad.map(func(p): return p.name), c.gone, c.loaned.size(), c.free.size()])
	if key != _cache_key:
		_cache = _build_pool()
		_cache_key = key
	return _cache.duplicate()

static func _build_pool() -> Array:
	var c: Dictionary = Game.career
	var skip := {}
	for p in c.squad:
		skip[p.name] = true
	for n in c.gone:
		skip[n] = true
	for p in c.loaned:
		skip[p.name] = true
	var out := []
	for li in Game.world.leagues.size():
		for ci in Game.world.leagues[li].clubs.size():
			if li == int(c.league) and ci == int(c.club):
				continue
			var club: Dictionary = Game.world.leagues[li].clubs[ci]
			var sorted: Array = club.players.duplicate()
			sorted.sort_custom(func(a, b): return a.rating > b.rating)
			for i in sorted.size():
				var p: Dictionary = sorted[i]
				if skip.has(p.name):
					continue
				var st := "loan" if i >= 14 or (i >= 9 and p.age <= 22) else "club"
				out.append({"name": p.name, "pos": p.pos, "rating": int(p.rating), "age": int(p.age), "club": club.name, "color": club.color, "li": li, "ci": ci, "status": st})
	for p in c.free:
		if not skip.has(p.name):
			out.append(p.merged({"club": "لاعب حر", "color": "#5b6270", "status": "free"}))
	return out

static func fold(s: String) -> String:
	var out := s.to_lower()
	var map := {"a": "áàâäãåā", "e": "éèêëēęě", "i": "íìîïīı", "o": "óòôöõøō", "u": "úùûüūů", "c": "çćč", "n": "ñńň", "s": "šśş", "z": "žźż", "g": "ğ", "y": "ýÿ", "l": "ł", "r": "ř", "d": "đ"}
	for k in map:
		for ch in map[k]:
			out = out.replace(ch, k)
	return out

static func fee(p: Dictionary, loan: bool) -> int:
	var full := Game.price(p)
	full = maxi(1, roundi(full * (1.0 - 0.04 * int(City.levels().scout)))) # شبكة الكشافين بتقلل السعر
	if p.status == "free":
		return maxi(1, full / 5)
	return maxi(1, full / 6) if loan else full

## المدرب: شراء / ضم حر / استعارة
static func sign_player(p: Dictionary, loan: bool, factor := 1.0, price := -1, wage := -1, starter := false) -> String:
	var c: Dictionary = Game.career
	var cost := price if price >= 0 else roundi(fee(p, loan) * factor)
	if wage < 0:
		wage = Boss.wage_of(p)
	if factor < 1.0 and randf() > 0.4:
		return "%s رفض العرض، وعاوز المبلغ كامل" % p.club
	if Boss.wage_bill() + wage > c.wage_cap:
		return "الإدارة: الراتب يعدي سقف الرواتب (%d ألف)" % c.wage_cap
	if c.budget < cost:
		return "الميزانية لا تكفي (%d مليون)" % cost
	if c.squad.size() >= 30:
		return "القائمة ممتلئة (30 لاعباً)"
	Boss.money("transfers", -cost)
	var q := {"name": p.name, "pos": p.pos, "rating": p.rating, "age": p.age, "contract": 4, "wage": wage}
	if loan:
		q.loan = true
	c.squad.append(q)
	c.free = c.free.filter(func(x): return x.name != p.name)
	# يدخل التشكيلة لو أفضل من أضعف أساسي في مركزه
	var worst := -1
	for i in 11:
		if c.squad[i].pos == q.pos and (worst < 0 or c.squad[i].rating < c.squad[worst].rating):
			worst = i
	if worst >= 0 and (starter or c.squad[worst].rating < q.rating):
		var last: int = c.squad.size() - 1
		c.squad[last] = c.squad[worst]
		c.squad[worst] = q
	var line := ("استعارة %s حتى نهاية الموسم" if loan else "تعاقدنا رسمياً مع %s") % p.name
	c.walks = c.get("walks", []) + [{"name": p.name, "in": true}]
	Game.news(line)
	var art := Press.article(2, "رسمياً", "رسمياً: %s ينضم إلى %s" % [p.name, Game.my_club().name], line + ". قيمة الصفقة %d مليون." % cost, Game.my_club())
	art.date = Press.date(c.season, int(c.round))
	c.press.push_front(art)
	Game.save()
	return line

## بيع أو إعارة من فريقي
static func release(i: int, loan: bool, price := -1) -> String:
	var c: Dictionary = Game.career
	if c.squad.size() <= 15:
		return "مينفعش، القائمة صغيرة"
	var p: Dictionary = c.squad[i]
	if p.get("loan", false):
		return "%s معار لينا أصلاً" % p.name
	if i < 11:
		for j in range(11, c.squad.size()):
			if c.squad[j].pos == p.pos:
				var t: Dictionary = c.squad[j]
				c.squad[j] = p
				c.squad[i] = t
				i = j
				break
		if i < 11:
			return "مفيش بديل في مركزه"
	c.squad.remove_at(i)
	var line: String
	if loan:
		c.loaned.append(p)
		line = "أعرنا %s لنهاية الموسم" % p.name
	else:
		var got := price if price >= 0 else maxi(1, roundi(Game.price(p) * 0.8))
		Boss.money("sales", got)
		c.gone.append(p.name)
		line = "بعنا %s مقابل %d مليون" % [p.name, got]
	c.walks = c.get("walks", []) + [{"name": p.name, "in": false}]
	Game.news(line)
	Game.save()
	return line

## اللاعب: يطلب إعارة من أندية تديه دقايق
static func loan_offers() -> int:
	var c: Dictionary = Game.career
	var m: Dictionary = Game.me()
	var all := []
	for li in Game.world.leagues.size():
		for ci in Game.world.leagues[li].clubs.size():
			var s := int(Game.world.leagues[li].clubs[ci].str)
			if s >= m.rating - 2 and s <= m.rating + 9 and not (li == int(c.league) and ci == int(c.club)):
				all.append([li, ci])
	all.shuffle()
	c.offers = c.offers.filter(func(o): return o.kind != "loan")
	for o in all.slice(0, 3):
		c.offers.append({"kind": "loan", "league": o[0], "club": o[1], "wage": m.wage, "years": 1})
	Game.save()
	return mini(3, all.size())

## اللاعب: الوكيل يتواصل مع نادٍ بعينه
static func contact(li: int, ci: int) -> String:
	var c: Dictionary = Game.career
	var m: Dictionary = Game.me()
	var club: Dictionary = Game.world.leagues[li].clubs[ci]
	if c.contacted == week_key():
		return "وكيلك: كفاية اتصال واحد في الأسبوع"
	c.contacted = week_key()
	var level: float = m.rating + (Game.form() - 6.3) * 5.0 + Game.AGENTS[c.agent].skill * 2
	if int(club.str) > level + 9:
		Game.save()
		return "%s: المستوى لسه مش كفاية" % club.name
	var wage := maxi(7, int(pow(m.rating - 52, 2) / 4.0) + 2)
	c.offers.append({"kind": "transfer", "league": li, "club": ci, "wage": wage, "years": 3})
	Game.save()
	return "%s مهتم! العرض في صفحة العقود" % club.name
