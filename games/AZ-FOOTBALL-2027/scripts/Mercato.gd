class_name Mercato
extends RefCounted
## الميركاتو: فترات قيد، مفاوضات مع النادي ثم مع اللاعب، كشف طبي، وعروض جاية على لاعيبتك

const LEN := 4 # الفترة مفتوحة كام جولة

static func window() -> Dictionary:
	var c: Dictionary = Game.career
	var r := int(c.round)
	var half: int = c.fixtures.size() / 2
	if r < LEN:
		return {"open": true, "name": "الميركاتو الصيفي", "left": LEN - r, "key": "%d-s" % c.season}
	if r >= half and r < half + LEN:
		return {"open": true, "name": "الميركاتو الشتوي", "left": half + LEN - r, "key": "%d-w" % c.season}
	return {"open": false, "name": "الميركاتو مقفول", "left": half - r if r < half else c.fixtures.size() - r, "key": ""}

static func status_line() -> String:
	var w := window()
	if w.open:
		return "%s مفتوح — يقفل بعد %d جولة" % [w.name, w.left]
	return "الميركاتو مقفول — يفتح بعد %d جولة (الأحرار تقدر تضمهم أي وقت)" % w.left

## ترتيب اللاعب جوه ناديه (0 = نجم الفريق)
static func _rank(p: Dictionary) -> int:
	var better := 0
	for q in Game.world.leagues[p.li].clubs[p.ci].players:
		if int(q.rating) > int(p.rating):
			better += 1
	return better

## سعر النادي: النجم والموهبة أغلى، والكبير في السن أرخص
static func asking(p: Dictionary, loan: bool) -> int:
	var v := float(Plus.fee(p, loan))
	if p.status != "free":
		var rank := _rank(p)
		v *= 1.5 if rank < 3 else (1.25 if rank < 9 else 1.0)
		if int(p.age) <= 21:
			v *= 1.2
		elif int(p.age) >= 32:
			v *= 0.85
	return maxi(1, roundi(v))

static func walked(name: String) -> bool:
	var c: Dictionary = Game.career
	return c.get("walked", {}).get(name, "") == "%d-%d" % [c.season, int(c.round)]

static func _walk(name: String) -> void:
	var c: Dictionary = Game.career
	if not c.has("walked"):
		c.walked = {}
	c.walked[name] = "%d-%d" % [c.season, int(c.round)]
	Game.save()

static func start(ui: Node, p: Dictionary, loan: bool) -> void:
	if walked(p.name):
		ui.last_note = "%s قفل باب الكلام دلوقتي. جرّب بعد الماتش الجاي." % p.name
		ui.market()
		return
	var t := {"p": p, "loan": loan, "stage": "club", "patience": 3, "msg": "", "starter": false}
	t.ask = asking(p, loan)
	t.offer = maxi(1, roundi(t.ask * 0.8))
	t.wage_ask = roundi(Boss.wage_of(p) * randf_range(1.05, 1.3))
	t.wage = Boss.wage_of(p)
	if p.status == "free":
		t.stage = "player"
	_page(ui, t)

## نفس قاعدة الرد للنادي وللاعب: موافقة، أو طلب مضاد، أو رفض
static func _answer(t: Dictionary, offer: int, ask: String) -> bool:
	if offer >= int(t[ask]):
		return true
	if offer >= int(t[ask]) * 0.85:
		t[ask] = maxi(offer + 1, roundi((offer + int(t[ask])) / 2.0))
		t.patience -= 1
		t.msg = "قرّبنا... آخر كلام عندنا %d" % t[ask]
	else:
		t.patience -= 2
		t.msg = "العرض ده قليل جداً"
	return false

static func _page(ui: Node, t: Dictionary) -> void:
	var p: Dictionary = t.p
	var c: Dictionary = Game.career
	ui.screen("مفاوضات: %s" % p.name, "الميزانية %d مليون • الرواتب %d من %d ألف" % [c.budget, Boss.wage_bill(), c.wage_cap], Game.my_club())
	ui.rail("transfers", "market")
	var v: VBoxContainer = ui.card(ui.box)
	var row: HBoxContainer = ui.hbox(v)
	row.add_child(Avatar.make(p.name, p.color, 96))
	ui.label(row, "%s\n%s • %d سنة • تقييم %d\n%s" % [p.name, Game.POS_AR[p.pos], p.age, p.rating, p.club], 21)
	if t.stage == "done":
		ui.label(v, "✔ %s" % t.msg, 30, ui.ACCENT)
		ui.primary(ui.button("رجوع للسوق", ui.market, v))
		return
	if t.patience <= 0:
		_walk(p.name)
		ui.label(v, "%s وقف المفاوضات." % (p.club if t.stage == "club" else p.name), 28, ui.GOLD)
		ui.button("رجوع للسوق", ui.market, v)
		return
	var club_talk: bool = t.stage == "club"
	var key := "offer" if club_talk else "wage"
	var unit := "مليون" if club_talk else "ألف أسبوعياً"
	ui.label(v, "١. الاتفاق مع %s" % p.club if club_talk else "٢. الاتفاق مع اللاعب ووكيله", 24, ui.CYAN)
	ui.label(v, "%s: %d %s" % ["النادي طالب" if club_talk else "اللاعب طالب", t.ask if club_talk else t.wage_ask, unit], 22, ui.MUTED)
	if t.msg != "":
		ui.label(v, t.msg, 21, ui.GOLD)
	ui.label(v, "صبرهم: %s" % "●".repeat(t.patience), 18, ui.MUTED)
	var step := maxi(1, int(t.ask if club_talk else t.wage_ask) / 20)
	var line: HBoxContainer = ui.hbox(v)
	for d in [-step * 4, -step]:
		ui.button(str(d), func():
			t[key] = maxi(1, int(t[key]) + d)
			_page(ui, t), line)
	ui.label(line, "عرضك: %d %s" % [t[key], unit], 28, ui.ACCENT, false)
	for d in [step, step * 4]:
		ui.button("+%d" % d, func():
			t[key] = int(t[key]) + d
			_page(ui, t), line)
	if not club_talk and not t.loan:
		ui.button("وعد بمكان أساسي: %s" % ("أيوه (طلبه يقل ١٠٪)" if t.starter else "لأ"), func():
			t.starter = not t.starter
			t.wage_ask = roundi(t.wage_ask * (0.9 if t.starter else 1.0 / 0.9))
			_page(ui, t), v)
	var act: HBoxContainer = ui.hbox(v)
	ui.primary(ui.button("قدّم العرض", func(): _submit(ui, t), act))
	ui.button("انسحب", func():
		if t.patience < 3: # الانسحاب وسط الشد ما بيرجّعش الصبر من الأول
			_walk(p.name)
		ui.market(), act)

