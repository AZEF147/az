class_name Boss
extends RefCounted
## شغل المدرب: المالية، العقود، اجتماعات الإدارة، التدريب الجماعي (والتقديرات المالية تقديرية)

# طلبات المدير الفني من الإدارة: [المفتاح، العنوان، الشرح]
const REQUESTS := [
	["budget", "زيادة ميزانية الانتقالات", "ربع ميزانية النادي الأساسية زيادة"],
	["wages", "رفع سقف الرواتب", "15% زيادة عشان تجدد وتتعاقد"],
	["camp", "معسكر تدريبي", "يتكلف 3 مليون ويرفع المعنويات"],
	["signing", "تدعيم أضعف مركز", "الإدارة تتعاقد مع أفضل لاعب حر في المركز"]]

static func request_wait() -> int: # جولات لحد الطلب الجاي
	var c: Dictionary = Game.career
	return maxi(0, 4 - (int(c.season) * 100 + int(c.round) - int(c.get("asked_at", -99))))

static func weakest_pos() -> String:
	var worst := ""
	var low := 999.0
	for pos in ["GK", "DF", "MF", "FW"]:
		var total := 0.0
		var n := 0
		for i in 11:
			if Game.career.squad[i].pos == pos:
				total += float(Game.career.squad[i].rating)
				n += 1
		if n > 0 and total / n < low:
			low = total / n
			worst = pos
	return worst

static func request(key: String) -> String:
	var c: Dictionary = Game.career
	if request_wait() > 0:
		return "الإدارة: استنى %d جولات قبل طلب جديد" % request_wait()
	c.asked_at = int(c.season) * 100 + int(c.round)
	var out := ""
	if randi() % 100 >= int(c.trust) + 10:
		c.trust = clampi(c.trust - 2, 0, 100)
		out = "الإدارة رفضت الطلب. حسّن النتائج الأول (الثقة %d)" % c.trust
	elif key == "budget":
		var add := maxi(5, budget_for(int(Game.my_club().str)) / 4)
		money("board", add)
		out = "الإدارة وافقت: +%d مليون" % add
	elif key == "wages":
		c.wage_cap = int(c.wage_cap * 1.15)
		out = "الإدارة وافقت: سقف الرواتب بقى %d ألف" % c.wage_cap
	elif key == "camp":
		if c.budget < 3:
			out = "مفيش 3 مليون للمعسكر"
		else:
			money("camp", -3)
			c.morale = clampi(c.morale + 10, 10, 100)
			out = "المعسكر اتعمل والمعنويات ارتفعت"
	else:
		var pos := weakest_pos()
		var found: Array = Plus.pool().filter(func(p): return p.status == "free" and p.pos == pos)
		found.sort_custom(func(a, b): return a.rating > b.rating)
		out = "الإدارة ملقتش لاعب حر مناسب"
		for p in found:
			out = Plus.sign_player(p, false)
			if out.begins_with("تعاقد"):
				break
	Game.news(out)
	Game.save()
	return out

const ROLES := {
	"GK": ["حارس تقليدي", "حارس ليبرو"],
	"DF": ["قلب دفاع", "ظهير مهاجم", "ليبرو"],
	"MF": ["صانع ألعاب", "ارتكاز", "جناح", "لاعب صندوق"],
	"FW": ["مهاجم صريح", "مهاجم وهمي", "جناح هجومي"]}

static func budget_for(strength: int) -> int: # مليون
	return maxi(5, int(pow(maxf(strength - 62.0, 1.0), 2.0) / 3.2))

static func wage_of(p: Dictionary) -> int: # ألف أسبوعياً
	return maxi(5, int(pow(maxf(float(p.rating) - 55.0, 1.0), 2.0) / 4.0))

static func wage_bill() -> int:
	var t := 0
	for p in Game.career.squad:
		t += int(p.get("wage", wage_of(p)))
	return t

static func ensure() -> void:
	var c: Dictionary = Game.career
	for p in c.squad:
		if p.has("me"):
			continue
		if not p.has("contract"):
			p.contract = randi_range(1, 4)
			p.wage = wage_of(p)
	if not c.has("wage_cap"):
		c.wage_cap = int(wage_bill() * 1.15) + 40
		if c.role == "manager":
			c.budget = budget_for(int(Game.my_club().str))

## كل حركة في ميزانية المدرب تتسجل
static func money(key: String, amount: int) -> void:
	var c: Dictionary = Game.career
	c.budget += amount
	if not c.has("ledger"):
		c.ledger = {}
	c.ledger[key] = int(c.ledger.get(key, 0)) + amount

static func match_income() -> int:
	var fac := City.levels()
	return maxi(1, roundi(pow(maxf(int(Game.my_club().str) - 60.0, 1.0), 1.6) / 45.0)) + int(fac.stadium) + (int(fac.shop) + 1) / 2

