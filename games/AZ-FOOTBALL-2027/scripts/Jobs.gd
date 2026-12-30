class_name Jobs
extends RefCounted
## عروض التدريب للمدير الفني

static func make() -> void:
	var c: Dictionary = Game.career
	c.job_offers = []
	if c.role != "manager" or c.trust < 45:
		return
	var mine := int(Game.my_club().str)
	var rec: Array = c.get("record", [0, 0, 0])
	var played: int = maxi(1, int(rec[0]) + int(rec[1]) + int(rec[2]))
	var form: float = (int(rec[0]) * 3 + int(rec[1])) / float(played * 3)
	var top := mine + int(clampf((form - 0.35) * 30.0 + (c.trust - 60) * 0.12 + c.trophies * 3, -3, 14))
	var pool := []
	for li in Game.world.leagues.size():
		for ci in Game.world.leagues[li].clubs.size():
			var st := int(Game.world.leagues[li].clubs[ci].str)
			if st <= top and st >= top - 8 and not (li == int(c.league) and ci == int(c.club)):
				pool.append([li, ci, st])
	pool.shuffle()
	for o in pool.slice(0, 3):
		c.job_offers.append({"league": o[0], "club": o[1], "wage": maxi(8, int(pow(o[2] - 55, 2) / 3.0 * randf_range(0.85, 1.2))),
			"years": randi_range(1, 4), "budget": Boss.budget_for(o[2]),
			"goal": "المنافسة على اللقب" if o[2] >= 80 else ("مركز في النص الأول" if o[2] >= 72 else "البقاء وبناء فريق")})
	if not c.job_offers.is_empty():
		Game.news("وصلك %d عرض لتدريب أندية تانية" % c.job_offers.size())

## اتقلت: عروض من أندية أصغر، ولازم تختار واحد
static func sacked(ui) -> void:
	var c: Dictionary = Game.career
	if c.get("job_offers", []).is_empty():
		var mine := int(Game.my_club().str)
		var pool := []
		for li in Game.world.leagues.size():
			for ci in Game.world.leagues[li].clubs.size():
				var st := int(Game.world.leagues[li].clubs[ci].str)
				if st < mine and st >= mine - 14 and not (li == int(c.league) and ci == int(c.club)):
					pool.append([li, ci, st])
		if pool.is_empty():
			for ci in Game.world.leagues[int(c.league)].clubs.size():
				if ci != int(c.club):
					pool.append([int(c.league), ci, int(Game.world.leagues[int(c.league)].clubs[ci].str)])
		pool.shuffle()
		c.job_offers = []
		for o in pool.slice(0, 3):
			c.job_offers.append({"league": o[0], "club": o[1], "wage": maxi(8, int(pow(o[2] - 55, 2) / 3.0)),
				"years": randi_range(1, 3), "budget": Boss.budget_for(o[2]), "goal": "إعادة بناء الفريق"})
		Game.save()
	ui.screen("تمت إقالتك", "%s أنهى تعاقدك. اختار ناديك الجديد" % Game.my_club().name)
	var g: GridContainer = ui.grid(3)
	for o in c.job_offers:
		var lg: Dictionary = Game.world.leagues[int(o.league)]
		OfferCard.make(ui, g, lg.clubs[int(o.club)], str(lg.name), "عرض مدير فني", "%d ألف أسبوعياً" % o.wage,
			[["مدة العقد", "%d سنوات" % o.years], ["ميزانية الانتقالات", "%d مليون" % o.budget], ["هدف الإدارة", o.goal]],
			"«محتاجين خبرتك»", "اقبل المنصب", func(): accept(ui, o))
	ui.button("القائمة الرئيسية", ui.main_menu)

static func page(ui) -> void:
	var c: Dictionary = Game.career
	ui.screen("عروض التدريب", "ثقة الإدارة الحالية %d من 100" % c.trust, Game.my_club())
	var list: Array = c.get("job_offers", [])
	if list.is_empty():
		ui.text("مفيش عروض دلوقتي. النتايج الكويسة بتجيب العروض في نص الموسم وآخره.", 22, ui.MUTED)
	var g: GridContainer = ui.grid(maxi(1, mini(3, list.size())))
	for o in list:
		var lg: Dictionary = Game.world.leagues[int(o.league)]
		var club: Dictionary = lg.clubs[int(o.club)]
		OfferCard.make(ui, g, club, str(lg.name), "عرض مدير فني", "%d ألف أسبوعياً" % o.wage,
			[["مدة العقد", "%d سنوات" % o.years], ["ميزانية الانتقالات", "%d مليون" % o.budget], ["هدف الإدارة", o.goal]],
			"«مستنيين ردك قبل ما نكلم غيرك»", "اقبل المنصب", func(): accept(ui, o))
	ui.button("رجوع", ui.hub)

static func accept(ui, o: Dictionary) -> void:
	var c: Dictionary = Game.career
	var old: String = Game.my_club().name
	if Game.is_owner() and not Game.is_ceo(): # بيع النادي اللي كان بتاعك بنص تمنه
		c.wallet = float(c.get("wallet", 0.0)) + Game.club_price() / 2.0
		c.erase("owner")
	if Game.is_ceo():
		c.erase("owner")
	c.erase("board_only")
	c.erase("ceo")
	c.erase("sacked")
	c.job_offers = []
	c.erase("fac")
	c.trust = 60
	c.coach_wage = o.wage
	Game.join_club(int(o.league), int(o.club))
	Boss.ensure()
	Plus.ensure()
	Game.news("رسمياً: تعيينك مديراً فنياً لنادي %s" % Game.my_club().name)
	var front := Press.article(2, "رسمياً", "%s يعلن مديره الفني الجديد" % Game.my_club().name,
		"انتقل المدرب من %s بعقد %d سنوات براتب %d ألف أسبوعياً." % [old, o.years, o.wage], Game.my_club())
	front.date = Press.date(c.season, int(c.round))
	front.cat = "offers"
	c.press.push_front(front)
	Game.save()
	ui.hub()
