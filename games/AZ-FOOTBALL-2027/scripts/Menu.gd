class_name Menu
extends RefCounted
## القائمة الرئيسية: اللاعيبة على الشمال والأزرار على اليمين

static func show(ui: Node) -> void:
	ui.screen("")
	var bg: Control = ui.layer.get_child(0)
	var view: Vector2 = bg.get_viewport_rect().size
	var has := Game.load_career()
	var ghost := Label.new()
	ghost.text = "AZ\nFOOTBALL"
	ghost.position = Vector2(-10, 40)
	ghost.add_theme_font_override("font", load("res://fonts/bold.tres"))
	ghost.add_theme_font_size_override("font_size", 190)
	ghost.add_theme_color_override("font_color", Color(1, 1, 1, 0.07))
	ghost.add_theme_constant_override("line_spacing", -90)
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(ghost)
	var art := MenuPlayers.new()
	art.shirt = Color(Game.my_club().color) if has else Color("#2f6bff")
	bg.add_child(art)
	art.position = Vector2(20, 40)
	art.size = Vector2(view.x * 0.55, view.y - 130)
	var bold: Font = load("res://fonts/bold.tres")
	var word := Label.new()
	word.text = "AZ FOOTBALL"
	word.position = Vector2(46, view.y - 190)
	word.add_theme_font_override("font", bold)
	word.add_theme_font_size_override("font_size", 74)
	word.add_theme_color_override("font_outline_color", Color("#05070f"))
	word.add_theme_constant_override("outline_size", 12)
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(word)
	var year := Label.new()
	year.text = "  2027  "
	year.position = Vector2(52, view.y - 88)
	year.add_theme_font_override("font", bold)
	year.add_theme_font_size_override("font_size", 46)
	year.add_theme_color_override("font_color", Color("#1a0f4a"))
	var yb := StyleBoxFlat.new()
	yb.bg_color = Color("#2ff0a8")
	year.add_theme_stylebox_override("normal", yb)
	year.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(year)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 12)
	bg.add_child(side)
	side.position = Vector2(view.x - 450, 56)
	side.size = Vector2(410, 0)
	if has:
		_entry(ui, side, "استمرار", "next", ui.hub, Crest.make(Game.my_club().name, Game.my_club().color, 54))
	_entry(ui, side, "مسيرة لاعب", "person", ui.create_player)
	_entry(ui, side, "مسيرة مدير فني", "tactics", func(): ui.choose_league("manager"))
	_entry(ui, side, "كأس العالم", "trophy", ui.choose_nation)
	_entry(ui, side, "مباراة ودية", "stadium", ui.friendly)
	var low := HBoxContainer.new()
	low.add_theme_constant_override("separation", 12)
	bg.add_child(low)
	low.position = Vector2(view.x - 450, view.y - 84)
	var versus: Button = ui.button("العب مع صاحبك", func(): Lobby.page(ui), low)
	ui.primary(versus)
	versus.custom_minimum_size = Vector2(170, 56)
	var online: Button = ui.button("الترتيب والحفظ", ui.online, low)
	online.custom_minimum_size = Vector2(150, 56)
	Shell.round_btn(ui, low, "gear", func():
		var sizes := [0.85, 1.0, 1.15]
		Game.settings.btn = sizes[(sizes.find(snappedf(Game.settings.btn, 0.01)) + 1) % 3]
		Game.save_settings()
		ui.news_line = "حجم أزرار اللعب: " + {0.85: "صغير", 1.0: "وسط", 1.15: "كبير"}[snappedf(Game.settings.btn, 0.01)]
		show(ui))
	Shell.round_btn(ui, low, "news", func():
		if has:
			ui.news_screen())
	var note := Label.new()
	note.text = ui.news_line
	note.position = Vector2(30, 12)
	note.size = Vector2(view.x - 500, 30)
	note.clip_text = true
	note.add_theme_font_size_override("font_size", 17)
	note.add_theme_color_override("font_color", Color("#ffc857"))
	bg.add_child(note)
	var note_ref: WeakRef = weakref(note)
	if not ui.news_line and DisplayServer.get_name() != "headless":
		Cloud.call_api(ui, "/v1/config", null, func(d):
			if d.has("message"):
				ui.news_line = str(d.message).left(90)
				if note_ref.get_ref():
					note_ref.get_ref().text = ui.news_line)

static func _entry(ui: Node, parent: Node, t: String, icon: String, cb: Callable, extra: Control = null) -> void:
	var b: Button = ui.button("", cb, parent)
	b.custom_minimum_size = Vector2(410, 90)
	var ic := Icon.make(icon, Color("#2ff0a8"), 42)
	ic.position = Vector2(26, 24)
	b.add_child(ic)
	var l := PlayerCard._text(t, 27, Color.WHITE)
	l.position = Vector2(80, 22)
	l.size = Vector2(250, 46)
	b.add_child(l)
	if extra:
		extra.position = Vector2(336, 18)
		extra.size = Vector2(54, 54)
		b.add_child(extra)
