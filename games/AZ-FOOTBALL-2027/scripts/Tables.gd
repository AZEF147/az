class_name Tables
extends RefCounted
## الجداول: الدوري، الفريق، التشكيلة على الملعب، التقويم، المالية، السوق

const MINT := Color("#2ff0a8")
const GOLD := Color("#ffc857")
const RED := Color("#ff5a5a")
const MUTED := Color("#8f9bbd")
const POS_COL := {"GK": Color("#4cd964"), "DF": Color("#ffb020"), "MF": Color("#36c5f0"), "FW": Color("#c06bff")}
const POS_EN := {"GK": "GK", "DF": "DEF", "MF": "MID", "FW": "FWD"}

static var view := 0 # ترتيب، هدافين، صناع، أفضل
static var panel_tab := 0
static var month_shift := 0
static var money_tab := 0

## صف جدول: cells = [[Control أو نص، عرض (0 = الباقي)، لون]]
static func table_row(ui: Node, parent: Node, cells: Array, hi := Color(0, 0, 0, 0), cb := Callable(), h := 50) -> void:
	var holder: Control
	if cb.is_valid():
		var b: Button = ui.button("", cb, parent)
		b.custom_minimum_size.y = h
		for st in ["normal", "hover", "pressed"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(MINT, 0.25) if st == "pressed" else hi
			sb.border_color = Color(1, 1, 1, 0.12)
			sb.border_width_bottom = 1
			b.add_theme_stylebox_override(st, sb)
		holder = b
	else:
		var p := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = hi
		sb.border_color = Color(1, 1, 1, 0.12)
		sb.border_width_bottom = 1
		if h < 40: # صف العناوين يتحاذى مع الكارت
			sb.content_margin_left = 16
			sb.content_margin_right = 16
		p.add_theme_stylebox_override("panel", sb)
		p.custom_minimum_size.y = h
		parent.add_child(p)
		holder = p
	var row := Dash.row(holder, 8)
	if holder is Button:
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 8
		row.offset_right = -8
	for cell in cells:
		if cell[0] is Control:
			var ctl: Control = cell[0]
			ctl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var wrap := CenterContainer.new()
			wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			wrap.custom_minimum_size.x = cell[1]
			wrap.add_child(ctl)
			row.add_child(wrap)
		else:
			var l := Dash.line(row, str(cell[0]), 18, cell[2] if cell.size() > 2 else Color.WHITE)
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			if cell[1] > 0:
				l.custom_minimum_size.x = cell[1]
				l.size_flags_horizontal = Control.SIZE_FILL

static func tab_bar(ui: Node, parent: Node, names: Array, active: int, cb: Callable) -> void:
	var h := Dash.row(parent, 0)
	for i in names.size():
		var b: Button = ui.button(names[i], func(): cb.call(i), h)
		b.custom_minimum_size.y = 46
		b.add_theme_font_size_override("font_size", 18)
		for st in ["normal", "hover", "pressed"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.045, 0.085, 0.16, 0.96)
			sb.border_color = MINT if i == active else Color(MINT, 0.3)
			sb.border_width_bottom = 5 if i == active else 1
			sb.border_width_top = 1
			b.add_theme_stylebox_override(st, sb)

# ---------- الدوري ----------
static func league(ui: Node) -> void:
	view = ui.league_tab
	ui.screen("" if ui.in_career else Game.league().name)
	ui.rail("league", "table" if view == 0 else "stats")
	tab_bar(ui, ui.box, ["الترتيب", "الهدافين", "صناع اللعب", "أفضل لاعب"], view, func(i):
		ui.league_tab = i
		league(ui))
	if view == 0:
		var widths := [70, 70, 70, 60, 60, 60, 70, 0, 56, 80]
		var head := []
		var names := ["النقاط", "فرق", "ضده", "له", "خسر", "تعادل", "فاز لعبت", "النادي", "", "#"]
		names[6] = "فاز"
		for i in names.size():
			head.append([names[i], widths[i], MUTED])
		head.insert(7, ["لعب", 70, MUTED])
		table_row(ui, ui.box, head, Color(0, 0, 0, 0), Callable(), 34)
		var v: VBoxContainer = ui.card(ui.box)
		v.add_theme_constant_override("separation", 0)
		var ids: Array = Game.standings()
		for i in ids.size():
			var id: int = ids[i]
			var t: Dictionary = Game.career.table[id]
			var club: Dictionary = Game.league().clubs[id]
			var mark := GOLD if i == 0 else (MINT if i < 4 else (RED if i >= ids.size() - 3 else Color.WHITE))
			table_row(ui, v, [[t.pts, 70], [t.gf - t.ga, 70], [t.ga, 70], [t.gf, 60], [t.l, 60], [t.d, 60], [t.w, 70], [t.p, 70], [club.name, 0],
				[Crest.make(club.name, club.color, 36), 56], [("▶ %d" % (i + 1)) if mark != Color.WHITE else str(i + 1), 80, mark]],
				Color(MINT, 0.22) if id == int(Game.career.club) else Color(0, 0, 0, 0), Callable(), 46)
	else:
		var list: Array = [Game.top_scorers(20), Game.top_assists(20), Game.best_players(20)][view - 1]
		var unit: String = ["أهداف", "صناعة", "تقييم"][view - 1]
		table_row(ui, ui.box, [[unit, 110, MUTED], ["النادي", 320, MUTED], ["اللاعب", 0, MUTED], ["", 60], ["#", 60, MUTED]], Color(0, 0, 0, 0), Callable(), 34)
		var v: VBoxContainer = ui.card(ui.box)
		v.add_theme_constant_override("separation", 0)
		if list.is_empty():
			Dash.line(v, "لسه الموسم في أوله", 22, MUTED)
		for i in list.size():
			var mine: bool = Game.career.role == "player" and list[i][0] == Game.me().name
			table_row(ui, v, [[list[i][2], 110, MINT], [list[i][1], 320, MUTED], [list[i][0], 0, GOLD if mine else Color.WHITE], [Avatar.make(list[i][0], Game.my_club().color, 42), 60], [i + 1, 60]])
	ui.tabs(3)

# ---------- قايمة الفريق ----------
static func potential(p: Dictionary) -> String:
	var age := int(p.get("age", 25))
	if age <= 23:
		return "%d - %d" % [p.rating, mini(94, int(p.rating) + (24 - age) * 2)]
	return "▼" if age >= 31 else "✓"

static func squad_list(ui: Node) -> void:
	ui.screen("")
	ui.rail("team", "squad")
	var c: Dictionary = Game.career
	Dash.line(ui.box, "%d لاعب" % c.squad.size(), 20, MINT)
	table_row(ui, ui.box, [["العقد", 80, MUTED], ["الراتب", 110, MUTED], ["القيمة", 100, MUTED], ["العمر", 70, MUTED], ["الإمكانية", 120, MUTED], ["التقييم", 80, MUTED], ["اسم اللاعب", 0, MUTED], ["", 56], ["#", 50, MUTED], ["المركز", 70, MUTED]], Color(0, 0, 0, 0), Callable(), 34)
	var v: VBoxContainer = ui.card(ui.box)
	v.add_theme_constant_override("separation", 0)
	var order := {"GK": 0, "DF": 1, "MF": 2, "FW": 3}
	var list: Array = c.squad.duplicate()
	list.sort_custom(func(a, b): return order[a.pos] * 1000 - int(a.rating) < order[b.pos] * 1000 - int(b.rating))
	for p in list:
		var mine: bool = p.has("me")
		var pot := potential(p)
		table_row(ui, v, [["%d سنة" % int(p.get("contract", p.get("years", 1))), 80, GOLD if int(p.get("contract", 3)) <= 1 else Color.WHITE],
			["%d ألف" % int(p.get("wage", Boss.wage_of(p))), 110], ["%d م" % Game.price(p), 100], [p.get("age", 20), 70],
			[pot, 120, RED if pot == "▼" else MINT], [Ring.make(int(p.rating), 42), 80], [p.name, 0, GOLD if mine else Color.WHITE],
			[Avatar.make(p.name, Game.my_club().color, 42), 56], [c.squad.find(p) + 1, 50, MUTED], [POS_EN[p.pos], 70, POS_COL[p.pos]]],
			Color(MINT, 0.18) if mine else Color(0, 0, 0, 0), func(): Profile.card(ui, p), 54)

# ---------- التشكيلة على الملعب ----------
static func lineup(ui: Node, selected := -1) -> void:
	var c: Dictionary = Game.career
	ui.screen("")
	ui.rail("team", "lineup")
	var swap := func(i: int):
		if selected < 0 or selected == i:
			lineup(ui, -1 if selected == i else i)
			return
		var tmp: Dictionary = c.squad[selected]
		c.squad[selected] = c.squad[i]
		c.squad[i] = tmp
		Game.save()
		lineup(ui)
	var main := Dash.row(ui.box, 12)
	var left := VBoxContainer.new()
	main.add_child(left)
	var pitch := Control.new()
	pitch.custom_minimum_size = Vector2(540, 560)
	left.add_child(pitch)
	pitch.draw.connect(func():
		var w := pitch.size.x
		var h := pitch.size.y
		var at := func(u: float, v: float) -> Vector2: # منظور: أضيق من فوق
			var inset := lerpf(0.1, 0.0, v) * w
			return Vector2(inset + u * (w - inset * 2), v * h)
		var quad := func(u0: float, v0: float, u1: float, v1: float) -> PackedVector2Array:
			return PackedVector2Array([at.call(u0, v0), at.call(u1, v0), at.call(u1, v1), at.call(u0, v1)])
		for i in 10:
			pitch.draw_colored_polygon(quad.call(0.0, i / 10.0, 1.0, (i + 1) / 10.0), Color("#2b7d33") if i % 2 == 0 else Color("#33913b"))
		for r in [[0.03, 0.02, 0.97, 0.98], [0.25, 0.02, 0.75, 0.17], [0.25, 0.83, 0.75, 0.98], [0.03, 0.5, 0.97, 0.5]]:
			var q: PackedVector2Array = quad.call(r[0], r[1], r[2], r[3])
			q.append(q[0])
			pitch.draw_polyline(q, Color(1, 1, 1, 0.55), 2.0, true)
		pitch.draw_arc(at.call(0.5, 0.5), 62, 0, TAU, 40, Color(1, 1, 1, 0.55), 2.0, true))
	var f: Array = Game.FORMATIONS[c.formation]
	var spots := [Vector2(0.5, 0.91)]
	for k in 3:
		var n := int(f[k])
		for i in n:
			var edge := 0.0 if n < 4 or (i > 0 and i < n - 1) else -0.04
			spots.append(Vector2(lerpf(0.1, 0.9, (i + 0.5) / n) if n > 1 else 0.5, [0.69, 0.43, 0.16][k] + edge))
	for i in 11:
		var p: Dictionary = c.squad[i]
		var card := PlayerCard.tile(p, Game.my_club().color, i == selected)
		card.pressed.connect(func(): swap.call(i))
		pitch.add_child(card)
		card.position = Vector2(spots[i].x * 540 - 52, spots[i].y * 560 - 52)
	Dash.line(left, "تقييم الفريق %d   •   %s" % [Game.team_rating(c.squad), c.formation], 19, MINT)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	main.add_child(right)
	tab_bar(ui, right, ["الأدوار", "تعليمات", "الخطة", "الفريق"], 3 - panel_tab, func(i):
		panel_tab = 3 - i
		lineup(ui, selected))
	var v: VBoxContainer = ui.card(right)
	if panel_tab == 0:
		Dash.line(v, "البدلاء — اضغط لاعبين للتبديل", 17, MUTED)
		var g: GridContainer = ui.grid(5, v)
		for i in range(11, c.squad.size()):
			var card := PlayerCard.tile(c.squad[i], Game.my_club().color, i == selected)
			card.pressed.connect(func(): swap.call(i))
			g.add_child(card)
	elif panel_tab == 1:
		for k in Game.FORMATIONS.keys():
			var b: Button = ui.button(k, func():
				c.formation = k
				Game.save()
				lineup(ui, selected), v)
			if k == c.formation:
				ui.primary(b).custom_minimum_size.y = 54
	elif panel_tab == 2:
		Dash.line(v, "أسلوب اللعب", 19, MINT)
		var names := ["دفاعي: ارجعوا واقفلوا", "متوازن", "هجومي: ضغط للأمام"]
		for t in 3:
			var b: Button = ui.button(names[t], func():
				c.tactic = t
				Game.save()
				lineup(ui, selected), v)
			if t == int(c.tactic):
				ui.primary(b)
	else:
		if selected < 0 or c.squad[selected].has("me"):
			Dash.line(v, "اضغط على لاعب في الملعب عشان تختار دوره", 19, MUTED)
		else:
			var p: Dictionary = c.squad[selected]
			Dash.line(v, "دور %s" % p.name, 21, GOLD)
			for role in Boss.ROLES[p.pos]:
				var b: Button = ui.button(role, func():
					p.role = role
					Game.save()
					lineup(ui, selected), v)
				if p.get("role", Boss.ROLES[p.pos][0]) == role:
					ui.primary(b)

# ---------- التقويم ----------
static func day_of(season: int, round_i: int) -> int:
	return int(Time.get_unix_time_from_datetime_dict({"year": 2026 + season - 1, "month": 8, "day": 15, "hour": 12})) / 86400 + round_i * 7

static func calendar(ui: Node) -> void:
	var c: Dictionary = Game.career
	ui.screen("")
	ui.rail("league", "calendar")
	var events := {} # يوم -> {club, tag, result}
	for r in c.fixtures.size():
		for m in c.fixtures[r]:
			var h := int(m[0])
			var a := int(m[1])
			if h != int(c.club) and a != int(c.club):
				continue
			var opp: Dictionary = Game.league().clubs[a if h == int(c.club) else h]
			events[day_of(c.season, r)] = {"club": opp, "tag": "ملعبنا" if h == int(c.club) else "خارج", "result": c.get("results", {}).get(r, "")}
	if c.cup.alive:
		for st in range(int(c.cup.stage), 4):
			events[day_of(c.season, (st + 1) * 5) - 3] = {"tag": "كأس"}
	if c.has("ucl") and c.ucl.alive:
		for st in range(int(c.ucl.stage), 4):
			events[day_of(c.season, [3, 9, 16, 24][st]) - 4] = {"tag": "أبطال"}
	var now := Time.get_datetime_dict_from_unix_time(day_of(c.season, mini(int(c.round), c.fixtures.size() - 1)) * 86400)
	var month: int = now.month + month_shift
	var year: int = now.year
	while month > 12:
		month -= 12
		year += 1
	while month < 1:
		month += 12
		year -= 1
	var head := Dash.row(ui.box)
	Shell.round_btn(ui, head, "back", func():
		month_shift -= 1
		calendar(ui), 46)
	Dash.line(head, "%s %d" % [Press.MONTHS[month - 1], year], 24)
	Shell.round_btn(ui, head, "next", func():
		month_shift += 1
		calendar(ui), 46)
	var g: GridContainer = ui.grid(7, ui.box)
	g.layout_direction = Control.LAYOUT_DIRECTION_LTR
	g.add_theme_constant_override("h_separation", 3)
	g.add_theme_constant_override("v_separation", 3)
	for d in ["الاثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت", "الأحد"]:
		Dash.line(g, d, 15, MUTED)
	var first := int(Time.get_unix_time_from_datetime_dict({"year": year, "month": month, "day": 1, "hour": 12})) / 86400
	var wd: int = Time.get_datetime_dict_from_unix_time(first * 86400 + 43200).weekday # 0 = الأحد
	var start := first - (wd + 6) % 7
	var today := day_of(c.season, int(c.round))
	for i in 42:
		var day := start + i
		var date := Time.get_datetime_dict_from_unix_time(day * 86400 + 43200)
		var cell := Panel.new()
		cell.custom_minimum_size = Vector2(0, 76)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.03, 0.055, 0.1, 0.94 if date.month == month else 0.45)
		sb.border_color = MINT
		sb.set_border_width_all(3 if day == today else 0)
		cell.add_theme_stylebox_override("panel", sb)
		g.add_child(cell)
		var num := Label.new()
		num.text = str(date.day)
		num.position = Vector2(6, 2)
		num.add_theme_font_size_override("font_size", 14)
		cell.add_child(num)
		if not events.has(day):
			continue
		var e: Dictionary = events[day]
		if e.has("club"):
			var cr := Crest.make(e.club.name, e.club.color, 44)
			cr.position = Vector2(40, 8)
			cell.add_child(cr)
		else:
			var ic := Icon.make("trophy", GOLD, 40)
			ic.position = Vector2(42, 10)
			cell.add_child(ic)
		var tag := Label.new()
		tag.text = e.result if e.get("result", "") else e.tag
		tag.position = Vector2(8, 52)
		tag.add_theme_font_size_override("font_size", 15)
		tag.add_theme_color_override("font_color", MINT if e.get("result", "") else (GOLD if not e.has("club") else MUTED))
		cell.add_child(tag)

