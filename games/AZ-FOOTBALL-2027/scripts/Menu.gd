class_name Menu
extends RefCounted
## القائمة الرئيسية: اللاعيبة على الشمال والأزرار على اليمين

static func show(ui: Node) -> void:
	ui.screen("")
	var bg: Control = ui.layer.get_child(0)
	var view: Vector2 = bg.get_viewport_rect().size
	var has := Game.load_career()
	var art := MenuPlayers.new()
	art.shirt = Color(Game.my_club().color) if has else Color("#2f6bff")
	bg.add_child(art)
	art.position = Vector2(20, 40)
	art.size = Vector2(view.x * 0.55, view.y - 200)
	var logo := TextureRect.new()
	logo.texture = load("res://art/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.size = Vector2(500, 196)
	logo.position = Vector2(36, view.y - 214)
	bg.add_child(logo)
	var sign := PlayerCard._text("Az future studio", 16, Color("#57d7ff"))
	sign.position = Vector2(44, view.y - 28)
	sign.size = Vector2(300, 24)
	bg.add_child(sign)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 7)
	bg.add_child(side)
	side.position = Vector2(view.x - 450, 48)
	side.size = Vector2(410, 0)
	if has:
		_entry(ui, side, "استمرار", "next", ui.hub, Crest.make(Game.my_club().name, Game.my_club().color, 54))
	_entry(ui, side, "مسيرة لاعب", "person", ui.create_player)
	_entry(ui, side, "مسيرة مدير فني", "tactics", func(): ui.choose_league("manager"))
	_entry(ui, side, "مسيرة رئيس نادي", "trophy", func(): ui.choose_league("president"))
	_entry(ui, side, "أحداث وبطولات", "news", func(): Arena.page(ui))
	_entry(ui, side, "كأس العالم", "trophy", ui.choose_nation)
	_entry(ui, side, "مباراة ودية", "stadium", ui.friendly)
	var low := HBoxContainer.new()
	low.add_theme_constant_override("separation", 12)
	bg.add_child(low)
	low.position = Vector2(view.x - 450, view.y - 84)
	var versus: Button = ui.button("العب مع صاحبك", func(): Lobby.page(ui), low)
	ui.primary(versus)
	versus.custom_minimum_size = Vector2(170, 56)
	Shell.round_btn(ui, low, "gear", func(): Settings.page(ui))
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

static func _entry(ui: Node, parent: Node, t: String, icon: String, cb: Callable, extra: Control = null) -> void:
	var b: Button = ui.button("", cb, parent)
	b.custom_minimum_size = Vector2(410, 70)
	var ic := Icon.make(icon, Color("#2ff0a8"), 42)
	ic.position = Vector2(26, 14)
	b.add_child(ic)
	var l := PlayerCard._text(t, 27, Color.WHITE)
	l.position = Vector2(80, 12)
	l.size = Vector2(250, 46)
	b.add_child(l)
	if extra:
		extra.position = Vector2(336, 8)
		extra.size = Vector2(54, 54)
		b.add_child(extra)
