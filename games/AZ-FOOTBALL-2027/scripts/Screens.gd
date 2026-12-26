class_name Screens
extends RefCounted
## شاشات على طراز ألعاب المدرب: أخبار العالم، البريد، التدريب، مباريات الجولة، قناة الأخبار، الهدية

const MINT := Color("#2ff0a8")
const TEAL := "#2fe0bd"
const GOLD := Color("#ffc857")
const MUTED := Color("#8f9bbd")
const POS_COL := {"GK": Color("#4cd964"), "DF": Color("#ffb020"), "MF": Color("#36c5f0"), "FW": Color("#c06bff")}

static var world_tab := 2
static var mail_filter := ""
static var mail_open := 0
static var squad_tab := 0
static var drill := 0
static var gains := {} # اسم اللاعب -> [زيادة التقييم، الانسجام، اللياقة]
static var round_shown := -1

# ---------- الإطار المشترك ----------
static func _frame(ui, title: String, names := [], active := 0, on_tab := Callable(), back := Callable()) -> VBoxContainer:
	var was: bool = ui.in_career
	ui.in_career = false
	ui.screen("")
	ui.in_career = was
	var head: HBoxContainer = ui.hbox()
	var close: Button = ui.button("✕", back if back.is_valid() else ui.hub, head)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.custom_minimum_size = Vector2(60, 54)
	var t: Label = ui.label(head, title, 28, Color.WHITE, false)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_override("font", load("res://fonts/bold.tres"))
	var gap := Control.new()
	gap.custom_minimum_size.x = 60
	head.add_child(gap)
	if not names.is_empty():
		Tables.tab_bar(ui, ui.box, names, active, on_tab)
	return ui.box

static func _rich(parent: Node, bb: String, size_px := 17, align := "right") -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.text_direction = Control.TEXT_DIRECTION_RTL
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.add_theme_font_size_override("normal_font_size", size_px)
	r.text = "[%s]%s[/%s]" % [align, bb, align]
	parent.add_child(r)
	return r

static func _hl(t: String) -> String:
	return "[color=%s]%s[/color]" % [TEAL, t]

static func _fixed(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c

static func _scroller(parent: Node, h: float, w := 0.0) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(w, h)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	sc.add_child(v)
	return v

# ---------- أخبار العالم ----------
## صفقات وإشاعات جديدة كل جولة بين أندية العالم
static func add_wire() -> void:
	var c: Dictionary = Game.career
	var wire: Array = c.get("wire", [])
	var leagues: Array = Game.world.leagues
	var date := Press.date(int(c.season), int(c.round))
	# أندية كتير في البيانات قايمتها ناقصة، فبناخد الكاملة بس
	var full := []
	var all := []
	for l in leagues:
		for club in l.clubs:
			if club.name != Game.my_club().name:
				all.append(club)
				if club.players.size() >= 11:
					full.append(club)
	for n in 4:
		var from: Dictionary = full.pick_random()
		var to: Dictionary = all.pick_random()
		if from.name == to.name:
			continue
		var p: Dictionary = from.players[randi_range(0, mini(17, from.players.size() - 1))]
		if wire.any(func(x): return x.player == p.name):
			continue
		wire.push_front({"date": date, "kind": ["done", "rumor", "rumor", "rejected"].pick_random(), "player": p.name,
			"from": [from.name, from.color], "to": [to.name, to.color], "fee": maxi(1, roundi(Game.price(p) * randf_range(0.8, 1.3)))})
	c.wire = wire.slice(0, 30)

static func world(ui, tab := -1) -> void:
	if tab >= 0:
		world_tab = tab
	var c: Dictionary = Game.career
	if c.get("wire", []).is_empty():
		add_wire()
		add_wire()
	_frame(ui, "أخبار عالمية", ["انتقالات", "إحصائيات", "أخبار عالمية"], world_tab, func(i): world(ui, i))
	if world_tab == 1:
		var two: HBoxContainer = ui.hbox()
		for t in [["الهدافين", Game.top_scorers(12)], ["صناع الأهداف", Game.top_assists(12)]]:
			var v: VBoxContainer = ui.card(two)
			ui.label(v, t[0], 22, MINT)
			if t[1].is_empty():
				ui.label(v, "لسه مفيش أهداف الموسم ده", 17, MUTED)
			for i in t[1].size():
				var r: Array = t[1][i]
				Tables.table_row(ui, v, [[str(i + 1), 34, MUTED], [r[0], 0], [r[1], 190, MUTED], [str(r[2]), 44, GOLD]], Color(0, 0, 0, 0), Callable(), 40)
		return
	var list: Array = c.wire
	if world_tab == 0:
		list = list.filter(func(x): return x.kind == "done")
		if list.is_empty():
			ui.text("مفيش صفقات مقفولة لسه", 22, MUTED)
	var g: GridContainer = ui.grid(2)
	for item in list.slice(0, 16):
		_transfer_card(ui, g, item)

static func _transfer_card(ui, g: Node, x: Dictionary) -> void:
	var v: VBoxContainer = ui.card(g)
	var head: String = {"done": "انضم %s إلى %s", "rumor": "هل %s على وشك مغادرة %s؟", "rejected": "رفض العرض المقدم لضم %s من %s"}[x.kind]
	var a: String = x.player
	var b: String = x.to[0] if x.kind == "done" else x.from[0]
	_rich(v, "%s\n[color=#8f9bbd]%s[/color]" % [head % [_hl(a), _hl(b)], x.date], 17)
	var row: HBoxContainer = ui.hbox(v)
	var body: String
	match x.kind:
		"done":
			body = "صفقة منتهية: %s يحصل على %s مقابل انتقال %s." % [_hl(x.from[0]), _hl("%d مليون" % x.fee), _hl(x.player)]
		"rumor":
			body = "تقارير: %s مهتم بضم %s بمبلغ قدره %s." % [_hl(x.to[0]), _hl(x.player), _hl("%d مليون" % x.fee)]
		_:
			body = "%s رفض عرض %s وقدره %s." % [_hl(x.from[0]), _hl(x.to[0]), _hl("%d مليون" % x.fee)]
	_rich(row, body, 16).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_fixed(Avatar.make(x.player, x.from[1], 72)))
	row.add_child(_fixed(Crest.make(x.to[0], x.to[1], 54)))
	var badge: Label = ui.label(row, {"done": "‹", "rumor": "؟", "rejected": "✕"}[x.kind], 30, Color("#ff5a6a") if x.kind == "rejected" else MINT, false)
	badge.add_theme_font_override("font", load("res://fonts/bold.tres"))
	row.add_child(_fixed(Crest.make(x.from[0], x.from[1], 54)))

