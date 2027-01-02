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
		["10 أهداف", x.goals, 10], ["50 هدف", x.goals, 50], ["5 بدون هزيمة", x.best_run, 5], ["15 بدون هزيمة", x.best_run, 15],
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

## كارت ملوّن بعنوان وأيقونة
static func section(ui, title: String, icon: String, col: Color) -> VBoxContainer:
	var v: VBoxContainer = ui.card(ui.box)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#0b1122").lerp(col, 0.13)
	sb.set_corner_radius_all(18)
	sb.set_border_width_all(2)
	sb.border_width_top = 6
	sb.border_color = col
	sb.shadow_color = Color(col, 0.22)
	sb.shadow_size = 8
	sb.set_content_margin_all(16)
	v.get_parent().add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	ui.label(h, title, 26, col.lightened(0.25), false)
	h.add_child(Icon.make(icon, col, 36))
	return v

## زرار بلون
static func tint(b: Button, col: Color, on := false) -> void:
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col if on else Color(col, 0.22 if st == "normal" else 0.4)
		sb.set_corner_radius_all(12)
		sb.set_border_width_all(2)
		sb.border_width_bottom = 5
		sb.border_color = Color.WHITE if on else col
		b.add_theme_stylebox_override(st, sb)
	if on:
		for k in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(k, Color("#10131f"))

static func grid(parent: Node, cols: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	parent.add_child(g)
	return g

static func page(ui) -> void:
	var x := data()
	var player: bool = Game.career.role == "player"
	var club: Dictionary = Game.my_club()
	ui.screen("ميزاتي")
	var again := func():
		Game.save()
		var at: int = (ui.box.get_meta("scroll") as ScrollContainer).scroll_vertical
		page(ui)
		_scroll(ui, at)
	var n: Node = ui.box
	while n and not n is ScrollContainer:
		n = n.get_parent()
	ui.box.set_meta("scroll", n)
	ui.button("‹ رجوع", ui.hub, ui.box)

	# مقارنة بكارتين وأشرطة
	var v := section(ui, "قارن لاعيبة فريقك", "team", Color("#3d9bff"))
	var squad: Array = Game.career.squad
	var picks := HBoxContainer.new()
	picks.add_theme_constant_override("separation", 10)
	v.add_child(picks)
	var stage := HBoxContainer.new()
	stage.add_theme_constant_override("separation", 14)
	v.add_child(stage)
	var boxes := []
	var show_ := func(_i := 0):
		for old in stage.get_children():
			stage.remove_child(old)
			old.queue_free()
		var p: Dictionary = squad[boxes[0].selected]
		var q: Dictionary = squad[boxes[1].selected]
		var rows := [["التقييم", p.rating, q.rating], ["العمر", p.get("age", 20), q.get("age", 20)]]
		for at in Game.ATTRS:
			rows.append([at[1], Game.stat(p, at[0]), Game.stat(q, at[0])])
		stage.add_child(StarCard.make(p, club, p.has("me")))
		stage.add_child(Art.make("bars", rows, Vector2(300, 340)))
		stage.add_child(StarCard.make(q, club, q.has("me")))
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

	v = section(ui, "تحدي الماتش الجاي", "bolt", Color("#ff8a3d"))
	ui.label(v, task()[1], 30)
	ui.label(v, "المكافأة 20 ألف  •  كسبت %d تحدي" % x.tasks, 18, Color("#ffd3ae"))

	v = section(ui, "توقع نتيجة فريقك", "search", Color("#b06cff"))
	ui.label(v, "توقعك: %s" % ("لسه" if x.pred == null else call_it(x.pred)), 22)
	var g := grid(v, 4)
	for s in SCORES:
		var b: Button = ui.button(call_it(s), func():
			x.pred = s.duplicate()
			again.call(), g)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var chosen: bool = x.pred != null and int(x.pred[0]) == s[0] and int(x.pred[1]) == s[1]
		tint(b, Art.COL[signi(s[0] - s[1]) + 1], chosen)

	v = section(ui, "الفورمة والأرقام القياسية", "chart", Color("#2ff0a8"))
	v.add_child(Art.make("form", x.form, Vector2(420, 72)))
	var tiles := grid(v, 4)
	for t in [["ماتشات", x.played, "#3d9bff"], ["انتصارات", x.wins, "#2ff0a8"], ["أهداف", x.goals, "#ff8a3d"], ["بدون هزيمة", x.best_run, "#b06cff"],
			["أكبر فارق", x.best_margin, "#ff5d6c"], ["أكتر أهداف في ماتش", x.best_goals, "#ffc857"], ["شباك نضيفة", x.clean, "#52c7ff"], ["مكافآت (ألف)", x.earned, "#7ee06a"]]:
		var tile := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(Color(t[2]), 0.18)
		sb.set_corner_radius_all(14)
		sb.border_width_bottom = 5
		sb.border_color = Color(t[2])
		sb.set_content_margin_all(8)
		tile.add_theme_stylebox_override("panel", sb)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tiles.add_child(tile)
		var tv := VBoxContainer.new()
		tile.add_child(tv)
		ui.label(tv, str(t[1]), 38, Color(t[2]))
		ui.label(tv, t[0], 16)

	var list := achievements()
	v = section(ui, "الإنجازات  %d / %d" % [list.filter(func(a): return a[1] >= a[2]).size(), list.size()], "trophy", Color("#ffc857"))
	var ag := grid(v, 6)
	for a in list:
		ag.add_child(Art.make("medal", a, Vector2(150, 132)))

	v = section(ui, "تيشيرتك واحتفالك", "shirt", Color("#ff5d8f"))
	if player:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		v.add_child(h)
		var shirt := Art.make("shirt", [Color(str(club.color)), PreMatch.surname(str(Game.me().name)), int(Game.me().get("number", 10))], Vector2(220, 170))
		shirt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		h.add_child(shirt)
		var ng := grid(h, 4)
		ng.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for num in NUMBERS:
			var b: Button = ui.button(str(num), func():
				Game.me().number = num
				for p in Game.career.squad:
					if p.has("me"):
						p.number = num
				again.call(), ng)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tint(b, Color("#ff5d8f"), int(Game.me().get("number", 10)) == num)
	var cg := grid(v, 4)
	for c in CELEBS:
		var b: Button = ui.button(c[1], func():
			Game.settings.celeb = c[0]
			Game.save_settings()
			again.call(), cg)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tint(b, Color("#3d9bff"), str(Game.settings.get("celeb", "")) == c[0])

	v = section(ui, "تشكيلة نجوم الدوري", "stadium", Color("#7ee06a"))
	var colours := {}
	for cl in Game.league().clubs:
		colours[cl.name] = cl.color
	var eleven := stars().map(func(e): return [e[0], e[1], colours[e[1]]])
	v.add_child(Art.make("pitch", eleven, Vector2(700, 520)))

	v = section(ui, "التحديث — نسختك %s" % ProjectSettings.get_setting("application/config/version"), "gear", Color("#8f9bbd"))
	var status: Label = ui.label(v, "", 20, ui.GOLD)
	tint(ui.button("دوّر على تحديث", func():
		status.text = "بدوّر..."
		Update.check(ui, status), v), Color("#8f9bbd"))

static func _scroll(ui, at: int) -> void:
	await ui.get_tree().process_frame
	var sc = ui.box.get_meta("scroll")
	if is_instance_valid(sc):
		sc.scroll_vertical = at