static func _submit(ui: Node, t: Dictionary) -> void:
	var p: Dictionary = t.p
	var c: Dictionary = Game.career
	if t.stage == "club":
		if t.offer > c.budget:
			t.msg = "الميزانية ما تكفيش العرض ده"
		elif _answer(t, t.offer, "ask"):
			t.stage = "player"
			t.patience = 3
			t.msg = "%s وافق على %d مليون. دلوقتي دور اللاعب." % [p.club, t.offer]
	elif Boss.wage_bill() + t.wage > c.wage_cap:
		t.msg = "الإدارة: الراتب ده يعدي سقف الرواتب"
	elif _answer(t, t.wage, "wage_ask"):
		var cost: int = Plus.fee(p, false) if p.status == "free" else t.offer
		if p.status != "free" and randf() < 0.04:
			t.stage = "done"
			t.msg = "الصفقة وقعت: اللاعب فشل في الكشف الطبي"
			_walk(p.name)
		else:
			var before: int = c.squad.size()
			var line := Plus.sign_player(p, t.loan, 1.0, cost, t.wage, t.starter)
			if c.squad.size() > before:
				t.stage = "done"
				t.msg = "%s بعد ما عدّى الكشف الطبي" % line
			else:
				t.msg = line
	_page(ui, t)

# ---------- عروض على لاعيبتك ----------
## بعد كل جولة: ممكن نادي يطلب لاعب من عندك طول ما الميركاتو مفتوح
static func tick() -> void:
	var c: Dictionary = Game.career
	if not window().open:
		c.bids = []
		return
	var bids: Array = c.get("bids", [])
	if bids.size() >= 3 or randf() > 0.45 or c.squad.size() <= 16:
		return
	var names := bids.map(func(b): return b.name)
	var list: Array = c.squad.filter(func(p): return not p.has("me") and not p.get("loan", false) and not p.name in names)
	if list.is_empty():
		return
	list.sort_custom(func(a, b): return a.rating > b.rating)
	var p: Dictionary = list[randi() % mini(8, list.size())] # العيون على الأحسن
	var mine := int(Game.my_club().str)
	var buyers := []
	for li in Game.world.leagues.size():
		for club in Game.world.leagues[li].clubs:
			if int(club.str) >= mine - 4 and club.name != Game.my_club().name:
				buyers.append(club.name)
	if buyers.is_empty():
		return
	var bid := {"name": p.name, "club": buyers[randi() % buyers.size()], "fee": maxi(1, roundi(Game.price(p) * randf_range(0.8, 1.3)))}
	bids.append(bid)
	c.bids = bids
	Game.news("عرض من %s لضم %s مقابل %d مليون" % [bid.club, bid.name, bid.fee])

## answer: sell / raise / refuse
static func reply(bid: Dictionary, answer: String) -> String:
	var c: Dictionary = Game.career
	var i := -1
	for n in c.squad.size():
		if c.squad[n].name == bid.name:
			i = n
	if i < 0:
		c.bids.erase(bid)
		return "%s مبقاش في القائمة" % bid.name
	if answer == "sell":
		var line := Plus.release(i, false, bid.fee)
		if not c.squad.any(func(p): return p.name == bid.name):
			c.bids.erase(bid)
		Game.save()
		return line
	if answer == "raise":
		if bid.get("raised", false) or randf() < 0.45:
			c.bids.erase(bid)
			Game.save()
			return "%s سحب العرض" % bid.club
		bid.raised = true
		bid.fee = roundi(bid.fee * 1.25) + 1
		Game.save()
		return "%s رفع العرض لـ %d مليون" % [bid.club, bid.fee]
	c.bids.erase(bid)
	c.morale = maxi(0, int(c.morale) - 2)
	Game.save()
	return "رفضت عرض %s. %s مكمّل معانا." % [bid.club, bid.name]

# ---------- المفضلة ----------
static func starred(name: String) -> bool:
	return name in Game.career.get("shortlist", [])

static func star(name: String) -> void:
	var list: Array = Game.career.get("shortlist", [])
	if name in list:
		list.erase(name)
	else:
		list.append(name)
	Game.career.shortlist = list
	Game.save()