# ---------- صندوق الوارد ----------
static func classify(t: String) -> Array:
	for k in [["عرض", "offers", "عرض جديد"], ["عقد", "contract", "العقود"], ["وقيع", "contract", "العقود"], ["إصاب", "medical", "الجهاز الطبي"],
			["طرد", "discipline", "لجنة الانضباط"], ["إنذار", "discipline", "لجنة الانضباط"], ["جائزة", "award", "جوائز"], ["أبطال", "award", "بطولة"],
			["استدعاء", "award", "المنتخب"], ["الإدارة", "board", "الإدارة"], ["تعاقد", "transfer", "الانتقالات"], ["إعارة", "transfer", "الانتقالات"]]:
		if t.contains(k[0]):
			return [k[1], k[2]]
	return ["club", "أخبار النادي"]

static func mail(t: String) -> void:
	var c: Dictionary = Game.career
	var kind := classify(t)
	var box: Array = c.get("inbox", [])
	box.push_front({"cat": kind[0], "title": kind[1], "body": t, "date": Press.date(int(c.season), int(c.get("round", 0))), "read": false})
	c.inbox = box.slice(0, 40)

static func unread() -> int:
	return Game.career.get("inbox", []).filter(func(m): return not m.read).size()

static func inbox(ui) -> void:
	var c: Dictionary = Game.career
	if not c.has("inbox"):
		c.inbox = []
		for t in c.news.slice(0, 15):
			var kind := classify(t)
			c.inbox.append({"cat": kind[0], "title": kind[1], "body": t, "date": Press.date(int(c.season), 0), "read": true})
	var cats := [["", "الكل"], ["offers", "العروض"], ["contract", "العقود"], ["medical", "الطبي"], ["club", "النادي"]]
	var active := 0
	for i in cats.size():
		if cats[i][0] == mail_filter:
			active = i
	_frame(ui, "صندوق الوارد%s" % ("  (%d جديدة)" % unread() if unread() else ""), cats.map(func(x): return x[1]), active, func(i):
		mail_filter = cats[i][0]
		mail_open = 0
		inbox(ui))
	var list: Array = c.inbox.filter(func(m): return mail_filter == "" or m.cat == mail_filter)
	if list.is_empty():
		ui.text("مفيش رسايل هنا", 24, MUTED)
		return
	mail_open = clampi(mail_open, 0, list.size() - 1)
	var msg: Dictionary = list[mail_open]
	msg.read = true
	var h: float = ui.box.get_viewport_rect().size.y - 170.0
	var split: HBoxContainer = ui.hbox()
	var left := _scroller(split, h)
	var right := _scroller(split, h)
	left.get_parent().size_flags_stretch_ratio = 0.62
	# الرسالة المفتوحة على اليمين
	split.move_child(right.get_parent(), 0)
	var last := ""
	for i in list.size():
		var m: Dictionary = list[i]
		if m.date != last:
			last = m.date
			ui.label(left, last, 15, MUTED)
		var dot := "" if m.read else "● "
		var b: Button = ui.button(dot + m.title + "\n" + str(m.body).left(34), func():
			mail_open = i
			inbox(ui), left)
		b.add_theme_font_size_override("font_size", 16)
		b.clip_text = true
		b.custom_minimum_size.y = 62
		if i == mail_open:
			b.add_theme_stylebox_override("normal", ui._sb(Color("#12304a"), MINT, 5))
	var card: VBoxContainer = ui.card(right)
	ui.label(card, msg.title, 26, MINT)
	ui.label(card, msg.date, 15, MUTED)
	ui.label(card, msg.body, 21)
	if c.role == "player" and msg.cat in ["offers", "contract", "medical"]:
		var p := Game.me()
		var info: VBoxContainer = ui.card(right)
		var row: HBoxContainer = ui.hbox(info)
		row.add_child(_fixed(Avatar.make(p.name, Game.my_club().color, 80)))
		ui.label(row, "%s\n%s  •  %d سنة  •  %s" % [p.name, Game.POS_AR[p.pos], p.age, Game.my_club().name], 19)
		row.add_child(Ring.make(int(p.rating), 70))
		ui.label(info, "القيمة %d مليون  •  الراتب %d ألف  •  العقد %d سنين" % [Game.price(p), p.wage, p.years], 17, GOLD)
	var act: HBoxContainer = ui.hbox(right)
	var trash: Button = ui.button("مسح", func():
		c.inbox.erase(msg)
		Game.save()
		inbox(ui), act)
	trash.size_flags_stretch_ratio = 0.35
	var go := Callable()
	match msg.cat:
		"offers":
			go = func():
				if c.role == "player":
					ui.offers()
				else:
					Jobs.page(ui)
		"contract":
			go = ui.contracts if c.role == "manager" else ui.my_page
		"board":
			go = ui.requests if c.role == "manager" else ui.my_page
		"award":
			go = ui.trophies
		"transfer":
			go = ui.market
		"medical", "discipline":
			go = ui.my_page
	if go.is_valid():
		ui.primary(ui.button("الاستجابة  ›", go, act))
	Game.save()

