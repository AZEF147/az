class_name Press
extends RefCounted
## الصحافة الرياضية: صحف خاصة باللعبة وعناوينها مبنية على ما حدث فعلاً في موسمك

const PAPERS := [
	{"name": "كورة اليوم", "color": "#c1121f", "motto": "يومية رياضية"},
	{"name": "الملعب", "color": "#0f7a4a", "motto": "كل ما يدور داخل الخطوط"},
	{"name": "AZ SPORT", "color": "#111111", "motto": "صحيفة AZ الرياضية"},
	{"name": "La Pelota", "color": "#c27803", "motto": "من قلب أوروبا"},
	{"name": "The Pitch Times", "color": "#14356b", "motto": "الطبعة الدولية"}]
const MONTHS := ["يناير", "فبراير", "مارس", "أبريل", "مايو", "يونيو", "يوليو", "أغسطس", "سبتمبر", "أكتوبر", "نوفمبر", "ديسمبر"]

## كل جولة أسبوع، والموسم يبدأ منتصف أغسطس
static func date(season: int, round_i: int) -> String:
	var start := Time.get_unix_time_from_datetime_dict({"year": 2026 + season - 1, "month": 8, "day": 15, "hour": 12})
	var d := Time.get_datetime_dict_from_unix_time(int(start) + round_i * 7 * 86400)
	return "%d %s %d" % [d.day, MONTHS[d.month - 1], d.year]

static func article(paper: int, tag: String, head: String, body: String, club := {}) -> Dictionary:
	return {"paper": paper, "tag": tag, "head": head, "body": body,
		"crest": club.get("name", ""), "color": club.get("color", "#333333")}

static func pick(a: Array) -> String:
	return a[randi() % a.size()]

## results: [[home, away, hg, ag], ...]
static func round_news(results: Array, mine: Array, my_goals: int, minutes: int, stats := []) -> Array:
	var c: Dictionary = Game.career
	var clubs: Array = Game.league().clubs
	var my_club: Dictionary = Game.my_club()
	var out := []
	# مباراة فريقي
	var home: bool = mine[0] == int(c.club)
	var gf: int = mine[2] if home else mine[3]
	var ga: int = mine[3] if home else mine[2]
	var opp: Dictionary = clubs[mine[1] if home else mine[0]]
	var head: String
	if gf - ga >= 3:
		head = pick(["%s يكتسح %s برباعية الأداء والنتيجة", "عرض مرعب.. %s يدمّر %s"]) % [my_club.name, opp.name]
	elif gf > ga:
		head = pick(["%s يخطف الفوز من %s", "ثلاث نقاط غالية لـ%s أمام %s", "%s يواصل الزحف ويهزم %s"]) % [my_club.name, opp.name]
	elif gf == ga:
		head = pick(["تعادل مثير بين %s و%s", "%s يتعثر أمام %s"]) % [my_club.name, opp.name]
	else:
		head = pick(["صدمة! %s يسقط أمام %s", "ليلة للنسيان.. %s ينهزم من %s"]) % [my_club.name, opp.name]
	out.append(article(0, "تقرير المباراة", head, "صافرة النهاية: %s سجل %d، و%s سجل %d. المركز الحالي %d برصيد %d نقطة بعد %d مباريات." % [
		my_club.name, gf, opp.name, ga, Game.standings().find(int(c.club)) + 1, c.table[int(c.club)].pts, c.table[int(c.club)].p], my_club))
	out[0].cat = "match"
	out.append_array(opinions(gf, ga, opp.name, my_club, stats))
	if c.role == "manager" and not c.get("job_offers", []).is_empty() and int(c.round) + 1 == c.fixtures.size() / 2:
		var j := article(0, "عروض", "أندية بتفكر في التعاقد مع مدرب %s" % my_club.name, "وصل %d عرض تدريب، تقدر تشوفها من صفحة النادي." % c.job_offers.size(), my_club)
		j.cat = "offers"
		out.append(j)
	# لاعبي
	if c.role == "player":
		var m: Dictionary = Game.me()
		if my_goals >= 3:
			out.append(article(2, "نجم الجولة", "هاتريك تاريخي! %s يشعل المدرجات" % m.name, "%s (%d سنة) سجل %d أهداف ليرفع رصيده إلى %d هدفاً." % [m.name, m.age, my_goals, m.goals], my_club))
		elif my_goals > 0:
			out.append(article(2, "نجم الجولة", pick(["%s يسجل ويؤكد موهبته", "%s.. اسم جديد على لوحة الهدافين"]) % m.name, "الهدف رقم %d في مسيرة %s، وهذه المرة بقميص %s." % [m.goals, m.name, my_club.name], my_club))
		elif minutes == 0:
			out.append(article(1, "كواليس", "%s خارج المباراة.. ماذا يحدث؟" % m.name, "لم يشارك اللاعب في مباراة %s، وثقة الجهاز الفني عند %d من 100." % [my_club.name, c.trust], my_club))
		elif minutes < 45:
			out.append(article(1, "كواليس", "%s يبحث عن مكانه الأساسي" % m.name, "دخل بديلاً وشارك %d دقيقة. متوسط تقييمه %.1f." % [minutes, Game.form()], my_club))
		if c.injury > 0:
			out.append(article(0, "طبي", "ضربة لـ%s: إصابة %s" % [my_club.name, m.name], "يغيب اللاعب %d مباريات حسب التشخيص." % c.injury, my_club))
	# أكبر نتيجة في باقي الدوري
	var best := []
	for r in results:
		if r[0] != mine[0] and (best.is_empty() or absi(r[2] - r[3]) > absi(best[2] - best[3])):
			best = r
	if not best.is_empty() and best[2] != best[3]:
		var w: Dictionary = clubs[best[0] if best[2] > best[3] else best[1]]
		var l: Dictionary = clubs[best[1] if best[2] > best[3] else best[0]]
		out.append(article(4, Game.league().name, "%s يتغلب على %s %d - %d" % [w.name, l.name, maxi(best[2], best[3]), mini(best[2], best[3])], "أبرز نتائج الجولة %d." % (int(c.round) + 1), w))
	# سباق الصدارة
	var t: Array = Game.standings()
	var lead: Dictionary = clubs[t[0]]
	var gap: int = c.table[t[0]].pts - c.table[t[1]].pts
	out.append(article(3, "سباق اللقب", ("%s ينفرد بالصدارة بفارق %d" % [lead.name, gap]) if gap > 0 else ("صراع ناري على القمة بين %s و%s" % [lead.name, clubs[t[1]].name]),
		"المتصدر: %s (%d نقطة) • الوصيف: %s (%d نقطة)." % [lead.name, c.table[t[0]].pts, clubs[t[1]].name, c.table[t[1]].pts], lead))
	var sc: Array = Game.top_scorers(1)
	if not sc.is_empty():
		out.append(article(1, "الهدافون", "%s يتصدر هدافي %s" % [sc[0][0], Game.league().name], "برصيد %d أهداف مع %s." % [sc[0][2], sc[0][1]]))
	# سوق الانتقالات
	var half: int = c.fixtures.size() / 2
	if int(c.round) + 1 == half:
		out.append(article(4, "الميركاتو", "سوق الانتقالات الشتوي يفتح أبوابه", "الأندية تبحث عن تدعيمات للنصف الثاني من الموسم."))
		out[-1].cat = "offers"
	if c.role == "player" and c.offers.size() > 0 and int(c.round) + 1 == half:
		out.append(article(0, "الميركاتو", "عيون الأندية على %s" % Game.me().name, "علمت «كورة اليوم» بوصول %d عرض للاعب عبر وكيله." % c.offers.size(), my_club))
		out[-1].cat = "offers"
	return out

