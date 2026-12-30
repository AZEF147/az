class_name Dash
extends RefCounted
## اللوحة الرئيسية للمسيرة والمكافآت اليومية

const MINT := Color("#2ff0a8")
const GOLD := Color("#ffc857")
const MUTED := Color("#8f9bbd")

## المباراة الجاية: {pair, kind, title}
static func fixture() -> Dictionary:
	var c: Dictionary = Game.career
	var mine: Dictionary = Game.my_club()
	var clubs: Array = Game.league().clubs
	if Game.season_over():
		return {}
	if Game.pre_due():
		return {"kind": "pre", "pair": [mine, Game.pre_opponent()], "title": Game.pre_title()}
	if Game.cup_due():
		return {"kind": "cup", "pair": [mine, clubs[Game.cup_opponent()]], "title": Game.cup_name()}
	if Game.ucl_due():
		var o: Array = Game.ucl_opponent()
		return {"kind": "ucl", "pair": [mine, Game.world.leagues[o[0]].clubs[o[1]]], "title": "دوري الأبطال — " + ["دور الـ16", "ربع النهائي", "نصف النهائي", "النهائي"][int(c.ucl.stage)]}
	var m: Array = Game.my_match()
	return {"kind": "league", "pair": [clubs[m[0]], clubs[m[1]]], "title": "الجولة %d من %d" % [c.round + 1, c.fixtures.size()]}

static func can_play() -> bool:
	return Game.career.role != "player" or Game.selection() != "out"

static func play(ui: Node, watch := false) -> void:
	var f := fixture()
	if f.is_empty():
		return
	ui.watch = watch or Game.is_board()
	var go: Callable = ui.play_pre if f.kind == "pre" else ui.play_ucl if f.kind == "ucl" else (ui.play_cup if f.kind == "cup" else ui.play_career)
	go.call()

static func simulate(ui: Node) -> void:
	var c: Dictionary = Game.career
	var f := fixture()
	if f.is_empty():
		return
	if f.kind == "league":
		ui.sim_round()
		return
	var sc := Game.sim_score(Game.team_rating(c.squad), int(f.pair[1].str))
	if f.kind == "pre":
		Game.pre_result(sc[0], sc[1])
	elif f.kind == "ucl":
		Game.ucl_result(sc[0], sc[1])
	else:
		Game.cup_result(sc[0], sc[1])
	ui.hub()

## زرار «استمرار» فوق
static func advance(ui: Node) -> void:
	if Game.season_over():
		if Game.career.role == "player":
			ui.season_report()
		else:
			Game.next_season()
			ui.hub()
	elif can_play():
		play(ui)
	else:
		simulate(ui)

