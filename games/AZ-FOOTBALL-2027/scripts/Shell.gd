class_name Shell
extends RefCounted
## الإطار العام: الشريط العلوي والقوايم الجانبية

static func round_btn(ui: Node, parent: Node, icon: String, cb: Callable, s := 56.0) -> Button:
	var b: Button = ui.button("", cb, parent)
	b.custom_minimum_size = Vector2(s, s)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = ui._sb(Color("#0b1426") if st != "pressed" else Color("#2ff0a8"), Color(1, 1, 1, 0.3))
		sb.set_corner_radius_all(int(s / 2))
		b.add_theme_stylebox_override(st, sb)
	var ic := Icon.make(icon, Color.WHITE, s * 0.5)
	ic.position = Vector2(s, s) * 0.25
	b.add_child(ic)
	return b

static func chip(parent: Node, icon: String, value: String, col: Color) -> void:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#070d1a")
	sb.border_color = Color(0.18, 0.94, 0.66, 0.45)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 14
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.custom_minimum_size.y = 44
	parent.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	var ic := Icon.make(icon, col, 28)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", 19)
	h.add_child(l)

static func top_bar(ui: Node, bg: Control) -> void:
	var c: Dictionary = Game.career
	var bar := MarginContainer.new()
	bg.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 72
	for side in ["left", "right"]:
		bar.add_theme_constant_override("margin_" + side, 20)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	bar.add_child(h)
	round_btn(ui, h, "menu", func(): drawer(ui), 52)
	round_btn(ui, h, "back", ui.hub, 52)
	var club: Dictionary = Game.my_club()
	var cr := Crest.make(club.name, club.color, 50)
	cr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(cr)
	var nm := Label.new()
	nm.text = str(club.name)
	nm.clip_text = true
	nm.custom_minimum_size.x = 250
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nm.add_theme_font_size_override("font_size", 19)
	h.add_child(nm)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	if c.role == "manager":
		chip(h, "bolt", str(c.morale), Color("#52c7ff"))
		chip(h, "shield", "%d%%" % c.trust, Color("#ffc857"))
		chip(h, "cash", "%d م" % c.budget, Color("#2ff0a8"))
	else:
		chip(h, "bolt", "%d%%" % c.energy, Color("#52c7ff"))
		chip(h, "person", str(Game.me().rating), Color("#ffc857"))
		chip(h, "cash", "%d ألف" % Game.me().money, Color("#2ff0a8"))
	var go: Button = ui.button("استمرار  ›\n" + Press.date(c.season, int(c.round)), func(): Dash.advance(ui), h)
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	go.custom_minimum_size = Vector2(230, 58)
	go.add_theme_font_size_override("font_size", 16)
	ui.primary(go).custom_minimum_size.y = 58
	go.add_theme_font_size_override("font_size", 16)

static func sections(ui: Node, key: String) -> Array:
	var manager: bool = Game.career.role == "manager"
	match key:
		"team":
			var out := [["squad", "team", "الفريق", func(): Tables.squad_list(ui)]]
			if manager:
				out.append(["lineup", "tactics", "التشكيلة", ui.squad])
				out.append(["contracts", "news", "العقود", ui.contracts])
			return out
		"league":
			return [["table", "trophy", "الجداول", ui.table], ["stats", "chart", "إحصائيات", ui.scorers], ["calendar", "calendar", "التقويم", func(): Tables.calendar(ui)], ["round", "stadium", "الجولة", func(): Screens.fixtures(ui)]]
		"transfers":
			return [["market", "search", "بحث", ui.market], ["explore", "globe", "كل الأندية", func(): Career.explore(ui)]] + ([["sell", "transfer", "بيع وإعارة", ui.my_players]] if manager else [["offers", "news", "العروض", ui.offers]])
		"club":
			var out := [["city", "stadium", "المرافق", func(): City.open(ui)]]
			if manager:
				out.append(["finance", "coins", "المالية", ui.finances])
				out.append(["requests", "person", "طلباتي", ui.requests])
			return out
	return []