# ---------- التدريب ----------
static func _condition(p: Dictionary) -> void:
	if not p.has("fit"):
		p.fit = randi_range(86, 96)
		p.chem = randi_range(55, 88)

static func training(ui) -> void:
	var c: Dictionary = Game.career
	_frame(ui, "تدريب", ["الفريق الأول", "الاحتياطي", "الشباب"], squad_tab, func(i):
		squad_tab = i
		training(ui))
	var h: float = ui.box.get_viewport_rect().size.y - 170.0
	var split: HBoxContainer = ui.hbox()
	var side: VBoxContainer = ui.card(split)
	side.get_parent().size_flags_stretch_ratio = 0.38
	var rows := _scroller(split, h)
	ui.label(side, "أقسام التدريب", 21, MINT)
	var facility := int(City.levels().training)
	for i in Boss.DRILLS.size():
		var d: Array = Boss.DRILLS[i]
		var b: Button = ui.button("%s\n%s" % [d[0], d[1]], func():
			drill = i
			training(ui), side)
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_stylebox_override("normal", ui._sb(Color("#12304a") if i == drill else Color("#0b1426"), MINT if i == drill else Color(MINT, 0.3)))
	for level in [3, 5]:
		if facility < level:
			var lock: Button = ui.button("🔒 مستوى المرافق %d" % level, func(): City.open(ui), side)
			lock.add_theme_font_size_override("font_size", 15)
			lock.modulate.a = 0.55
	var done: bool = c.get("acted", "") == Plus.week_key()
	var start: Button = ui.button("اتمرنتوا الأسبوع ده ✓" if done else "بدء التدريب", func():
		_run_drill(ui), side)
	if done:
		start.disabled = true
	else:
		ui.primary(start)
	Tables.table_row(ui, rows, [["المركز", 60, MUTED], ["", 56], ["اللاعب", 0, MUTED], ["التقييم", 90, MUTED], ["الانسجام", 90, MUTED], ["اللياقة", 90, MUTED]], Color(0, 0, 0, 0), Callable(), 36)
	var list: Array
	match squad_tab:
		0:
			list = c.squad.slice(0, 11)
		1:
			list = c.squad.slice(11)
		_:
			list = c.squad.filter(func(p): return int(p.get("age", 30)) <= 21)
	if list.is_empty():
		ui.label(rows, "مفيش لاعيبة في القسم ده", 20, MUTED)
	for p in list:
		_condition(p)
		var g: Array = gains.get(p.name, [0, 0, 0])
		var cells := [[str(p.pos), 60, POS_COL[p.pos]], [Avatar.make(p.name, Game.my_club().color, 46), 56], [str(p.name), 0]]
		for k in [[int(p.rating), g[0]], [int(p.chem), g[1]], [int(p.fit), g[2]]]:
			var cell := HBoxContainer.new()
			cell.add_child(Ring.make(k[0], 46))
			var delta := Label.new()
			delta.text = ("%+d" % k[1]) if k[1] != 0 else ""
			delta.add_theme_font_size_override("font_size", 15)
			delta.add_theme_color_override("font_color", MINT if k[1] > 0 else Color("#ff6f7a"))
			delta.custom_minimum_size.x = 34
			cell.add_child(delta)
			cells.append([cell, 90])
		Tables.table_row(ui, rows, cells, Color(0.04, 0.07, 0.13, 0.9), Callable(), 56)

