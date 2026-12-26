class_name PreMatch
extends Control
## لوحة بداية المباراة: شعار كل فريق وتشكيلته

static func make(cfg: Dictionary, squads: Array) -> PreMatch:
	var p := PreMatch.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bold: Font = load("res://fonts/bold.tres")
	var text := func(parent: Node, t: String, size_: int, c: Color, strong := false) -> Label:
		var l := Label.new()
		l.text = t
		l.add_theme_font_size_override("font_size", size_)
		l.add_theme_color_override("font_color", c)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if strong:
			l.add_theme_font_override("font", bold)
		parent.add_child(l)
		return l
	var panel := func(c: Color) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.03, 0.05, 0.11, 0.9)
		sb.border_color = c
		sb.border_width_top = 5
		sb.set_corner_radius_all(12)
		sb.set_content_margin_all(12)
		return sb
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 30
	row.offset_right = -30
	row.offset_top = 116
	row.offset_bottom = -100
	row.add_theme_constant_override("separation", 220)
	p.add_child(row)
	for side in 2:
		var team: Dictionary = cfg.teams[side]
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_stylebox_override("panel", panel.call(Color(team.color)))
		row.add_child(box)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		box.add_child(v)
		var head := HBoxContainer.new()
		head.alignment = BoxContainer.ALIGNMENT_CENTER
		head.add_theme_constant_override("separation", 12)
		v.add_child(head)
		head.add_child(Crest.make(team.name, team.color, 64))
		var names := VBoxContainer.new()
		names.add_theme_constant_override("separation", -4)
		head.add_child(names)
		text.call(names, team.name, 22, Color.WHITE, true)
		text.call(names, str(team.get("formation", "4-4-2")), 16, Color("#c8ff2e"))
		for i in squads[side].size():
			var d: Dictionary = squads[side][i]
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 10)
			v.add_child(line)
			var rating: Label = text.call(line, str(int(d.rating)), 15, Color("#8fa0c4"))
			rating.custom_minimum_size.x = 30
			var n: Label = text.call(line, d.name, 16, Color("#ffd54a") if d.has("me") else Color.WHITE)
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			n.clip_text = true
			var num: Label = text.call(line, str(Stadium.NUMBERS[i]), 16, Color("#c8ff2e"), true)
			num.custom_minimum_size.x = 30
	var vs: Label = text.call(p, "التشكيلة", 26, Color.WHITE, true)
	vs.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	vs.grow_horizontal = Control.GROW_DIRECTION_BOTH
	return p