static func rail(ui: Node, key: String, active: String) -> void:
	if not ui.in_career:
		return
	var bg: Control = ui.layer.get_child(0)
	(bg.get_child(0) as ScrollContainer).offset_left = 112
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.04, 0.09, 0.9)
	panel.add_theme_stylebox_override("panel", sb)
	bg.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	panel.offset_top = 74
	panel.offset_right = 112
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	for it in sections(ui, key):
		var on: bool = it[0] == active
		var b: Button = ui.button("", it[3], v)
		b.custom_minimum_size = Vector2(112, 92)
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		var col := Color("#2ff0a8") if on else Color("#66739a")
		var ic := Icon.make(it[1], col, 44)
		ic.position = Vector2(34, 14)
		b.add_child(ic)
		var l := Label.new()
		l.text = it[2]
		l.position = Vector2(0, 62)
		l.size = Vector2(112, 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 15)
		l.add_theme_color_override("font_color", col)
		b.add_child(l)

## القايمة اللي بتفتح من زرار ≡
static func drawer(ui: Node) -> void:
	var bg: Control = ui.layer.get_child(0)
	var veil := Button.new()
	veil.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0.6)
		veil.add_theme_stylebox_override(st, sb)
	bg.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.pressed.connect(veil.queue_free)
	var panel := PanelContainer.new()
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color("#0a1224")
	psb.border_color = Color("#2ff0a8")
	psb.border_width_right = 3
	panel.add_theme_stylebox_override("panel", psb)
	veil.add_child(panel)
	panel.position = Vector2(-340, 0)
	panel.size = Vector2(330, veil.get_viewport_rect().size.y)
	panel.create_tween().tween_property(panel, "position:x", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var sc := ScrollContainer.new()
	panel.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	sc.add_child(v)
	var manager: bool = Game.career.role == "manager"
	var owner_: bool = manager and Game.is_owner()
	var items := [["home", "نظرة عامة", ui.hub], ["team", "الفريق", func(): Tables.squad_list(ui)]]
	if owner_:
		items.append(["board", "مكتب الرئيس", func(): President.office(ui)])
	elif manager:
		items.append(["tactics", "التكتيكات", ui.squad])
	items += [["shield", "النادي", func(): City.open(ui)], ["transfer", "انتقالات", ui.market], ["globe", "استكشف الأندية", func(): Career.explore(ui)], ["person", Game.board_title() if owner_ else ("المدير الفني" if manager else "مسيرتي"), ui.my_page],
		["trophy", "المسابقات", ui.table], ["person", "ترتيب المدربين", func(): President.ranking(ui)], ["news", "الصحافة", func(): ui.press(0)], ["globe", "أخبار العالم", func(): Screens.world(ui)], ["news", "قناة الأخبار", func(): Screens.channel(ui)], ["news", "صندوق الوارد", func(): Screens.inbox(ui)], ["calendar", "مباريات الجولة", func(): Screens.fixtures(ui)], ["gift", "المكافآت اليومية", func(): Dash.rewards(ui)], ["globe", "القائمة الرئيسية", ui.main_menu]]
	for it in items:
		var b: Button = ui.button("", it[2], v)
		b.custom_minimum_size.y = 56
		for st in ["normal", "hover", "pressed"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color("#2ff0a8") if st == "pressed" else Color(1, 1, 1, 0.03)
			b.add_theme_stylebox_override(st, sb)
		var ic := Icon.make(it[0], Color("#2ff0a8"), 30)
		ic.position = Vector2(272, 13)
		b.add_child(ic)
		var l := Label.new()
		l.text = it[1]
		l.position = Vector2(20, 10)
		l.size = Vector2(236, 36)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.text_direction = Control.TEXT_DIRECTION_RTL
		l.add_theme_font_size_override("font_size", 21)
		b.add_child(l)