static func _run_drill(ui) -> void:
	var c: Dictionary = Game.career
	var d: Array = Boss.DRILLS[drill]
	var before := {}
	for p in c.squad:
		_condition(p)
		before[p.name] = [int(p.rating), int(p.chem), int(p.fit)]
	var out := Boss.train(d)
	var rest: bool = d[3] == ""
	for p in c.squad:
		p.fit = clampi(int(p.fit) + (randi_range(4, 8) if rest else -randi_range(1, 4)), 60, 99)
		p.chem = clampi(int(p.chem) + (randi_range(0, 1) if rest else randi_range(1, 3)), 30, 99)
	gains = {}
	for p in c.squad:
		var b: Array = before[p.name]
		gains[p.name] = [int(p.rating) - b[0], int(p.chem) - b[1], int(p.fit) - b[2]]
	Game.save()
	training(ui)
	ui.text(out, 20, GOLD)
	ui.box.move_child(ui.box.get_child(-1), 2)

# ---------- مباريات الجولة ----------
static func fixtures(ui, r := -1) -> void:
	var c: Dictionary = Game.career
	var total: int = c.fixtures.size()
	round_shown = clampi(int(c.round) if r < 0 else r, 0, total - 1)
	_frame(ui, "%s  •  الجولة %d من %d" % [Game.league().name, round_shown + 1, total])
	ui.text(Press.date(int(c.season), round_shown), 17, MUTED)
	var clubs: Array = Game.league().clubs
	for m in c.fixtures[round_shown]:
		var home: Dictionary = clubs[int(m[0])]
		var away: Dictionary = clubs[int(m[1])]
		var mine: bool = int(c.club) in [int(m[0]), int(m[1])]
		var mid := "%02d:00" % (17 + (int(m[0]) + round_shown) % 5)
		if round_shown < int(c.round):
			mid = "انتهت"
			if mine:
				var res: String = c.get("results", {}).get(round_shown, "")
				if res:
					var p := res.split("-")
					mid = res if int(m[0]) != int(c.club) else "%s-%s" % [p[1], p[0]]
		# صاحب الأرض على اليمين
		Tables.table_row(ui, ui.box, [[away.name, 0], [Crest.make(away.name, away.color, 42), 60], [mid, 110, MINT],
			[Crest.make(home.name, home.color, 42), 60], [home.name, 0]], Color(0.1, 0.3, 0.3, 0.9) if mine else Color(0.04, 0.07, 0.13, 0.92), Callable(), 52)
	var nav: HBoxContainer = ui.hbox()
	if round_shown > 0:
		ui.button("الجولة اللي فاتت", func(): fixtures(ui, round_shown - 1), nav)
	if round_shown < total - 1:
		ui.button("الجولة الجاية", func(): fixtures(ui, round_shown + 1), nav)