## رادار الماتش من الإحصائيات (فريقي قدام الخصم)، أو رادار اللاعب لو الماتش اتحاكى
static func radar_of(stats: Array) -> Dictionary:
	if stats.size() == 2:
		var names := ["استحواذ", "تسديد", "على المرمى", "تمرير", "ركنيات", "انضباط"]
		var out := [[], []]
		for i in 6:
			var x := float(stats[0][i])
			var y := float(stats[1][i])
			if i == 5: # أخطاء أقل = انضباط أعلى
				x = 1.0 / (1.0 + x)
				y = 1.0 / (1.0 + y)
			var top := maxf(maxf(x, y), 0.001)
			out[0].append(x / top)
			out[1].append(y / top)
		return {"labels": names, "a": out[0], "b": out[1]}
	if Game.career.role != "player":
		return {}
	var m: Dictionary = Game.me()
	return {"labels": ["السرعة", "التسديد", "التمرير", "المراوغة", "التقييم"],
		"a": [m.pace / 99.0, m.shoot / 99.0, m["pass"] / 99.0, m.dribble / 99.0, m.rating / 99.0]}

## آراء الصحف والجماهير بعد الماتش حسب النتيجة
static func opinions(gf: int, ga: int, opp: String, club: Dictionary, stats: Array) -> Array:
	var res := signi(gf - ga)
	var lines: Array = {
		1: [["الفوز مستحق", "أداء ناضج وقراءة كويسة للماتش. %s ماعرفش يجاري الإيقاع."], ["ثلاث نقاط وكلام", "الفريق كسب %s، بس الدفاع لسه محتاج شغل قبل الماتشات الكبيرة."]],
		0: [["نقطة ولا خسارة نقطتين؟", "الفرص كانت موجودة قدام %s والمشكلة في اللمسة الأخيرة."], ["تعادل عادل", "ماتش متقفل مع %s، وكل مدرب خرج بحاجة يشتغل عليها."]],
		-1: [["أسئلة كتير بعد الخسارة", "%s استغل المساحات، ورد الفعل جه متأخر."], ["إنذار بدري", "الهزيمة من %s لازم تفتح ملف التشكيلة والخطة."]]}[res]
	var out := []
	var papers := [0, 1, 4]
	papers.shuffle()
	for i in 2:
		var score: int = clampi(6 + res * 2 + randi_range(-1, 1), 3, 10)
		var a := article(papers[i], "رأي الصحيفة", lines[i][0], (lines[i][1] % opp) + "\n\nتقييم الصحيفة للفريق: %d / 10" % score, club)
		a.cat = "opinion"
		out.append(a)
	var fans: Array = {1: ["«ده الفريق اللي عايزين نشوفه!»", "«مبروك.. كملوا كده»"], 0: ["«كان ممكن أحسن من كده»", "«نقطة مش وحشة بس عايزين أكتر»"], -1: ["«مش مقبول الأداء ده»", "«لسه الموسم طويل، ارجعوا أقوى»"]}[res]
	var f := article(3, "صوت الجماهير", "المدرجات بتتكلم بعد ماتش %s" % opp, "%s\n%s" % [fans[0], fans[1]], club)
	f.cat = "opinion"
	out.append(f)
	var radar := radar_of(stats)
	if not radar.is_empty():
		var r := article(2, "رادار المباراة" if stats.size() == 2 else "رادار اللاعب", "الأرقام بتقول إيه؟",
			("الأخضر %s والأحمر %s" % [club.name, opp]) if stats.size() == 2 else "مستواك الحالي في خمس محاور.", club)
		r.radar = radar
		r.cat = "match"
		out.append(r)
	return out