# ---------- المالية ----------
const LEDGER := [["tickets", "إيرادات المباريات"], ["prize", "مكافآت الفوز"], ["sales", "بيع وإعارة"], ["gifts", "المكافآت اليومية"], ["board", "دعم الإدارة"], ["transfers", "انتقالات"], ["camp", "معسكرات"], ["facilities", "مرافق"], ["contracts", "منح التجديد"]]

static func finances(ui: Node) -> void:
	var c: Dictionary = Game.career
	ui.screen("")
	ui.rail("club", "finance")
	tab_bar(ui, ui.box, ["توقعات الموسم", "الفعلي"], money_tab, func(i):
		money_tab = i
		finances(ui))
	var rows := []
	if money_tab == 1:
		var led: Dictionary = c.get("ledger", {})
		for k in LEDGER:
			var v := int(led.get(k[0], 0))
			if v != 0:
				rows.append([k[1], maxi(v, 0), maxi(-v, 0)])
	else:
		var games: int = c.fixtures.size() / 2
		var squad_value: int = c.squad.reduce(func(a, p): return a + Game.price(p), 0)
		rows = [["إيرادات التذاكر", Boss.match_income() * games, 0], ["إعلانات ورعاية", maxi(1, squad_value / 12), 0],
			["أجور اللاعبين (%d ألف أسبوعياً)" % Boss.wage_bill(), 0, roundi(Boss.wage_bill() * 52 / 1000.0)], ["تشغيل المرافق", 0, City.upkeep()]]
	var split := Dash.row(ui.box, 12)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 250
	split.add_child(side)
	var table := VBoxContainer.new()
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(table)
	table_row(ui, table, [["الإجمالي", 170, MUTED], ["المصاريف", 170, MUTED], ["الإيرادات", 170, MUTED], ["البند", 0, MUTED]], Color(0, 0, 0, 0), Callable(), 34)
	var v: VBoxContainer = ui.card(table)
	v.add_theme_constant_override("separation", 0)
	var income := 0
	var cost := 0
	for r in rows:
		income += r[1]
		cost += r[2]
		table_row(ui, v, [["%d م" % (r[1] - r[2]), 170], ["%d م" % r[2], 170], ["%d م" % r[1], 170], [r[0], 0]])
	if rows.is_empty():
		Dash.line(v, "لسه مفيش حركة فلوس الموسم ده", 20, MUTED)
	var net := income - cost
	table_row(ui, v, [["%d م" % net, 170], ["%d م" % cost, 170], ["%d م" % income, 170], ["الإجمالي", 0]], Color(0.1, 0.45, 0.3, 0.9) if net >= 0 else Color(0.62, 0.22, 0.14, 0.95))
	for box_info in [["الميزانية الحالية", "%d مليون" % c.budget, MINT], ["صافي " + ("المتوقع" if money_tab == 0 else "الفعلي"), "%d مليون" % net, MINT if net >= 0 else RED], ["سقف الرواتب", "%d ألف" % c.wage_cap, GOLD]]:
		var card: VBoxContainer = ui.card(side)
		Dash.line(card, box_info[0], 16, MUTED)
		Dash.line(card, box_info[1], 28, box_info[2])
	Dash.line(side, "أرقام تقديرية حسب قوة النادي", 13, MUTED)