# ---------- قناة الأخبار ----------
static func channel(ui) -> void:
	_frame(ui, "قناة الأخبار")
	var list: Array = Game.career.press.slice(0, 12)
	if list.is_empty():
		ui.text("مفيش أخبار لسه، العب أول ماتش", 22, MUTED)
	var g: GridContainer = ui.grid(2)
	for i in list.size():
		var a: Dictionary = list[i]
		var v: VBoxContainer = ui.card(g)
		var pic := Control.new()
		pic.custom_minimum_size.y = 130
		pic.clip_contents = true
		v.add_child(pic)
		pic.draw.connect(_poster.bind(pic, Color(a.get("color", "#333366"))))
		if str(a.get("crest", "")) != "":
			var cr := Crest.make(a.crest, a.color, 92)
			pic.add_child(cr)
			cr.set_anchors_preset(Control.PRESET_CENTER)
			cr.position = Vector2(-46, -46)
			pic.resized.connect(func(): cr.position = (pic.size - Vector2(92, 92)) / 2.0)
		ui.label(v, str(a.head), 19)
		var foot: HBoxContainer = ui.hbox(v)
		ui.label(foot, str(a.get("date", "")), 14, MUTED)
		ui.button("اقرأ", func():
			ui.press_cat = ""
			ui.press(i), foot).custom_minimum_size.y = 40

## صورة الخبر: ملعب بإضاءة بلون النادي
static func _poster(c: Control, col: Color) -> void:
	var w := c.size.x
	var h := c.size.y
	c.draw_rect(Rect2(0, 0, w, h), col.darkened(0.6))
	for i in 3:
		var x := w * (0.2 + i * 0.3)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 6, 0), Vector2(x + 6, 0), Vector2(x + 60, h), Vector2(x - 60, h)]), Color(1, 1, 1, 0.07))
		c.draw_circle(Vector2(x, 6), 5, Color(1, 1, 0.92))
	c.draw_rect(Rect2(0, h * 0.72, w, h * 0.28), Color("#17663a"))
	c.draw_arc(Vector2(w / 2.0, h * 0.72), 34, 0, PI, 24, Color(1, 1, 1, 0.6), 2.0)

# ---------- الهدية ----------
static func gift(ui) -> void:
	_frame(ui, "هدية العطلة!", [], 0, Callable(), func(): Dash.rewards(ui))
	var bg: Control = ui.layer.get_child(0)
	var snow := Control.new()
	snow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(snow)
	bg.move_child(snow, 0)
	snow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	snow.draw.connect(_snow.bind(snow))
	var row: HBoxContainer = ui.hbox()
	for i in 3:
		var b: Button = ui.button("", func():
			if not Dash.reward_ready():
				return
			var got := Dash.claim()
			var extra := 1 + randi() % 3
			if Game.career.role == "manager":
				Boss.money("prize", extra)
				got += "  +  %d مليون هدية" % extra
			else:
				Game.me().money += extra * 5
				got += "  +  %d ألف هدية" % (extra * 5)
			Game.save()
			ui.last_note = got
			Dash.rewards(ui), row)
		b.custom_minimum_size.y = 300
		var box := Control.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(box)
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.draw.connect(_box.bind(box, [Color("#2faa3c"), Color("#d93a4a"), Color("#3a6fe0")][i]))
		var tw := box.create_tween().set_loops()
		box.pivot_offset = Vector2(150, 150)
		tw.tween_property(box, "scale", Vector2(1.05, 1.05), 0.6 + i * 0.1)
		tw.tween_property(box, "scale", Vector2.ONE, 0.6)
	ui.text("اختار صندوق عشان تفتح المكافأة!", 24, Color.WHITE)

static func _snow(c: Control) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color("#3f7fb5"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 27
	for i in 90:
		var at := Vector2(rng.randf() * c.size.x, rng.randf() * c.size.y)
		var r := rng.randf_range(3, 14)
		var col := Color(1, 1, 1, rng.randf_range(0.2, 0.7))
		for k in 3:
			var d := Vector2.from_angle(k * PI / 3.0) * r
			c.draw_line(at - d, at + d, col, 2.0, true)

static func _box(c: Control, col: Color) -> void:
	var m := c.size / 2.0
	var s := minf(c.size.x, c.size.y) * 0.5
	c.draw_rect(Rect2(m.x - s * 0.5, m.y - s * 0.2, s, s * 0.75), col)
	c.draw_rect(Rect2(m.x - s * 0.57, m.y - s * 0.38, s * 1.14, s * 0.22), col.lightened(0.15))
	c.draw_rect(Rect2(m.x - s * 0.08, m.y - s * 0.38, s * 0.16, s * 0.93), GOLD)
	for d in [-1.0, 1.0]:
		c.draw_arc(m + Vector2(d * s * 0.16, -s * 0.48), s * 0.14, 0, TAU, 24, GOLD, s * 0.07, true)