## مربع قابل للضغط بعنوان
static func tap_card(ui: Node, parent: Node, title: String, cb: Callable, size_v: Vector2, col := Color(0.55, 0.75, 0.9, 0.24)) -> VBoxContainer:
	var b: Button = ui.button("", cb, parent)
	b.custom_minimum_size = size_v
	b.clip_contents = true
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = ui._sb(Color(0.035, 0.065, 0.12, 0.93) if st != "pressed" else Color(0.07, 0.13, 0.22, 0.96), col)
		sb.set_corner_radius_all(16)
		b.add_theme_stylebox_override(st, sb)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 12
	v.offset_right = -12
	v.offset_top = 8
	v.offset_bottom = -8
	if title:
		line(v, title, 15, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	return v

static func line(parent: Node, t: String, s := 17, c := Color.WHITE, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = t
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = align
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", s)
	l.add_theme_color_override("font_color", c)
	parent.add_child(l)
	return l

static func row(parent: Node, sep := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", sep)
	parent.add_child(h)
	return h

static func home(ui: Node) -> void:
	var c: Dictionary = Game.career
	var manager: bool = c.role == "manager"
	ui.screen("")
	if ui.last_note:
		ui.text(ui.last_note, 18, GOLD)
		ui.last_note = ""
	Ads.button(ui, ui.box, ui.hub)
	# صف الاختصارات وشريط الأخبار
	var top := row(ui.box, 8)
	var quick := [["الأهداف", ui.goals_screen], ["تدريب", ui.team_training], ["طلباتي", ui.requests]] if manager else [["الأهداف", ui.goals_screen], ["نشاط", ui.activities], ["موبايلي", ui.phone]]
	if Game.pre_due() and Game.career.pre.games[0].kind != "super":
		quick.append(["تخطي التحضيري", func():
			Game.pre_skip()
			ui.hub()])
	for q in quick:
		if q[0] == "تدريب" and Game.is_board():
			continue
		if q[0] == "تدريب" and (c.acted == Plus.week_key() or Game.season_over()):
			continue
		if q[0] == "نشاط" and (c.acted == Plus.week_key() or Game.season_over()):
			continue
		var b: Button = ui.button(q[0], q[1], top)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.custom_minimum_size = Vector2(120, 40)
		b.add_theme_font_size_override("font_size", 18)
	var news: Array = c.press.slice(0, 4).map(func(a): return str(a.head))
	var tick: Button = ui.button("   |   ".join(news) if news else "أهلاً بيك في الموسم الجديد", func(): ui.press(0), top)
	tick.clip_text = true
	tick.custom_minimum_size.y = 40
	tick.add_theme_font_size_override("font_size", 17)
	for st in ["normal", "hover", "pressed"]:
		tick.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	Shell.round_btn(ui, top, "calendar", func(): Tables.calendar(ui), 40)
	Shell.round_btn(ui, top, "gift", func(): rewards(ui), 40)
	var main := row(ui.box, 12)
	var right := VBoxContainer.new()
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for col in [left, right]:
		col.add_theme_constant_override("separation", 10)
		main.add_child(col)
	right.custom_minimum_size.x = 320
	_match_card(ui, left)
	# الصف التاني: الوارد، المدرب أو اللاعب، المسابقات
	var mid := row(left, 10)
	var inbox := tap_card(ui, mid, "صندوق الوارد" + ("  (%d)" % Screens.unread() if Screens.unread() else ""), ui.news_screen, Vector2(0, 138))
	for t in c.news.slice(0, 4 if c.news.size() > 3 else 3):
		var l := line(inbox, "● " + str(t).get_slice(": ", 1), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		l.text_direction = Control.TEXT_DIRECTION_RTL
	if c.news.is_empty():
		line(inbox, "مفيش رسايل جديدة", 15, MUTED)
	_person_card(ui, mid)
	_table_card(ui, mid)
	for card in mid.get_children():
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# الصف التالت: انتقالات ومرافق
	var low := row(left, 10)
	var tr := tap_card(ui, low, "انتقالات", ui.market, Vector2(0, 108))
	var pool: Array = Plus.pool().filter(func(p): return p.status != "free")
	pool.sort_custom(func(a, b): return a.rating > b.rating)
	for p in pool.slice(0, 2):
		var r := row(tr)
		line(r, "%d م" % Game.price(p), 14, MINT, HORIZONTAL_ALIGNMENT_LEFT)
		line(r, str(p.name), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	var fac := tap_card(ui, low, "مرافق النادي", func(): City.open(ui), Vector2(0, 108))
	var fr := row(fac, 14)
	fr.alignment = BoxContainer.ALIGNMENT_CENTER
	fr.add_child(Icon.make("stadium", MINT, 40))
	var levels: Dictionary = City.levels()
	var sum := 0
	for k in levels:
		sum += int(levels[k])
	var fv := VBoxContainer.new()
	fv.custom_minimum_size.x = 150
	fv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fr.add_child(fv)
	line(fv, "المستوى العام", 15, MUTED)
	line(fv, "%d / 25" % sum, 22, GOLD)
	ClubStory.card(ui, low)
	for card in low.get_children():
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side(ui, right)

static func _match_card(ui: Node, parent: Node) -> void:
	var c: Dictionary = Game.career
	var v: VBoxContainer = ui.card(parent)
	v.add_theme_constant_override("separation", 4)
	var f := fixture()
	if f.is_empty():
		line(v, "انتهى الموسم", 30, GOLD)
		line(v, "البطل: %s" % Game.league().clubs[Game.standings()[0]].name, 20)
		ui.primary(ui.button("تقرير نهاية الموسم" if c.role == "player" else "بدء موسم جديد", func(): advance(ui), v))
		return
	line(v, f.title, 17, MINT)
	var h := row(v, 8)
	var team := VBoxContainer.new()
	team.add_theme_constant_override("separation", 8)
	for i in 3:
		if i == 1:
			var mid := row(h, 8)
			mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			mid.add_child(Ring.make(int(f.pair[0].get("str", Game.team_rating(c.squad))), 52))
			line(mid, "ضد", 18, MUTED).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			mid.add_child(Ring.make(int(f.pair[1].str), 52))
			continue
		var club: Dictionary = f.pair[0 if i == 0 else 1]
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(col)
		var cr := Crest.make(club.name, club.color, 60)
		cr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(cr)
		line(col, str(club.name), 19)
	var info := line(v, "%s   •   %s" % [Game.league().name, Press.date(c.season, int(c.round))], 14, MUTED)
	info.text_direction = Control.TEXT_DIRECTION_RTL
	var br := row(v, 8)
	if can_play():
		if Game.is_board():
			ui.primary(ui.button("شوف من المقصورة", func(): play(ui, true), br)).custom_minimum_size.y = 44
		else:
			ui.primary(ui.button("العب المباراة", func(): play(ui), br)).custom_minimum_size.y = 44
		if c.role == "manager" and not Game.is_board():
			ui.button("اتفرج من الدكة", func(): play(ui, true), br).custom_minimum_size.y = 42
	ui.button("محاكاة", func(): simulate(ui), br).custom_minimum_size.y = 42
	if Game.is_board():
		ui.button("المكتب", func(): President.office(ui), br).custom_minimum_size.y = 42
	elif c.role == "manager":
		ui.button("التشكيلة", ui.squad, br).custom_minimum_size.y = 42
	else:
		ui.button("مسيرتي", ui.my_page, br).custom_minimum_size.y = 42

static func _person_card(ui: Node, parent: Node) -> void:
	var c: Dictionary = Game.career
	var manager: bool = c.role == "manager"
	var owner_: bool = manager and Game.is_owner()
	var open_page := func():
		if owner_:
			President.office(ui)
		else:
			ui.my_page()
	var v := tap_card(ui, parent, ("مكتب " + Game.board_title()) if owner_ else ("المدير الفني" if manager else "اللاعب"), open_page, Vector2(0, 138))
	var h := row(v, 10)
	var who: String = str(c.get("name", "الكوتش")) if manager else Game.me().name
	h.add_child(Avatar.make(who, Game.my_club().color, 72))
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(info)
	line(info, "إنت" if Game.is_board() else who, 18)
	var rec: Array = c.get("record", [0, 0, 0])
	if manager:
		line(info, "فوز %d • تعادل %d • خسارة %d" % rec, 14, MUTED)
		line(v, ("الجماهيرية %d%%" % c.fans) if owner_ else ("ثقة الإدارة %d%%" % c.trust), 16, MINT)
		var ex := Boss.expiring().size()
		if ex > 0 and not Game.is_board():
			line(v, "⚠ %d عقود بتنتهي" % ex, 16, GOLD)
	else:
		var p := Game.me()
		line(info, "%s • تقييم %d" % [Game.POS_AR[p.pos], p.rating], 14, MUTED)
		var sel: String = {"start": "أساسي", "bench": "احتياطي", "out": "خارج القائمة"}[Game.selection()]
		if c.injury > 0:
			sel = "مصاب (%d)" % c.injury
		line(v, "الوضع: %s   •   الأهداف %d" % [sel, p.goals], 16, MINT)
		if c.energy < 45:
			line(v, "مرهق: محتاج راحة", 15, GOLD)

static func _table_card(ui: Node, parent: Node) -> void:
	var v := tap_card(ui, parent, "المسابقات", ui.table, Vector2(0, 138))
	var ids: Array = Game.standings()
	var me_i: int = ids.find(int(Game.career.club))
	var from := clampi(me_i - 1, 0, ids.size() - 4)
	for i in range(from, from + 4):
		var t: Dictionary = Game.career.table[ids[i]]
		var col := MINT if i == me_i else Color.WHITE
		var r := row(v, 6)
		line(r, str(t.pts), 16, col).size_flags_stretch_ratio = 0.3
		line(r, str(t.p), 16, col).size_flags_stretch_ratio = 0.3
		line(r, str(Game.league().clubs[ids[i]].name), 15, col, HORIZONTAL_ALIGNMENT_RIGHT)
		line(r, str(i + 1), 16, col).size_flags_stretch_ratio = 0.25

static func _side(ui: Node, parent: Node) -> void:
	var gift := tap_card(ui, parent, "", func(): rewards(ui), Vector2(0, 74), GOLD)
	var h := row(gift, 10)
	line(h, "المكافأة جاهزة!" if reward_ready() else "المكافآت اليومية", 20, GOLD)
	h.add_child(Icon.make("gift", GOLD, 40))
	# دائرة الضوء: أعلى لاعب في فريقك
	var best: Dictionary = Game.career.squad[0]
	for p in Game.career.squad:
		if int(p.rating) > int(best.rating):
			best = p
	var v := tap_card(ui, parent, "دائرة الضوء", func(): Tables.squad_list(ui), Vector2(0, 210), Color("#8b3dff"))
	var av := Avatar.make(best.name, Game.my_club().color, 96)
	av.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(av)
	line(v, str(best.name), 21)
	line(v, "%s • %d سنة • تقييم %d" % [Game.POS_AR[best.pos], best.get("age", 20), best.rating], 15, MINT)
	var top: Array = Game.top_scorers(3)
	var sc := tap_card(ui, parent, "الهدافين", ui.scorers, Vector2(0, 108))
	for s in top:
		var r := row(sc)
		line(r, str(s[2]), 16, GOLD).size_flags_stretch_ratio = 0.25
		line(r, str(s[0]), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	if top.is_empty():
		line(sc, "لسه مفيش أهداف", 15, MUTED)

# ---------- المكافآت اليومية ----------
const PRIZES_M := [1, 1, 2, 2, 3, 3, 8] # ميزانية المدرب بالمليون
const PRIZES_P := [5, 8, 10, 12, 15, 20, 50] # رصيد اللاعب بالألف

static func today() -> int:
	var d := Time.get_date_dict_from_system()
	return int(Time.get_unix_time_from_datetime_dict({"year": d.year, "month": d.month, "day": d.day, "hour": 12})) / 86400

## رقم اليوم الحالي في السلسلة (0..6)
static func reward_day() -> int:
	var last := int(Game.settings.get("reward_last", -10))
	var day := int(Game.settings.get("reward_next", 0))
	return day % 7 if today() - last <= 1 else 0

static func reward_ready() -> bool:
	return int(Game.settings.get("reward_last", -10)) != today()

static func claim() -> String:
	if not reward_ready():
		return "استلمت مكافأة النهارده"
	var c: Dictionary = Game.career
	var day := reward_day()
	var out := ""
	if c.role == "manager":
		Boss.money("gifts", PRIZES_M[day])
		out = "+%d مليون للميزانية" % PRIZES_M[day]
	else:
		Game.me().money += PRIZES_P[day]
		c.energy = mini(100, int(c.energy) + 10)
		out = "+%d ألف و +10 طاقة" % PRIZES_P[day]
	Ads.offer("m" if c.role == "manager" else "p", PRIZES_M[day] if c.role == "manager" else PRIZES_P[day], "مكافأة النهارده")
	Game.settings.reward_next = day + 1
	Game.settings.reward_last = today()
	Game.save_settings()
	Game.save()
	return out

static func rewards(ui: Node) -> void:
	ui.screen("المكافآت اليومية", "ادخل كل يوم والمكافأة بتكبر — من غير أي فلوس حقيقية")
	if ui.last_note:
		ui.text(ui.last_note, 24, GOLD)
		ui.last_note = ""
	Ads.button(ui, ui.box, func(): rewards(ui))
	Ads.card(ui, func(): rewards(ui))
	var manager: bool = Game.career.role == "manager"
	var day := reward_day()
	var done := day if reward_ready() else (day if day > 0 else 7)
	var g: GridContainer = ui.grid(4, ui.box)
	for i in 7:
		var got := i < done and not (reward_ready() and i >= day)
		var now := reward_ready() and i == day
		var v: VBoxContainer = ui.card(g, Color(0.1, 0.05, 0.2, 0.95) if i == 6 else Color(0.035, 0.065, 0.12, 0.93))
		line(v, "اليوم %d" % (i + 1), 19, Color.WHITE if now else MUTED)
		var ic := Icon.make("gift" if i == 6 else "cash", GOLD if not got else Color("#4a5478"), 64)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		line(v, ("%d مليون" % PRIZES_M[i]) if manager else ("%d ألف" % PRIZES_P[i]), 22, GOLD)
		if now:
			ui.primary(ui.button("استلم", func(): Screens.gift(ui), v)).custom_minimum_size.y = 46
		else:
			line(v, "✓ استلمتها" if got else "مقفولة", 16, MINT if got else MUTED)
	ui.button("رجوع", ui.hub)
