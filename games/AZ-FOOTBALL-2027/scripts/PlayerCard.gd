class_name PlayerCard
extends Button
## كارت لاعب: صورة، تقييم، مركز بلونه، دور وخط طاقة

const POS_COL := {"GK": Color("#ffb020"), "DF": Color("#2f8cff"), "MF": Color("#19c98a"), "FW": Color("#ff4f7b")}

static func make(d: Dictionary, shirt: String, energy := -1.0, chosen := false, compact := false) -> PlayerCard:
	var b := PlayerCard.new()
	var col: Color = POS_COL[d.pos]
	b.focus_mode = Control.FOCUS_NONE
	b.clip_contents = true
	b.custom_minimum_size = Vector2(0, 68 if compact else 76)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#2a2358") if st != "pressed" else Color("#3d3484")
		if chosen:
			sb.bg_color = Color("#14543f")
		sb.set_corner_radius_all(14)
		sb.border_color = Color("#2ff0a8") if chosen else col
		sb.set_border_width_all(3 if chosen else 0)
		sb.border_width_left = 7
		b.add_theme_stylebox_override(st, sb)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 12
	row.offset_right = -8
	row.add_theme_constant_override("separation", 6)
	b.add_child(row)
	var rating := _text(str(d.rating), 24 if compact else 28, Color("#ffe27a"))
	rating.custom_minimum_size.x = 34
	row.add_child(rating)
	if not compact:
		var face := Avatar.make(d.name, shirt, 54)
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(face)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	row.add_child(v)
	var parts: PackedStringArray = str(d.name).split(" ")
	v.add_child(_text(parts[parts.size() - 1] if compact else str(d.name), 16 if compact else 18, Color.WHITE))
	v.add_child(_text(str(d.get("role", Boss.ROLES[d.pos][0])) if compact else "%s • %s" % [Game.POS_AR[d.pos], d.get("role", Boss.ROLES[d.pos][0])], 13, col.lightened(0.25)))
	if energy >= 0.0:
		var bar := ProgressBar.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.max_value = 100
		bar.value = energy
		bar.show_percentage = false
		bar.custom_minimum_size.y = 8
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(1, 1, 1, 0.14)
		bg.set_corner_radius_all(4)
		var fill: StyleBoxFlat = bg.duplicate()
		fill.bg_color = Color("#2ff0a8") if energy > 65 else (Color("#ffc857") if energy > 40 else Color("#ff5d5d"))
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fill)
		v.add_child(bar)
	return b

static func _text(t: String, size_px: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", c)
	return l

## كارت مربع صغير: صورة وتقييم واسم ومركز (للملعب والدكة)
static func tile(d: Dictionary, shirt: String, chosen := false) -> PlayerCard:
	var b := PlayerCard.new()
	var col: Color = Tables.POS_COL[d.pos]
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.custom_minimum_size = Vector2(104, 104)
	b.size = Vector2(104, 104)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#14543f") if chosen else Color(0.04, 0.07, 0.13, 0.94)
		sb.set_corner_radius_all(10)
		sb.border_color = Color("#2ff0a8") if chosen else Color(1, 1, 1, 0.16)
		sb.set_border_width_all(3 if chosen else 1)
		b.add_theme_stylebox_override(st, sb)
	var face := Avatar.make(d.name, shirt, 56)
	face.position = Vector2(6, 4)
	face.size = Vector2(56, 56)
	b.add_child(face)
	var ring := Ring.make(int(d.rating), 38)
	ring.position = Vector2(62, 8)
	ring.size = Vector2(38, 38)
	b.add_child(ring)
	var parts: PackedStringArray = str(d.name).split(" ")
	var name_l := _text(parts[parts.size() - 1], 14, Color.WHITE)
	name_l.position = Vector2(2, 58)
	name_l.size = Vector2(100, 22)
	b.add_child(name_l)
	var pos := _text(Tables.POS_EN[d.pos], 14, col)
	pos.position = Vector2(2, 78)
	pos.size = Vector2(100, 18)
	b.add_child(pos)
	var bar := ColorRect.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.color = col
	bar.position = Vector2(10, 97)
	bar.size = Vector2(84, 4)
	b.add_child(bar)
	return b
