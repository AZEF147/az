class_name Menu
extends RefCounted
## القائمة الرئيسية: اللاعيبة على الشمال والأزرار على اليمين

static func show(ui: Node) -> void:
	ui.screen("")
	var bg: Control = ui.layer.get_child(0)
	var view: Vector2 = bg.get_viewport_rect().size
	Game.pick_slot()
	var has := Game.load_career()
	if not has:
		Game.career = {}
	var left := minf(view.x * 0.29, 380.0)
	var shirt := Color(Game.my_club().color) if has else Color("#1b2a4a")
	var me := Appearance.view(shirt.darkened(0.55), true) # إنت ببدلتك
	bg.add_child(me)
	me.position = Vector2(0, 30)
	me.size = Vector2(left, view.y - 150)
	var logo := TextureRect.new()
	logo.texture = load("res://art/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.size = Vector2(left - 30, 130)
	logo.position = Vector2(16, view.y - 156)
	bg.add_child(logo)
	var sign := PlayerCard._text("Az future studio", 16, Color("#57d7ff"))
	sign.position = Vector2(24, view.y - 28)
	sign.size = Vector2(300, 24)
	bg.add_child(sign)
	var x := left + 8.0
	var wide := view.x - x - 18.0
	var top := 44.0
	if has:
		var go: Button = ui.button("استمرار مسيرتك  ‹  %s" % Game.my_club().name, ui.hub, bg)
		ui.primary(go)
		go.position = Vector2(x, top)
		go.size = Vector2(wide, 62)
		go.add_theme_font_size_override("font_size", 25)
		var crest := Crest.make(Game.my_club().name, Game.my_club().color, 48)
		crest.position = Vector2(14, 7)
		crest.size = Vector2(48, 48)
		go.add_child(crest)
		top += 72.0
	var look := func(suit: bool, next: Callable): Appearance.page(ui, suit, next, ui.main_menu)
	# مفيش خانة فاضية: لازم تمسح مسيرة بإيدك قبل ما تبدأ جديدة
	var fresh := func(go: Callable):
		if Game.free_slot() >= 0:
			go.call()
		else:
			Careers.page(ui, "الخمس خانات مليانين. امسح مسيرة عشان تبدأ جديدة.")
	var cards := [
		["player", "مسيرة لاعب", func(): fresh.call(func(): look.call(false, ui.create_player))],
		["keeper", "مسيرة حارس", func(): fresh.call(func(): look.call(false, func(): ui.create_player("GK")))],
		["manager", "مسيرة مدرب", func(): fresh.call(func(): look.call(true, func(): ui.choose_league("manager")))],
		["president", "مالك أو رئيس", func(): fresh.call(func(): President.choose(ui, look))],
		["referee", "مسيرة حكم", func(): look.call(false, func(): RefCareer.page(ui))],
		["friendly", "مباراة ودية", ui.friendly],
		["events", "أحداث وبطولات", func(): Arena.page(ui)],
		["world", "كأس العالم", ui.choose_nation]]
	var gap := 12.0
	var cell := Vector2((wide - gap * 3) / 4.0, (view.y - top - 92.0 - gap) / 2.0)
	cell.y = minf(cell.y, 270.0)
	for i in cards.size(): # من اليمين للشمال
		var at := Vector2(x + (3 - i % 4) * (cell.x + gap), top + (i / 4) * (cell.y + gap))
		_card(ui, bg, cards[i][0], cards[i][1], cards[i][2], Rect2(at, cell), i)
	var low := HBoxContainer.new()
	low.layout_direction = Control.LAYOUT_DIRECTION_RTL
	low.add_theme_constant_override("separation", 12)
	bg.add_child(low)
	low.position = Vector2(x, view.y - 72)
	low.size = Vector2(wide, 58)
	ui.button("مسيراتي  %d/%d" % [Game.used_slots(), Game.SLOTS], func(): Careers.page(ui), low)
	ui.button("الإعدادات", func(): Settings.page(ui), low)
	ui.button("شكلي", func(): Appearance.page(ui, true, ui.main_menu, ui.main_menu), low)
	ui.button("العب مع صاحبك", func(): Lobby.page(ui), low)
	ui.button("مودي", func(): Mods.page(ui), low)
	ui.button("الأخبار", func():
		if has:
			ui.news_screen(), low).disabled = not has
	var note := Label.new()
	note.text = ui.news_line
	note.position = Vector2(30, 12)
	note.size = Vector2(view.x - 60, 30)
	note.clip_text = true
	note.add_theme_font_size_override("font_size", 17)
	note.add_theme_color_override("font_color", Color("#ffc857"))
	bg.add_child(note)

## زرار عليه صورة من اللعبة، بيدخل بحركة ناعمة
static func _card(ui: Node, parent: Control, art: String, title: String, cb: Callable, rect: Rect2, i: int) -> void:
	var b: Button = ui.button("", cb, parent)
	b.position = rect.position
	b.size = rect.size
	var pic := TextureRect.new()
	pic.texture = load("res://art/menu_%s.png" % art)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.position = Vector2(4, 4)
	pic.size = rect.size - Vector2(8, 8)
	b.add_child(pic)
	var strip := ColorRect.new()
	strip.color = Color(0.02, 0.03, 0.09, 0.84)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.position = Vector2(4, rect.size.y - 50)
	strip.size = Vector2(rect.size.x - 8, 46)
	b.add_child(strip)
	var hue := Color(["#2979ff", "#ffb300", "#00c853", "#ff3d71", "#aa66ff", "#00c6d7", "#ff6d00", "#ffd600"][i % 8])
	strip.color = Color(hue.darkened(0.6), 0.9)
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(hue, 0.35)
		sb.border_color = hue
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(16)
		sb.shadow_color = Color(hue, 0.45)
		sb.shadow_size = 9
		b.add_theme_stylebox_override(st, sb)
	var edge := ColorRect.new()
	edge.color = hue
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.position = Vector2(4, rect.size.y - 52)
	edge.size = Vector2(rect.size.x - 8, 3)
	b.add_child(edge)
	var l := PlayerCard._text(title, 24, Color.WHITE)
	l.position = strip.position
	l.size = strip.size
	b.add_child(l)
	b.modulate.a = 0.0
	b.create_tween().tween_property(b, "modulate:a", 1.0, 0.2).set_delay(i * 0.035)
	# الصورة بتتحرك على هادي: تقرّب وتبعد، وكل كارت في وقت مختلف
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.position = pic.position
	clip.size = pic.size
	b.add_child(clip)
	b.move_child(clip, 0)
	pic.reparent(clip, false)
	pic.position = Vector2.ZERO
	pic.pivot_offset = pic.size / 2.0
	var move := pic.create_tween().set_loops()
	move.tween_interval(i * 0.4)
	move.tween_property(pic, "scale", Vector2(1.09, 1.09), 2.6).set_trans(Tween.TRANS_SINE)
	move.tween_property(pic, "scale", Vector2.ONE, 2.6).set_trans(Tween.TRANS_SINE)
