class_name Extras
extends RefCounted
## صفحة «ميزاتي»: مقارنة لاعيبة وفورمة وأرقام وإنجازات وتحدي وتوقع ورقم التيشيرت والاحتفال ونجوم الدوري والتحديث

const CELEBS := [["", "على حسب اللاعب"], ["jump", "نطة"], ["fist", "قبضة"], ["point", "إشارة للجمهور"]]
const TASKS := [["goal", "سجّل في الماتش الجاي"], ["clean", "اطلع بشباك نضيفة"], ["two", "اكسب بفارق هدفين"], ["three", "فريقك يسجل 3 أهداف"]]
const SCORES := [[1, 0], [2, 0], [2, 1], [3, 1], [1, 1], [0, 0], [0, 1], [1, 2]]
const NUMBERS := [7, 8, 9, 10, 11, 14, 17, 19, 21, 23, 30, 99]

static func data() -> Dictionary:
	var c: Dictionary = Game.career
	if not c.has("x"):
		c.x = {"form": [], "played": 0, "wins": 0, "clean": 0, "goals": 0, "run": 0, "best_run": 0, "best_margin": 0, "best_goals": 0, "tasks": 0, "hits": 0, "pred": null, "earned": 0}
	return c.x

static func week() -> String:
	return "%d-%d" % [Game.career.season, Game.career.round]

static func task() -> Array:
	return TASKS[absi(week().hash()) % TASKS.size()]

## مكافأة بالألف: للاعب في فلوسه، وللمدرب في محفظته
static func pay(k: int) -> void:
	data().earned += k
	if Game.career.role == "player":
		Game.me().money += k
	else:
		Game.career.wallet = float(Game.career.get("wallet", 0.0)) + k / 1000.0

## بعد كل ماتش دوري: gf أهداف فريقك و ga أهداف الخصم
static func after(gf: int, ga: int, mine: int) -> void:
	var x := data()
	var res := signi(gf - ga)
	x.played += 1
	x.form.append(res)
	x.form = x.form.slice(-5)
	x.wins += int(res > 0)
	x.clean += int(ga == 0)
	x.goals += mine if Game.career.role == "player" else gf
	x.run = x.run + 1 if res >= 0 else 0
	x.best_run = maxi(x.best_run, x.run)
	x.best_margin = maxi(x.best_margin, gf - ga)
	x.best_goals = maxi(x.best_goals, gf)
	var id: String = task()[0]
	var scored: int = mine if Game.career.role == "player" else gf
	if (id == "goal" and scored > 0) or (id == "clean" and ga == 0) or (id == "two" and gf - ga >= 2) or (id == "three" and gf >= 3):
		x.tasks += 1
		pay(20)
		Game.news("كسبت تحدي الماتش: +20 ألف")
	if x.pred != null:
		if int(x.pred[0]) == gf and int(x.pred[1]) == ga:
			x.hits += 1
			pay(50)
			Game.news("توقعك للنتيجة صح بالظبط: +50 ألف")
		elif signi(int(x.pred[0]) - int(x.pred[1])) == res:
			pay(10)
			Game.news("توقعت مين يكسب صح: +10 ألف")
		x.pred = null

static func achievements() -> Array:
	var x := data()
	return [["أول فوز", x.wins, 1], ["10 انتصارات", x.wins, 10], ["50 انتصار", x.wins, 50], ["5 شباك نضيفة", x.clean, 5],
		["10 أهداف", x.goals, 10], ["50 هدف", x.goals, 50], ["5 ماتشات بدون هزيمة", x.best_run, 5], ["15 ماتش بدون هزيمة", x.best_run, 15],
		["فوز بفارق 4", x.best_margin, 4], ["5 تحديات", x.tasks, 5], ["توقع صح 3 مرات", x.hits, 3], ["100 هدف", x.goals, 100]]

## أفضل 11 في الدوري: 1 حارس و4 دفاع و3 وسط و3 هجوم
static func stars() -> Array:
	var all := []
	for club in Game.league().clubs:
		for p in club.players:
			all.append([p, club.name])
	all.sort_custom(func(a, b): return a[0].rating > b[0].rating)
	var need := {"GK": 1, "DF": 4, "MF": 3, "FW": 3}
	var out := []
	for e in all:
		if need.get(e[0].pos, 0) > 0:
			need[e[0].pos] -= 1
			out.append(e)
	out.sort_custom(func(a, b): return ["GK", "DF", "MF", "FW"].find(a[0].pos) < ["GK", "DF", "MF", "FW"].find(b[0].pos))
	return out

## «فوز 2-1» أوضح من رقمين ممكن يتقرو بالعكس
static func call_it(s: Array) -> String:
	var a := int(s[0])
	var b := int(s[1])
	return "%s %d - %d" % ["فوز" if a > b else ("خسارة" if a < b else "تعادل"), maxi(a, b), mini(a, b)]