static func expiring() -> Array:
	return Game.career.squad.filter(func(p): return not p.has("me") and not p.get("loan", false) and int(p.get("contract", 2)) <= 1)

static func renew_terms(p: Dictionary) -> Dictionary:
	var wage := int(wage_of(p) * (1.25 if int(p.rating) >= 82 else 1.08))
	return {"wage": wage, "bonus": maxi(1, Game.price(p) / 10)}

## يرجع رسالة اللاعب
static func renew(p: Dictionary, years: int, wage: int) -> String:
	var c: Dictionary = Game.career
	var t := renew_terms(p)
	if wage < t.wage * 0.95:
		c.morale = clampi(c.morale - 2, 10, 100)
		return "%s رفض: عايز على الأقل %d ألف" % [p.name, t.wage]
	if wage_bill() - int(p.wage) + wage > c.wage_cap:
		return "الإدارة: ده يعدي سقف الرواتب (%d ألف)" % c.wage_cap
	if c.budget < t.bonus:
		return "مفيش ميزانية لمنحة التوقيع (%d مليون)" % t.bonus
	money("contracts", -t.bonus)
	p.wage = wage
	p.contract = years + 1
	Game.news("%s يجدد عقده %d سنوات" % [p.name, years])
	Game.save()
	return "%s وقّع التجديد" % p.name

## آخر الموسم: العقود المنتهية بتمشي
static func season_contracts() -> void:
	var c: Dictionary = Game.career
	var keep := []
	for p in c.squad:
		if p.has("me"):
			keep.append(p)
			continue
		p.contract = int(p.get("contract", 2)) - 1
		if p.contract <= 0 and c.role == "manager":
			c.gone.append(p.name)
			Game.news("%s رحل مجاناً بعد انتهاء عقده" % p.name)
		else:
			p.contract = maxi(1, p.contract)
			keep.append(p)
	var strength := int(Game.my_club().str)
	for pos in ["GK", "DF", "MF", "FW", "DF", "MF"]:
		if keep.size() >= 18:
			break
		var y := Game.youth(pos, strength)
		y.rating = mini(90, int(y.rating) + int(City.levels().academy) * 2)
		y.contract = 3
		y.wage = wage_of(y)
		keep.append(y)
	c.squad = keep

# ---------- اجتماع الإدارة ----------
const TOPICS := [
	["هدف الموسم إيه يا كوتش؟", [["البطولة", {"trust": 6, "budget": 10, "pressure": 1}], ["مربع الكبار", {"trust": 2}], ["بناء فريق للمستقبل", {"trust": -3, "morale": 4}]]],
	["الرواتب عالية. هنعمل إيه؟", [["أبيع لاعب احتياطي", {"trust": 5, "budget": 6, "morale": -3}], ["الفريق محتاج كل لاعب", {"trust": -4, "morale": 4}]]],
	["الجماهير عايزة صفقة كبيرة.", [["محتاج ميزانية أكبر", {"budget": 14, "trust": -6}], ["هنطلع ناشئين", {"trust": 4, "fans": -3}], ["هدور على إعارات", {"trust": 2}]]],
	["إيه رأيك في أرضية التدريب والأكاديمية؟", [["نطورها", {"budget": -6, "morale": 8, "trust": 2}], ["مش أولوية", {"budget": 3}]]],
	["لو النتايج وحشت شهر كامل؟", [["أنا المسؤول", {"trust": 7}], ["محتاجين صبر", {"trust": -1, "morale": 3}], ["اللاعيبة لازم تتحاسب", {"morale": -6, "trust": 2}]]]]

# ---------- التدريب الجماعي ----------
const DRILLS := [
	["تدريب بدني", "الفريق يستحمل أكتر", {"morale": -3, "trust": 2}, "pace"],
	["تدريب هجومي", "تسديد وإنهاء", {"trust": 1, "morale": 2}, "shoot"],
	["استحواذ وتمرير", "تمرير أدق", {"trust": 1}, "pass"],
	["راحة وترفيه", "معنويات أعلى", {"morale": 9, "trust": -1}, ""]]

static func train(d: Array) -> String:
	var c: Dictionary = Game.career
	c.acted = Plus.week_key()
	var out := Game.apply(d[2])
	c.morale = mini(100, int(c.morale) + int(City.levels().training))
	if d[3] != "":
		var list: Array = c.squad.filter(func(p): return int(p.age) <= 23)
		if not list.is_empty():
			var p: Dictionary = list[randi() % list.size()]
			if randf() < 0.45:
				p.rating = mini(94, int(p.rating) + 1)
				out += "  •  %s اتطور لـ%d" % [p.name, p.rating]
	Game.save()
	return d[0] + ":  " + out
