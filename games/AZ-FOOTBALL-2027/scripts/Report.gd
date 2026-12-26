class_name Report
extends Control
## نهاية المباراة: لوحة النتيجة فوق الملعب، وبعدها تقرير (نظرة عامة، التشكيلات، التقييمات، الإحصائيات، الخريطة)

signal done

const MINT := Color("#2ff0a8")
const GOLD := Color("#ffc857")
const MUTED := Color("#8f9bbd")
const TABS := ["نظرة عامة", "التشكيلات الأساسية", "التقييمات", "إحصائيات المباراة", "الخريطة الحرارية"]

var m: Node
var final_score: Array = [0, 0]
var simulated := false
var body: Control
var tabs: Array[Button] = []
var cols: Array = []
var cover: Control

func _ready() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in 2:
		cols.append(Color(m.cfg.teams[side].color))
	_cover()

## سطر المسابقة والملعب
func _info() -> String:
	var name0 := str(m.cfg.teams[0].name)
	var fans := 9000 + absi(hash(name0)) % 52000
	var parts := []
	if m.cfg.has("date"):
		parts.append(str(m.cfg.date))
	parts.append(str(m.cfg.get("comp", "مباراة ودية")))
	parts.append("ملعب %s (%d متفرج)" % [name0, fans])
	return "   |   ".join(parts)

func _flat(bg: Color, radius := 14, edge := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = edge
	sb.set_border_width_all(1 if edge.a > 0.0 else 0)
	return sb

func _mint(b: Button) -> Button:
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, _flat(MINT))
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, Color("#14112e"))
	b.add_theme_font_override("font", load("res://fonts/bold.tres"))
	return b

## النتيجة الكبيرة والملعب وراها
func _cover() -> void:
	for other in get_parent().get_children(): # نخبي عناصر اللعب من فوق الملعب
		if other != self and other is CanvasItem:
			other.visible = false
	cover = Control.new()
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.02, 0.06, 0.45)
	cover.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 36)
	cover.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_bottom = -90
	for i in 3:
		if i == 1:
			var sc := _fit(_text(row, "%d - %d" % [final_score[1], final_score[0]], 130, Color.WHITE), true)
			sc.add_theme_font_override("font", load("res://fonts/bold.tres"))
			sc.add_theme_color_override("font_outline_color", Color("#05081a"))
			sc.add_theme_constant_override("outline_size", 18)
			continue
		var side := 1 if i == 0 else 0
		var team: Dictionary = m.cfg.teams[side]
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.custom_minimum_size.x = 320
		row.add_child(col)
		var cr := Crest.make(team.name, team.color, 150)
		cr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(cr)
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", _flat(Color(0.03, 0.05, 0.11, 0.92), 10, cols[side].lightened(0.2)))
		col.add_child(box)
		_fit(_text(box, str(team.name), 28 if str(team.name).length() < 18 else 22))
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _flat(Color(0.03, 0.05, 0.11, 0.94), 0, Color(MINT, 0.4)))
	cover.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -64
	_text(bar, _info(), 20)
	var next := _mint(Button.new())
	next.text = "التالي  ›"
	next.focus_mode = Control.FOCUS_NONE
	next.add_theme_font_size_override("font_size", 24)
	next.pressed.connect(open)
	cover.add_child(next)
	next.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	next.offset_left = -250
	next.offset_right = -34
	next.offset_top = 24
	next.offset_bottom = 92
	cover.modulate.a = 0.0
	create_tween().tween_property(cover, "modulate:a", 1.0, 0.4)

## التقرير الكامل
func open() -> void:
	if body:
		return
	cover.queue_free()
	var bg := Look.make("bg")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var block := Control.new() # يمنع اللمس يعدي للملعب
	add_child(block)
	block.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 36
	v.offset_right = -36
	v.offset_top = 10
	v.offset_bottom = -10
	_header(v)
	var info := _text(v, _info(), 17, MUTED)
	info.custom_minimum_size.y = 26
	if simulated:
		info.text += "   |   الباقي بالمحاكاة"
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 0)
	v.add_child(bar)
	for i in TABS.size():
		var b := _button(TABS[i], show_tab.bind(i), bar)
		tabs.append(b)
	body = Control.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	show_tab(0)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)

