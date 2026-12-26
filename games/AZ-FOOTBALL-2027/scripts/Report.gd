class_name Report
extends Control
## تقرير نهاية المباراة: النتيجة والهدافين، أفضل لاعب، الإحصائيات، التقييمات، الخريطة الحرارية

signal done

const MINT := Color("#2ff0a8")
const GOLD := Color("#ffc857")
const MUTED := Color("#8f9bbd")

var m: Node
var final_score: Array = [0, 0]
var simulated := false
var body: Control
var tabs: Array[Button] = []
var cols: Array = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in 2:
		cols.append(Color(m.cfg.teams[side].color))
	var bg := Look.make("bg")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var block := Control.new() # يمنع اللمس يعدي للملعب
	block.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(block)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 40
	v.offset_right = -40
	v.offset_top = 10
	v.offset_bottom = -10
	_header(v)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 0)
	v.add_child(bar)
	var names := ["الخريطة الحرارية", "التقييمات", "ملخص المباراة"]
	for i in 3:
		var tab := 2 - i
		var b := _button(names[i], func(): show_tab(tab), bar)
		b.set_meta("tab", tab)
		tabs.append(b)
	body = Control.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var go := _button("متابعة  ›", func(): done.emit(), v)
	var sb := StyleBoxFlat.new()
	sb.bg_color = MINT
	sb.set_corner_radius_all(12)
	for st in ["normal", "hover", "pressed"]:
		go.add_theme_stylebox_override(st, sb)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		go.add_theme_color_override(k, Color("#14112e"))
	show_tab(0)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)

func _button(t: String, cb: Callable, parent: Node) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 46
	b.add_theme_font_size_override("font_size", 19)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _text(parent: Node, t: String, size_px := 18, c := Color.WHITE, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Dash.line(parent, t, size_px, c, align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

func _panel(parent: Node) -> VBoxContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.065, 0.12, 0.94)
	sb.border_color = Color(0.55, 0.75, 0.9, 0.24)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	p.add_child(v)
	return v

# التطبيق من اليمين: فريق أصحاب الأرض على اليمين
func _header(parent: Node) -> void:
	var h := HBoxContainer.new()
	h.custom_minimum_size.y = 150
	parent.add_child(h)
	for i in 3:
		if i == 1:
			var mid := VBoxContainer.new()
			mid.custom_minimum_size.x = 260
			h.add_child(mid)
			_text(mid, "انتهت المباراة", 16, MINT)
			var sc := _text(mid, "%d  -  %d" % [final_score[1], final_score[0]], 72, Color.WHITE)
			sc.clip_text = false
			sc.add_theme_font_override("font", load("res://fonts/bold.tres"))
			if simulated:
				_text(mid, "باقي المباراة اتحسب بالمحاكاة", 13, MUTED)
			continue
		var side := 1 if i == 0 else 0
		var team: Dictionary = m.cfg.teams[side]
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 0)
		h.add_child(col)
		var cr := Crest.make(team.name, team.color, 64)
		cr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(cr)
		_text(col, str(team.name), 21)
		var scorers := {}
		for g in m.goal_log:
			if g[0] == side and g[1] != "":
				scorers[g[1]] = scorers.get(g[1], []) + [("%d'" % g[3]) if g.size() > 3 else ""]
		for n in scorers.keys().slice(0, 3):
			_text(col, "⚽ %s  %s" % [n, " ".join(scorers[n])], 14, GOLD)

func show_tab(i: int) -> void:
	for b in tabs:
		var on: bool = b.get_meta("tab") == i
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.045, 0.085, 0.16, 0.96)
		sb.border_color = MINT if on else Color(MINT, 0.3)
		sb.border_width_bottom = 5 if on else 1
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, sb)
	for c in body.get_children():
		c.queue_free()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	body.add_child(h)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	[_summary, _ratings, _heat][i].call(h)

func _team_avg(list: Array, side: int) -> float:
	var mine := list.filter(func(p): return p.side == side)
	if mine.is_empty():
		return 6.0
	return mine.reduce(func(a, p): return a + p.rating, 0.0) / mine.size()

func _summary(h: Node) -> void:
	var list: Array = m.ratings()
	# أفضل لاعب
	var star := _panel(h)
	star.get_parent().size_flags_stretch_ratio = 0.55
	_text(star, "أفضل لاعب في المباراة", 18, GOLD)
	var best: String = m.man_of_match()
	if best == "" and not list.is_empty():
		best = list[0].name
	var found := list.filter(func(p): return p.name == best)
	if not found.is_empty():
		var p: Dictionary = found[0]
		var av := Avatar.make(p.name, m.cfg.teams[p.side].color, 110)
		av.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		star.add_child(av)
		_text(star, p.name, 23)
		_text(star, str(m.cfg.teams[p.side].name), 15, MUTED)
		_text(star, "%.1f" % p.rating, 40, MINT)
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