static func page(ui) -> void:
	var x := data()
	var player: bool = Game.career.role == "player"
	ui.screen("ميزاتي")
	var again := func():
		Game.save()
		page(ui)
	ui.button("‹ رجوع", ui.hub, ui.box)

	var v: VBoxContainer = ui.card(ui.box)
	ui.label(v, "قارن لاعيبة فريقك", 24, ui.GOLD)
	var squad: Array = Game.career.squad
	var picks := HBoxContainer.new()
	picks.add_theme_constant_override("separation", 10)
	v.add_child(picks)
	var boxes := []
	var out: Label = ui.label(v, "", 20)
	var show_ := func(_i := 0):
		var p: Dictionary = squad[boxes[0].selected]
		var q: Dictionary = squad[boxes[1].selected]
		var lines := ["التقييم: %d مقابل %d" % [p.rating, q.rating], "العمر: %d مقابل %d" % [p.get("age", 20), q.get("age", 20)]]
		for at in Game.ATTRS:
			lines.append("%s: %d مقابل %d" % [at[1], Game.stat(p, at[0]), Game.stat(q, at[0])])
		out.text = "\n".join(lines)
	for k in 2:
		var o := OptionButton.new()
		o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		o.custom_minimum_size.y = 54
		for p in squad:
			o.add_item(str(p.name))
		o.select(mini(k, squad.size() - 1))
		o.item_selected.connect(show_)
		picks.add_child(o)
		boxes.append(o)
	show_.call()

	v = ui.card(ui.box)
	ui.label(v, "تحدي الماتش الجاي (الدوري)", 24, ui.GOLD)
	ui.label(v, "%s — المكافأة 20 ألف | كسبت %d تحدي" % [task()[1], x.tasks], 20)
	ui.label(v, "توقع نتيجة فريقك", 24, ui.GOLD)
	ui.label(v, "توقعك: %s" % ("لسه" if x.pred == null else call_it(x.pred)), 20)
	var g := GridContainer.new()
	g.columns = 4
	v.add_child(g)
	for s in SCORES:
		var b: Button = ui.button(call_it(s), func():
			x.pred = s.duplicate()
			again.call(), g)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	v = ui.card(ui.box)
	ui.label(v, "آخر 5 ماتشات", 24, ui.GOLD)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	for r in x.form:
		var l: Label = ui.label(h, ["خسارة", "تعادل", "فوز"][r + 1], 20, [Color("#ff6b6b"), Color("#c9d2e0"), Color("#2ff0a8")][r + 1], false)
		l.custom_minimum_size.x = 90
	if x.form.is_empty():
		ui.label(v, "العب ماتش دوري وهتظهر هنا", 20)
	ui.label(v, "أرقامك القياسية", 24, ui.GOLD)
	ui.label(v, "ماتشات %d | انتصارات %d | أهداف %d | أطول سلسلة بدون هزيمة %d\nأكبر فارق فوز %d | أكتر أهداف في ماتش %d | كسبت من الصفحة %d ألف" % [x.played, x.wins, x.goals, x.best_run, x.best_margin, x.best_goals, x.earned], 20)

	v = ui.card(ui.box)
	var list := achievements()
	ui.label(v, "الإنجازات (%d من %d)" % [list.filter(func(a): return a[1] >= a[2]).size(), list.size()], 24, ui.GOLD)
	var ag := GridContainer.new()
	ag.columns = 3
	v.add_child(ag)
	for a in list:
		var done: bool = a[1] >= a[2]
		var l: Label = ui.label(ag, "%s%s  %d/%d" % ["★ " if done else "", a[0], mini(a[1], a[2]), a[2]], 18, ui.GOLD if done else Color("#8f9bbd"))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	v = ui.card(ui.box)
	if player:
		ui.label(v, "رقم تيشيرتك: %d" % int(Game.me().get("number", 10)), 24, ui.GOLD)
		var ng := GridContainer.new()
		ng.columns = 6
		v.add_child(ng)
		for n in NUMBERS:
			var b: Button = ui.button(str(n), func():
				Game.me().number = n
				for p in Game.career.squad:
					if p.has("me"):
						p.number = n
				again.call(), ng)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var now: String = str(Game.settings.get("celeb", ""))
	var at := 0
	for i in CELEBS.size():
		if CELEBS[i][0] == now:
			at = i
	ui.button("احتفال فريقك بالهدف: %s (دوس للتغيير)" % CELEBS[at][1], func():
		Game.settings.celeb = CELEBS[(at + 1) % CELEBS.size()][0]
		Game.save_settings()
		again.call(), v)

	v = ui.card(ui.box)
	ui.label(v, "تشكيلة نجوم الدوري", 24, ui.GOLD)
	for e in stars():
		ui.label(v, "%s  %s — %s (%d)" % [Game.POS_AR.get(e[0].pos, e[0].pos), e[0].name, e[1], int(e[0].rating)], 18)

	v = ui.card(ui.box)
	ui.label(v, "نسختك %s" % ProjectSettings.get_setting("application/config/version"), 20)
	var status: Label = ui.label(v, "", 20, ui.GOLD)
	ui.button("دوّر على تحديث", func():
		status.text = "بدوّر..."
		Update.check(ui, status), v)