func _button(t: String, cb: Callable, parent: Node) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 48
	b.add_theme_font_size_override("font_size", 19)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _text(parent: Node, t: String, size_px := 18, c := Color.WHITE, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Dash.line(parent, t, size_px, c, align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

## نص على قد مقاسه (من غير قص)
func _fit(l: Label, expand := false) -> Label:
	l.clip_text = false
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if expand else Control.SIZE_FILL
	return l

func _panel(parent: Node) -> VBoxContainer:
	var p := PanelContainer.new()
	var sb := _flat(Color(0.035, 0.065, 0.12, 0.94), 16, Color(0.55, 0.75, 0.9, 0.24))
	sb.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	p.add_child(v)
	return v

# شريط النتيجة بألوان الفريقين، وصاحب الأرض على اليمين
func _header(parent: Node) -> void:
	var h := HBoxContainer.new()
	h.custom_minimum_size.y = 84
	h.add_theme_constant_override("separation", 0)
	parent.add_child(h)
	for i in 3:
		if i == 1:
			var sc := _text(h, "%d - %d" % [final_score[1], final_score[0]], 50, Color.WHITE)
			sc.size_flags_horizontal = Control.SIZE_FILL
			sc.custom_minimum_size.x = 190
			sc.add_theme_font_override("font", load("res://fonts/bold.tres"))
			continue
		var side := 1 if i == 0 else 0
		var team: Dictionary = m.cfg.teams[side]
		var band := PanelContainer.new()
		band.add_theme_stylebox_override("panel", _flat(cols[side], 10))
		band.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(band)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_END if side == 1 else BoxContainer.ALIGNMENT_BEGIN
		row.add_theme_constant_override("separation", 14)
		band.add_child(row)
		var cr := Crest.make(team.name, team.color, 70)
		cr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var nm := _text(row, str(team.name), 27, Color("#10101c") if cols[side].get_luminance() > 0.55 else Color.WHITE)
		_fit(nm)
		nm.add_theme_font_override("font", load("res://fonts/bold.tres"))
		row.add_child(cr)
		if side == 0:
			row.move_child(cr, 0)
	var gap := Control.new()
	gap.custom_minimum_size.x = 16
	h.add_child(gap)
	var go := _mint(_button("استمرار  ›", func(): done.emit(), h))
	go.size_flags_horizontal = Control.SIZE_FILL
	go.custom_minimum_size.x = 190
	go.add_theme_font_size_override("font_size", 23)

func show_tab(i: int) -> void:
	for k in tabs.size():
		var sb := _flat(Color(0.045, 0.085, 0.16, 0.96), 0)
		sb.border_color = MINT if k == i else Color(MINT, 0.3)
		sb.border_width_bottom = 5 if k == i else 1
		for st in ["normal", "hover", "pressed"]:
			tabs[k].add_theme_stylebox_override(st, sb)
		tabs[k].add_theme_color_override("font_color", Color.WHITE if k == i else MUTED)
	for c in body.get_children():
		c.queue_free()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	body.add_child(h)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	[_summary, _lineups, _ratings, _stats, _heat][i].call(h)

func _team_avg(list: Array, side: int) -> float:
	var mine := list.filter(func(p): return p.side == side)
	if mine.is_empty():
		return 6.0
	return mine.reduce(func(a, p): return a + p.rating, 0.0) / mine.size()

## أحداث الماتش بالدقيقة: أهداف وصناعة وكروت وتبديلات
func _events() -> Array:
	var out := []
	for g in m.goal_log:
		var at: int = g[3] if g.size() > 3 else 0
		if g[2] != "":
			out.append([at, g[0], "assist", g[2]])
		out.append([at, g[0], "goal", g[1] if g[1] != "" else "هدف عكسي"])
	out.append_array(m.events)
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out

func _icon(kind: String) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(26, 26)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.draw.connect(_draw_icon.bind(c, kind))
	return c

func _draw_icon(c: Control, kind: String) -> void:
	var mid := Vector2(13, 13)
	match kind:
		"goal":
			c.draw_circle(mid, 10, Color.WHITE)
			c.draw_circle(mid, 3.6, Color("#10101c"))
			for k in 5:
				c.draw_circle(mid + Vector2.from_angle(TAU * k / 5.0 - PI / 2) * 8.0, 1.8, Color("#10101c"))
		"assist": # حذاء
			c.draw_colored_polygon(PackedVector2Array([Vector2(3, 6), Vector2(10, 6), Vector2(14, 13), Vector2(23, 16), Vector2(23, 20), Vector2(3, 20)]), Color.WHITE)
		"yellow", "red":
			c.draw_rect(Rect2(6, 3, 13, 19), Color("#ffd400") if kind == "yellow" else Color("#e8212e"))
		"in", "out":
			var up := kind == "in"
			var pts := [Vector2(13, 3), Vector2(22, 13), Vector2(17, 13), Vector2(17, 23), Vector2(9, 23), Vector2(9, 13), Vector2(4, 13)]
			if not up:
				pts = pts.map(func(q): return Vector2(q.x, 26 - q.y))
			c.draw_colored_polygon(PackedVector2Array(pts), MINT if up else Color("#ff4d5e"))

func _scroll(parent: Node) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 2)
	sc.add_child(rows)
	return rows

func _summary(h: Node) -> void:
	# الخط الزمني على الشمال
	var line_box := _panel(h)
	line_box.get_parent().size_flags_stretch_ratio = 0.6
	var rows := _scroll(line_box)
	var events := _events()
	if events.is_empty():
		_text(rows, "ماتش من غير أحداث تذكر", 17, MUTED)
	for e in events:
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 40
		rows.add_child(row)
		for side in [1, -1, 0]:
			if side == -1:
				var at := _text(row, str(e[0]), 20, MINT)
				at.size_flags_horizontal = Control.SIZE_FILL
				at.custom_minimum_size.x = 52
				continue
			var cell := HBoxContainer.new()
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.alignment = BoxContainer.ALIGNMENT_END if side == 1 else BoxContainer.ALIGNMENT_BEGIN
			row.add_child(cell)
			if e[1] != side:
				continue
			var ic := _icon(e[2])
			var nm := _fit(_text(cell, PreMatch.surname(e[3]), 16))
			cell.add_child(ic)
			if side == 0:
				cell.move_child(ic, 0)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	h.add_child(right)
	# الهدافين ورجل المباراة
	var top := _panel(right)
	var two := HBoxContainer.new()
	two.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top.add_child(two)
	for side in [1, 0]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.clip_contents = true
		two.add_child(col)
		var scorers := {}
		for g in m.goal_log:
			if g[0] == side and g[1] != "":
				scorers[g[1]] = scorers.get(g[1], []) + [str(g[3]) if g.size() > 3 else ""]
		for n in scorers.keys().slice(0, 4):
			_text(col, "%s (%s)" % [PreMatch.surname(n), ",".join(scorers[n])], 18, GOLD)
	var list: Array = m.ratings()
	var best: String = m.man_of_match()
	if best == "" and not list.is_empty():
		best = list[0].name
	var found := list.filter(func(p): return p.name == best)
	if not found.is_empty():
		var p: Dictionary = found[0]
		var star := HBoxContainer.new()
		star.alignment = BoxContainer.ALIGNMENT_CENTER
		star.add_theme_constant_override("separation", 14)
		top.add_child(star)
		for t in [["%.1f" % p.rating, 26, MINT], [str(m.cfg.teams[p.side].name), 17, MUTED], [p.name, 22, Color.WHITE], ["رجل المباراة:", 17, GOLD]]:
			_fit(_text(star, t[0], t[1], t[2]))
		star.add_child(Avatar.make(p.name, m.cfg.teams[p.side].color, 54))
	# الدواير الستة
	var rings := _panel(right)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rings.add_child(grid)
	var total := maxf(m.poss[0] + m.poss[1], 0.1)
	var own := roundi(m.poss[0] / total * 100)
	for r in [["الاستحواذ", own, 100 - own], ["التسديدات", m.shot_n[0], m.shot_n[1]], ["على المرمى", m.target_n[0], m.target_n[1]],
			["ركنيات", m.corners[0], m.corners[1]], ["كروت صفرا", m.yellow_n[0], m.yellow_n[1]], ["كروت حمرا", m.red_n[0], m.red_n[1]]]:
		grid.add_child(_ring(r[0], r[1], r[2]))

func _ring(title: String, home: int, away: int) -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var font: Font = load("res://fonts/bold.tres")
	c.draw.connect(func():
		var mid := Vector2(c.size.x / 2.0, c.size.y / 2.0 + 10)
		var r := minf(c.size.y / 2.0 - 16, 46.0)
		c.draw_string(font, Vector2(0, mid.y - r - 10), title, HORIZONTAL_ALIGNMENT_CENTER, c.size.x, 15, Color.WHITE)
		var sum := float(home + away)
		c.draw_arc(mid, r, 0, TAU, 48, Color(1, 1, 1, 0.16), 8.0, true)
		if sum > 0.0:
			var a: float = TAU * home / sum
			# صاحب الأرض على اليمين
			if home > 0:
				c.draw_arc(mid, r, -PI / 2, -PI / 2 + a, 48, cols[0].lightened(0.2), 8.0, true)
			if away > 0:
				c.draw_arc(mid, r, -PI / 2 + a, TAU - PI / 2, 48, cols[1].lightened(0.45), 8.0, true)
		c.draw_string(font, Vector2(mid.x + r + 12, mid.y + 8), str(home), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
		c.draw_string(font, Vector2(mid.x - r - 92, mid.y + 8), str(away), HORIZONTAL_ALIGNMENT_RIGHT, 80, 22, Color.WHITE))
	return c

func _lineups(h: Node) -> void:
	for side in [1, 0]:
		var v := _panel(h)
		_text(v, str(m.cfg.teams[side].name), 19, MINT)
		var rows := _scroll(v)
		var squad: Array = m.cfg.teams[side].squad
		var names: Array = squad.slice(0, 11).map(func(d): return d.name)
		var extra: Array = m.appeared.keys().filter(func(n): return m.appeared[n] == side and n not in names)
		for n in names + extra:
			var found: Array = squad.filter(func(d): return d.name == n)
			if found.is_empty():
				continue
			var d: Dictionary = found[0]
			var row := HBoxContainer.new()
			row.custom_minimum_size.y = 34
			rows.add_child(row)
			var val := _text(row, str(int(d.rating)), 17, Ring.color_of(int(d.rating)))
			val.size_flags_horizontal = Control.SIZE_FILL
			val.custom_minimum_size.x = 46
			_text(row, ("▲ " if n in extra else "") + str(d.name), 17, GOLD if d.has("me") else Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
			var pos := _text(row, str(d.pos), 14, MINT)
			pos.size_flags_horizontal = Control.SIZE_FILL
			pos.custom_minimum_size.x = 40

func _stats(h: Node) -> void:
	var list: Array = m.ratings()
	# الإحصائيات
	var stats := _panel(h)
	var total := maxf(m.poss[0] + m.poss[1], 0.1)
	var rows := [["الاستحواذ %", roundi(m.poss[0] / total * 100), 100 - roundi(m.poss[0] / total * 100)],
		["التسديدات", m.shot_n[0], m.shot_n[1]], ["على المرمى", m.target_n[0], m.target_n[1]], ["تصديات", m.save_n[0], m.save_n[1]],
		["تمريرات صحيحة", m.pass_n[0], m.pass_n[1]], ["ركنيات", m.corners[0], m.corners[1]], ["أخطاء", m.fouls[0], m.fouls[1]], ["تسلل", m.off_n[0], m.off_n[1]], ["إنذارات", m.yellow_n[0], m.yellow_n[1]], ["طرد", m.red_n[0], m.red_n[1]]]
	var top := HBoxContainer.new()
	stats.add_child(top)
	_text(top, "تقييم الفريق %.1f" % _team_avg(list, 1), 17, MINT)
	_text(top, "تقييم الفريق %.1f" % _team_avg(list, 0), 17, MINT)
	for r in rows:
		var line := HBoxContainer.new()
		stats.add_child(line)
		_text(line, str(r[2]), 17).custom_minimum_size.x = 46
		var cmp := Control.new()
		cmp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cmp.custom_minimum_size.y = 32
		line.add_child(cmp)
		_text(line, str(r[1]), 17).custom_minimum_size.x = 46
		for l in [line.get_child(0), line.get_child(2)]:
			l.size_flags_horizontal = Control.SIZE_FILL
		var label: String = r[0]
		var home: float = r[1]
		var away: float = r[2]
		var font: Font = load("res://fonts/ui.tres")
		cmp.draw.connect(func():
			var w := cmp.size.x / 2.0
			var sum := maxf(home + away, 1.0)
			cmp.draw_string(font, Vector2(0, 18), label, HORIZONTAL_ALIGNMENT_CENTER, cmp.size.x, 15, Color.WHITE)
			cmp.draw_rect(Rect2(0, 23, cmp.size.x, 6), Color(1, 1, 1, 0.1))
			cmp.draw_rect(Rect2(w - w * away / sum, 23, w * away / sum, 6), cols[1].lightened(0.15))
			cmp.draw_rect(Rect2(w, 23, w * home / sum, 6), cols[0].lightened(0.15)))

func _ratings(h: Node) -> void:
	var list: Array = m.ratings()
	for side in [1, 0]:
		var v := _panel(h)
		_text(v, "%s  •  %.1f" % [m.cfg.teams[side].name, _team_avg(list, side)], 19, MINT)
		var sc := ScrollContainer.new()
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		v.add_child(sc)
		var rows := VBoxContainer.new()
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rows.add_theme_constant_override("separation", 2)
		sc.add_child(rows)
		for p in list.filter(func(x): return x.side == side):
			var line := HBoxContainer.new()
			line.custom_minimum_size.y = 36
			rows.add_child(line)
			var val := _text(line, "%.1f" % p.rating, 18, Ring.color_of(int(p.rating * 10.0)))
			val.size_flags_horizontal = Control.SIZE_FILL
			val.custom_minimum_size.x = 56
			var goals: int = m.goal_log.filter(func(g): return g[1] == p.name).size()
			var assists: int = m.goal_log.filter(func(g): return g[2] == p.name).size()
			var extra := _text(line, ("⚽".repeat(goals) + (" صناعة %d" % assists if assists else "")), 14, GOLD)
			extra.size_flags_horizontal = Control.SIZE_FILL
			extra.custom_minimum_size.x = 110
			_text(line, p.name, 17, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
			line.add_child(Avatar.make(p.name, m.cfg.teams[side].color, 34))

func _heat(h: Node) -> void:
	for side in [1, 0]:
		var v := _panel(h)
		_text(v, str(m.cfg.teams[side].name), 19, MINT)
		var pitch := Control.new()
		pitch.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(pitch)
		_text(v, "اتجاه الهجوم ←" if side == 1 else "اتجاه الهجوم →", 14, MUTED)
		var grid: PackedFloat32Array = m.heat[side] if not m.heat.is_empty() else PackedFloat32Array()
		var flip: bool = side == 1
		pitch.draw.connect(func():
			var w := minf(pitch.size.x, pitch.size.y * 1.54)
			var hh := w / 1.54
			var at := Vector2((pitch.size.x - w) / 2.0, (pitch.size.y - hh) / 2.0)
			pitch.draw_rect(Rect2(at, Vector2(w, hh)), Color("#14512c"))
			if not grid.is_empty():
				var top := 0.001
				for x in grid:
					top = maxf(top, x)
				var cell := Vector2(w / m.HEAT_W, hh / m.HEAT_H)
				for gy in m.HEAT_H:
					for gx in m.HEAT_W:
						var k := sqrt(grid[gy * m.HEAT_W + gx] / top)
						if k < 0.06:
							continue
						var px: int = m.HEAT_W - 1 - gx if flip else gx
						var py: int = m.HEAT_H - 1 - gy if flip else gy
						var mid := at + cell * Vector2(px + 0.5, py + 0.5)
						var col := Color.from_hsv(lerpf(0.33, 0.0, clampf(k * 1.25, 0.0, 1.0)), 0.95, 1.0)
						for ring in 3: # حواف ناعمة
							pitch.draw_circle(mid, cell.x * (1.4 - ring * 0.4), Color(col, k * 0.2))
			var line := Color(1, 1, 1, 0.6)
			pitch.draw_rect(Rect2(at, Vector2(w, hh)), line, false, 2.0)
			pitch.draw_line(at + Vector2(w / 2, 0), at + Vector2(w / 2, hh), line, 2.0)
			pitch.draw_arc(at + Vector2(w / 2, hh / 2), hh * 0.14, 0, TAU, 32, line, 2.0)
			for s in [0.0, 1.0]:
				pitch.draw_rect(Rect2(at + Vector2((w - w * 0.157) * s, hh * 0.2), Vector2(w * 0.157, hh * 0.6)), line, false, 2.0))