# ---------- السوق ----------
static func market_rows(ui: Node, parent: Node, list: Array) -> void:
	if list.is_empty():
		Dash.line(ui.card(parent), "لا توجد بيانات", 22, MUTED)
		return
	var grid: GridContainer = ui.grid(2, parent)
	grid.layout_direction = Control.LAYOUT_DIRECTION_RTL
	for p in list:
		var b: Button = ui.button("", func(): offer(ui, p), grid)
		b.custom_minimum_size.y = 104
		var row := HBoxContainer.new()
		row.layout_direction = Control.LAYOUT_DIRECTION_RTL
		row.add_theme_constant_override("separation", 12)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 14
		row.offset_right = -14
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(row)
		var face := Avatar.make(p.name, p.color, 64)
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(face)
		var who := VBoxContainer.new()
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.alignment = BoxContainer.ALIGNMENT_CENTER
		who.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(who)
		for line in [[p.name, 21, Color.WHITE], ["%s  •  %d سنة" % [p.club, int(p.age)], 16, MUTED], ["%s  •  %s" % [POS_EN[p.pos], "حر" if p.status == "free" else "%d مليون" % Game.price(p)], 18, MINT]]:
			var l: Label = ui.label(who, line[0], line[1], line[2])
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.clip_text = true
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ring := Ring.make(int(p.rating), 58)
		ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ring)

static func offer(ui: Node, p: Dictionary) -> void:
	ui.screen("")
	ui.rail("transfers", "market")
	ui._player_card(ui.box, p)
	ui.button("رجوع للبحث", ui.market)
