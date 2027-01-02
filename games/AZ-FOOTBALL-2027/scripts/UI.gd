extends Node
## كل القوائم والمشاهد

var layer: CanvasLayer
var box: VBoxContainer
var theme := Theme.new()
var cup := {}
var last_note := ""
var match_node: Node3D
var scene3d: Control

const ACCENT := Color("#2ff0a8")
const CYAN := Color("#52c7ff")
const PINK := Color("#ff6f91")
const GOLD := Color("#ffc857")
const MUTED := Color("#b9b4dc")
const INK := Color("#14112e")
const NAVY := Color(0.045, 0.085, 0.16, 0.96)
const EDGE := Color(0.18, 0.94, 0.66, 0.5)
var in_career := false
var rail_key := ""

## أزرار مستديرة ناعمة بظل خفيف
func _sb(bg: Color, border: Color, left := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(14)
	sb.corner_detail = 10
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.border_width_left = maxi(1, left)
	sb.border_width_bottom = 4 # حافة سفلية بتدي الزرار بروز
	sb.set_content_margin_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.28)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 4)
	sb.anti_aliasing = true
	return sb

func _ready() -> void:
	get_tree().quit_on_go_back = false
	theme.default_font = load("res://fonts/ui.tres")
	theme.default_font_size = 22
	theme.set_stylebox("normal", "Button", _sb(NAVY, EDGE))
	theme.set_stylebox("hover", "Button", _sb(NAVY.lightened(0.12), Color(ACCENT, 0.8)))
	theme.set_stylebox("pressed", "Button", _sb(ACCENT, ACCENT))
	theme.set_stylebox("disabled", "Button", _sb(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.06)))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_stylebox("normal", "LineEdit", _sb(Color(1, 1, 1, 0.09), Color(ACCENT, 0.6)))
	theme.set_color("font_pressed_color", "Button", INK)
	theme.set_color("font_hover_pressed_color", "Button", INK)
	if "--shots" in OS.get_cmdline_user_args():
		add_child(load("res://scripts/Shots.gd").new())
	Engine.max_fps = 30 # القوايم مش محتاجة ٦٠، وده بيقلل سخونة الموبايل
	title_screen()

var at_hub := false
var _ask: CanvasLayer

## زرار الرجوع أو سحبة جنب الشاشة: يرجع خطوة، وما يقفلش اللعبة من غير ما يسأل
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED: # مكالمة أو خرجت برّه: الماتش يقف لحد ما ترجع
		Game.save_settings()
		Game.save() # حفظ تلقائي لو خرجت من اللعبة
		if _live() and not is_instance_valid(_ask):
			_pause_ask()
	elif what == NOTIFICATION_OS_MEMORY_WARNING and Game.lite_level() < 3:
		# الموبايل مزنوق: نخفف قبل ما النظام يقفل اللعبة
		Game.settings.lite_level = Game.lite_level() + 1
		Game.save_settings()
		Game.apply_quality()

var _back_at := -10000

func _live() -> bool:
	return is_instance_valid(match_node) and not match_node.done

func _pause_ask() -> void:
	ask("الماتش متوقف", "كمّل اللعب", "خلّص الماتش بالمحاكاة", func(): match_node._skip())

func _toast(t: String) -> void:
	var c := CanvasLayer.new()
	c.layer = 60
	add_child(c)
	var l := Label.new()
	l.theme = theme
	l.text = t
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = 150
	get_tree().create_timer(1.5).timeout.connect(c.queue_free)

func go_back() -> void:
	if is_instance_valid(_ask):
		_close_ask()
		return
	if layer == null or not is_instance_valid(layer): # جوه الماتش
		if _live():
			var now := Time.get_ticks_msec()
			if now - _back_at > 1500: # إصبعك على العصاية بيسحب من جنب الشاشة: أول سحبة تنبيه بس
				_back_at = now
				_toast("اسحب تاني عشان توقف الماتش")
			else:
				_pause_ask()
		return
	var backs := layer.find_children("*", "Button", true, false).filter(func(b): return "رجوع" in b.text and b.is_visible_in_tree() and not b.disabled)
	if not backs.is_empty():
		backs[-1].pressed.emit()
	elif in_career and not at_hub:
		hub()
	elif in_career:
		main_menu()
	elif layer.find_children("*", "TextureRect", true, false).any(func(t): return t.texture and t.texture.resource_path == "res://art/logo.png"):
		ask("تخرج من اللعبة؟", "لأ، كمّل", "اخرج", func():
			Game.save_settings()
			get_tree().quit())
	else:
		main_menu()

## سؤال صغير فوق الشاشة
func ask(title: String, stay: String, leave: String, on_leave: Callable) -> void:
	_ask = CanvasLayer.new()
	_ask.layer = 50
	_ask.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_ask)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	shade.theme = theme
	_ask.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mid := CenterContainer.new()
	shade.add_child(mid)
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 460
	v.add_theme_constant_override("separation", 14)
	mid.add_child(v)
	label(v, title, 30)
	primary(button(stay, _close_ask, v))
	button(leave, func():
		_close_ask()
		on_leave.call(), v)
	if is_instance_valid(match_node) and not match_node.net:
		match_node.process_mode = Node.PROCESS_MODE_DISABLED

func _close_ask() -> void:
	if is_instance_valid(match_node):
		match_node.process_mode = Node.PROCESS_MODE_INHERIT
	if is_instance_valid(_ask):
		_ask.queue_free()
	_ask = null

## زر رئيسي بارز
func primary(b: Button, col := ACCENT) -> Button:
	b.add_theme_stylebox_override("normal", _sb(col, col))
	b.add_theme_stylebox_override("hover", _sb(col.lightened(0.2), Color.WHITE))
	b.add_theme_stylebox_override("pressed", _sb(Color.WHITE, col))
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, INK)
	b.add_theme_font_override("font", load("res://fonts/bold.tres"))
	b.custom_minimum_size.y = 62
	return b

# ---------- أدوات ----------
func _clear() -> void:
	if layer:
		layer.queue_free()
	layer = CanvasLayer.new()
	add_child(layer)
	at_hub = false
	scene3d = null
	tab_i = -1

func screen(title: String, sub := "", club := {}) -> void:
	_clear()
	var bg := Look.make("bg", Color(club.color) if club.has("color") else ACCENT)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.theme = theme
	layer.add_child(bg)
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(sc)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 26 if in_career else 70)
	for side in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 12)
	sc.add_child(m)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	m.add_child(box)
	if in_career:
		sc.offset_top = 74
		Shell.top_bar(self, bg)
	if title:
		var head := hbox()
		head.alignment = BoxContainer.ALIGNMENT_CENTER
		if club.has("color") and not in_career:
			head.add_child(Crest.make(club.name, club.color, 64))
		var v := VBoxContainer.new()
		head.add_child(v)
		label(v, title, 28 if in_career else 36, Color.WHITE, false).add_theme_font_override("font", load("res://fonts/bold.tres"))
		if sub:
			label(v, sub, 16, MUTED, false)
	box.modulate.a = 0.0
	box.create_tween().tween_property(box, "modulate:a", 1.0, 0.22)

## قايمة الأقسام على الشمال
func rail(key: String, active: String) -> void:
	Shell.rail(self, key, active)

func label(parent: Node, t: String, size := 22, color := Color.WHITE, wrap := true) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l

func text(t: String, size := 22, color := Color.WHITE) -> Label:
	return label(box, t, size, color)

func button(t: String, cb: Callable, parent: Node = null) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size.y = 54
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(cb)
	b.button_down.connect(func():
		b.pivot_offset = b.size / 2.0
		b.create_tween().tween_property(b, "scale", Vector2(0.96, 0.96), 0.07))
	b.button_up.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.12))
	if t != "": # أزرار ملونة: لون حسب الوظيفة
		var col := _tone(t)
		for st in ["normal", "hover"]:
			var sb := _sb(NAVY.lerp(col, 0.26 if st == "normal" else 0.45), col)
			sb.border_width_bottom = 5
			sb.border_width_top = 2
			b.add_theme_stylebox_override(st, sb)
		_dress(b, t, col)
	(parent if parent else box).add_child(b)
	return b

const GLYPH := {"tactics": "tactics", "talk": "news", "offers": "transfer", "jobs": "person", "market": "coins", "sell": "cash", "loan": "transfer", "keeper": "shield",
	"training": "cone", "agent": "person", "finance": "cash", "shop": "gift", "trophies": "trophy", "profile": "person", "goals": "chart", "phone": "news", "squad": "team",
	"office": "shield", "stadium": "stadium", "sponsors": "coins", "traits": "bolt", "requests": "news", "renew": "calendar"}

## لمعة فوق الزرار، وأيقونة جنب الكلام لو الزرار كبير
func _dress(b: Button, t: String, col: Color) -> void:
	var glyph := ""
	for a in ART:
		if t.contains(a[0]):
			glyph = GLYPH.get(a[1], "")
			break
	var icon: Icon = null
	if glyph:
		icon = Icon.make(glyph, col.lightened(0.35), 28)
		b.add_child(icon)
	b.draw.connect(func():
		var s := b.size
		var shine := PackedVector2Array([Vector2(14, 4), Vector2(s.x - 14, 4), Vector2(s.x - 26, s.y * 0.42), Vector2(26, s.y * 0.42)])
		if s.x > 60:
			b.draw_polygon(shine, PackedColorArray([Color(1, 1, 1, 0.11), Color(1, 1, 1, 0.11), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0)]))
		if icon:
			icon.visible = s.x > 230
			icon.size = Vector2(28, 28)
			icon.position = Vector2(18, (s.y - 28) / 2.0 - 1))

const TONES := [Color("#3d9bff"), Color("#b06cff"), Color("#ff8a3d"), Color("#2fd0a0"), Color("#ff5d8f"), Color("#ffc857")]

func _tone(t: String) -> Color:
	for a in ART:
		if t.contains(a[0]):
			return Color(a[2])
	return TONES[absi(t.hash()) % TONES.size()]

func hbox(parent: Node = null) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.layout_direction = Control.LAYOUT_DIRECTION_RTL
	h.add_theme_constant_override("separation", 14)
	(parent if parent else box).add_child(h)
	return h

func grid(cols: int, parent: Node = null) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.layout_direction = Control.LAYOUT_DIRECTION_RTL
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	(parent if parent else box).add_child(g)
	return g

func card(parent: Node, color := Color(0.035, 0.065, 0.12, 0.93)) -> VBoxContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(16)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 8
	sb.border_color = Color(0.55, 0.75, 0.9, 0.24)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	p.add_child(v)
	return v

func tile(parent: Node, t: String, icon: String, cb: Callable, h := 120.0, color := ACCENT) -> Button:
	var b := button("", cb, parent)
	b.custom_minimum_size.y = h
	var deep := color.darkened(0.45)
	b.add_theme_stylebox_override("normal", _sb(deep, Color(color, 0.9)))
	b.add_theme_stylebox_override("hover", _sb(deep.lightened(0.12), Color.WHITE))
	b.add_theme_stylebox_override("pressed", _sb(color, Color.WHITE))
	var ic := Look.make(icon, Color.WHITE)
	b.add_child(ic)
	ic.set_anchors_preset(Control.PRESET_CENTER_TOP)
	ic.offset_left = -h * 0.27
	ic.offset_right = h * 0.27
	ic.offset_top = h * 0.09
	ic.offset_bottom = h * 0.63
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 23)
	l.add_theme_font_override("font", load("res://fonts/bold.tres"))
	b.add_child(l)
	l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -52
	l.offset_bottom = -8
	return b

func club_button(parent: Node, club: Dictionary, t: String, cb: Callable) -> void:
	var b := button(t, cb, parent)
	b.custom_minimum_size.y = 64
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_font_size_override("font_size", 18)
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = theme.get_stylebox(st, "Button").duplicate()
		sb.content_margin_left = 60
		sb.content_margin_right = 60
		b.add_theme_stylebox_override(st, sb)
	var c := Crest.make(club.name, club.color, 46)
	c.position = Vector2(10, 9)
	b.add_child(c)

# ---------- القوائم ----------
func title_screen() -> void:
	in_career = false
	_clear()
	var intro := Intro.new()
	intro.theme = theme
	layer.add_child(intro)
	intro.start.connect(main_menu)

var news_line := ""
var net_link: NetLink

func main_menu() -> void:
	in_career = false
	Menu.show(self)
	Update.check(self)

func choose_league(role: String) -> void:
	Game.reset_world()
	screen("اختر الدوري", "%d دوري بدرجاتهم" % Game.world.leagues.size())
	var all: Array = Game.world.leagues
	var singles := []
	for i in all.size():
		if all[i].has("up"):
			continue
		var chain := [i]
		var id: String = all[i].id
		for k in all.size():
			if all[k].get("up", "") == id:
				chain.append(k)
				id = all[k].id
		if chain.size() == 1:
			singles.append(i)
			continue
		var g := grid(chain.size())
		for k in chain:
			league_button(g, all[k], func(): choose_club(role, k))
	var rest := grid(3)
	for i in singles:
		league_button(rest, all[i], func(): choose_club(role, i))
	button("رجوع", main_menu)

## زرار الدوري بلونه وشعار من تصميمنا
func league_button(parent: Node, lg: Dictionary, cb: Callable) -> Button:
	var col := Colors.league(str(lg.id))
	var b := button("", cb, parent)
	b.custom_minimum_size.y = 74
	b.add_theme_stylebox_override("normal", _sb(col, col.lightened(0.35)))
	b.add_theme_stylebox_override("hover", _sb(col.lightened(0.12), Color.WHITE))
	b.add_theme_stylebox_override("pressed", _sb(col.lightened(0.3), Color.WHITE))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var nm := label(row, str(lg.name), 19, Color.WHITE, false)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var emblem := Crest.make(str(lg.id).to_upper(), "#" + col.lightened(0.25).to_html(false), 52)
	emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(emblem)
	return b

func choose_club(role: String, li: int) -> void:
	screen("اختر النادي", Game.world.leagues[li].name)
	var g := grid(3)
	var clubs: Array = Game.world.leagues[li].clubs
	for i in clubs.size():
		club_button(g, clubs[i], "%s  (%d)" % [clubs[i].name, clubs[i].str], func():
			Game.new_career("manager", li, i, "", "")
			if role == "president": # رئيس النادي: مالكه، وبيدير الفلوس والفريق
				Game.career.owner = Game.my_club().name
				Game.career.board_only = true
				Game.career.ceo = President.next_ceo
				Game.career.wallet = 0.0 if President.next_ceo else 100.0
				Game.career.trust = 100
				Game.career.meeting = false
				Game.news("رئيس جديد لنادي %s" % Game.my_club().name)
				Game.save()
			hub())
	button("رجوع", func(): choose_league(role))

const ACADEMIES := [
	{"name": "أكاديمية AZ للمواهب", "color": "#1f9d55", "attr": "dribble", "info": "تركيز على المهارة والمراوغة"},
	{"name": "أكاديمية نجوم النيل", "color": "#c8102e", "attr": "shoot", "info": "مدرسة هدافين"},
	{"name": "أكاديمية المستقبل", "color": "#1746a2", "attr": "pace", "info": "لياقة وسرعة"}]
var trial := {}

func create_player(only := "") -> void:
	screen("اصنع حارسك" if only == "GK" else "اصنع لاعبك", "عمرك 17 سنة ومفيش نادي لسه. ابدأ من أكاديمية وخلّي الكشافين يشوفوك")
	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "اسم اللاعب"
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.custom_minimum_size.y = 54
	box.add_child(name_edit)
	var nats: Array = Game.world.nations.map(func(x): return x.name)
	var pick := {"i": maxi(0, nats.find("مصر"))}
	var nb := button("الجنسية: %s (اضغط للتغيير)" % nats[pick.i], func(): pass)
	nb.pressed.connect(func():
		pick.i = (pick.i + 1) % nats.size()
		nb.text = "الجنسية: %s (اضغط للتغيير)" % nats[pick.i])
	text("المركز", 24, ACCENT)
	var g := grid(4)
	for pos in (["GK"] if only == "GK" else ["FW", "MF", "DF", "GK"]):
		button("حارس مرمى" if pos == "GK" else Game.POS_AR[pos], func():
			var n := name_edit.text.strip_edges()
			trial = {"pname": n if n else "لاعب AZ", "pos": pos, "nation": nats[pick.i], "drill": 0, "goals": 0, "win": 0}
			choose_academy(), g)
	button("رجوع", main_menu)

func choose_academy() -> void:
	screen("اختر الأكاديمية", "هتتمرن فيها وتلعب مباراة اختبار قدام الكشافين")
	var g := grid(3)
	for a in ACADEMIES:
		var v := card(g)
		var cr := Crest.make(a.name, a.color, 90)
		cr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(cr)
		label(v, a.name, 24, GOLD)
		label(v, a.info, 18, MUTED)
		primary(button("انضم", func():
			trial.academy = a
			academy_hub(), v))
	button("رجوع", create_player)

func academy_hub() -> void:
	var a: Dictionary = trial.academy
	screen(a.name, "%s • %s • 17 سنة" % [trial.pname, Game.POS_AR[trial.pos]], a)
	var v := card(box)
	var step: int = trial.get("step", 0)
	if trial.pos == "GK" and step == 0: # الحارس بيتقيّم في مباراة الاختبار على طول
		trial.drill = randi_range(2, 4)
		trial.step = 1
		step = 1
	if step == 0:
		label(v, "المدرب: ورّيني تسديدك. خمس كرات قدام الحارس.", 26)
		label(v, "حرّك بالعصا، واضغط مطوّل على «تسديد» للقوة. R2 مع التسديد = مقوسة.", 19, MUTED)
		primary(button("ابدأ تمرين التسديد", play_drill, v))
		button("تخطي (محاكاة)", func():
			trial.drill = randi_range(1, 4)
			trial.step = 1
			academy_hub(), v)
	elif step == 1:
		label(v, "نتيجة التمرين: %d من 5" % trial.drill, 28, ACCENT)
		label(v, "دلوقتي مباراة الاختبار. فيه كشافين من أندية كتير في المدرج.", 22)
		primary(button("العب مباراة الاختبار", play_trial, v))
		button("تخطي (محاكاة)", func():
			trial.goals = 1 if randf() < 0.4 else 0
			trial.win = randi() % 2
			trial.step = 2
			academy_hub(), v)
	else:
		var total := scout_score()
		label(v, "تقرير الكشافين", 30, GOLD)
		label(v, "التمرين %d/5  •  أهدافك في الاختبار %d" % [trial.drill, trial.goals], 22)
		label(v, "التقييم: " + ("موهبة استثنائية! الكبار بيتخانقوا عليك" if total >= 7 else ("موهبة واعدة" if total >= 4 else "محتاج شغل، بس فيه أندية مستعدة تديك فرصة")), 24, ACCENT)
		primary(button("اختر وكيل أعمالك وشوف العروض", choose_agent, v))

func scout_score() -> int:
	return trial.drill + trial.goals * 2 + trial.win

func _academy_team(a: Dictionary, mine: bool) -> Dictionary:
	var sq := Game.squad_from([], 70)
	if mine:
		sq[{"GK": 0, "DF": 4, "MF": 8, "FW": 10}[trial.pos]] = {"name": trial.pname, "pos": trial.pos, "rating": 64, "age": 17, "me": true,
			"pace": 66, "shoot": 64, "pass": 62, "dribble": 66}
	return {"name": a.name, "color": a.color, "squad": sq}

func play_drill() -> void:
	start_match({"teams": [_academy_team(trial.academy, true), _academy_team({"name": "الحارس", "color": "#444b66"}, false)],
		"human": 0, "lock": true, "drill": true, "weather": 0}, func(s, _g):
		trial.drill = s[0]
		trial.step = 1
		academy_hub())

func play_trial() -> void:
	var other: Dictionary = Game.pick(ACADEMIES.filter(func(x): return x.name != trial.academy.name))
	start_match({"teams": [_academy_team(trial.academy, true), _academy_team(other, false)], "human": 0, "lock": true, "minutes": 3}, func(s, g):
		trial.goals = g if trial.pos != "GK" else (2 if s[1] == 0 else (1 if s[1] == 1 else 0))
		trial.win = 1 if s[0] > s[1] else 0
		trial.step = 2
		academy_hub())

## عروض الأندية حسب أدائك (تتولد مرة واحدة)
func trial_offers() -> Array:
	if trial.has("offers"):
		return trial.offers
	var total := scout_score()
	var lo: int = 62 if total < 4 else (69 if total < 7 else 76)
	var pool := []
	var local := []
	var nation_en: Array = Game.world.nations.filter(func(x): return x.name == trial.nation).map(func(x): return x.en)
	for li in Game.world.leagues.size():
		var lg: Dictionary = Game.world.leagues[li]
		for ci in lg.clubs.size():
			var st := int(lg.clubs[ci].str)
			if st >= lo and st <= lo + 9:
				pool.append([li, ci])
			if lg.country in nation_en and st <= lo + 12:
				local.append([li, ci])
	pool.shuffle()
	local.shuffle()
	var chosen: Array = local.slice(0, 1) + pool.slice(0, 3 if total < 4 else 4)
	trial.offers = []
	for o in chosen:
		var st := int(Game.world.leagues[o[0]].clubs[o[1]].str)
		trial.offers.append({"league": o[0], "club": o[1], "wage": maxi(3, (st - 58) / 3 + total / 2), "years": randi_range(2, 4)})
	return trial.offers

func show_trial_offers() -> void:
	screen("العروض وصلت!", "اختار بعناية: النادي الكبير دكّته طويلة، والصغير يديك دقايق أكتر")
	var list := trial_offers()
	if list.is_empty():
		text("كل العروض اتسحبت. الكشافين هيرجعوا يشوفوك.", 24, MUTED)
		primary(button("اختبار جديد", func():
			trial.step = 0
			trial.erase("offers")
			academy_hub()))
	var g := grid(clampi(list.size(), 1, 3))
	for o in list:
		var lg: Dictionary = Game.world.leagues[o.league]
		var club: Dictionary = lg.clubs[o.club]
		OfferCard.make(self, g, club, str(lg.name), "عرض أول عقد احترافي", "%d ألف أسبوعياً" % o.wage,
			[["مدة العقد", "%d سنوات" % o.years], ["دورك", OfferCard.role_for(int(club.str), 60)], ["منحة التوقيع", "%d ألف" % maxi(5, o.wage * 4)], ["قوة الفريق", int(club.str)]],
			OfferCard.quote(int(club.str), 60), "تفاوض", func():
				if not o.has("nego"):
					o.nego = Game.negotiation("first", o.league, o.club, o.wage, o.years, trial.agent, 60)
				negotiate(o.nego, trial))

func choose_agent() -> void:
	screen("اختر وكيل أعمالك", "الوكيل يفاوض عنك ويجيب العروض وياخد نسبة")
	var g := grid(3)
	for i in Game.AGENTS.size():
		var a: Dictionary = Game.AGENTS[i]
		var v := card(g)
		label(v, a.name, 26, GOLD)
		label(v, a.info, 19, MUTED)
		label(v, "العمولة %d%%  •  التفاوض %s" % [a.fee, "★".repeat(a.skill)], 20)
		button("وقّع معه", func():
			trial.agent = i
			trial.erase("offers")
			show_trial_offers(), v)
	button("رجوع", academy_hub)

# ---------- المفاوضات والتوقيع ----------
func negotiate(n: Dictionary, newp := {}, msg := "") -> void:
	var agent_i: int = newp.agent if newp.has("agent") else Game.career.agent
	var agent: Dictionary = Game.AGENTS[agent_i]
	screen("مفاوضات العقد", "%s  •  وكيلك: %s (%d%%)" % [n.name, agent.name, agent.fee], n)
	var say: String = msg if msg else "وكيلك: عرضهم %d ألف أسبوعياً. ممكن نطلب أكتر، بس من غير مبالغة." % n.wage
	text(say, 23, GOLD)
	var v := card(box)
	_stepper(v, n, "wage", "الراتب الأسبوعي (ألف)", 1 if n.wage < 30 else 5, 1, 999, newp)
	_stepper(v, n, "bonus", "منحة التوقيع (ألف)", 5, 0, 9999, newp)
	_stepper(v, n, "years", "مدة العقد (سنوات)", 1, 1, n.max_years, newp)
	var h := hbox(v)
	label(h, "دورك في الفريق", 22, MUTED)
	button(Game.ROLES[n.role], func():
		n.role = (n.role + 1) % 3
		negotiate(n, newp), h)
	label(v, "الشرط الجزائي: %d مليون  •  صبر النادي: %s" % [n.clause, "●".repeat(n.patience)], 20, MUTED)
	var g := grid(2)
	button("قدّم العرض للنادي", func():
		var r := Game.submit(n)
		if r.result == "accept":
			signing(n, newp)
		elif r.result == "walk":
			screen("انتهت المفاوضات", r.msg)
			if newp.has("agent"):
				newp.offers = newp.get("offers", []).filter(func(o): return not (o.league == n.league and o.club == n.club))
				button("باقي العروض", show_trial_offers)
			else:
				Game.career.offers = Game.career.offers.filter(func(o): return not (int(o.league) == int(n.league) and int(o.club) == int(n.club)))
				Game.save()
				button("متابعة", hub)
		else:
			negotiate(n, newp, r.msg), g)
	button("انسحاب", func():
		if newp.has("agent"):
			show_trial_offers()
		else:
			offers(), g)

func _stepper(v: Node, n: Dictionary, key: String, title: String, step: int, lo: int, hi: int, newp: Dictionary) -> void:
	var h := hbox(v)
	label(h, title, 22, MUTED)
	button("−", func():
		n[key] = maxi(lo, n[key] - step)
		negotiate(n, newp), h)
	label(h, str(n[key]), 30)
	button("+", func():
		n[key] = mini(hi, n[key] + step)
		negotiate(n, newp), h)

func signing(n: Dictionary, newp: Dictionary) -> void:
	var v := scene_screen("office", Color(n.color), "توقيع العقد — " + n.name)
	label(v, "الراتب %d ألف أسبوعياً • %d سنوات • منحة %d ألف • %s • شرط جزائي %d م" % [n.wage, n.years, n.bonus, Game.ROLES[n.role], n.clause], 19, GOLD)
	var pad = load("res://scripts/SignPad.gd").new()
	v.add_child(pad)
	var note := label(v, "", 18, Color("#ff8a8a"))
	var g := grid(2, v)
	button("توقيع رسمي", func():
		if not pad.signed():
			note.text = "لازم توقّع على الورقة الأول"
			return
		if newp.has("agent"):
			Game.new_career("player", n.league, n.club, newp.pname, newp.pos)
			Game.career.agent = newp.agent
			Game.career.nation = newp.get("nation", "مصر")
			if newp.has("academy"):
				Game.me()[newp.academy.attr] += 4
				Game.recalc()
				Game.news("تخرجت من %s ووقّعت أول عقد احترافي" % newp.academy.name)
		Game.sign_contract(n)
		hub(), g)
	button("مسح التوقيع", pad.clear, g)

# ---------- المقابلات 3D ----------
func scene_screen(kind: String, color: Color, title: String) -> VBoxContainer:
	_clear()
	var root := Control.new()
	root.theme = theme
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sc = load("res://scripts/Scene3D.gd").new()
	sc.kind = kind
	sc.accent = color
	root.add_child(sc)
	scene3d = sc
	var top := label(root, title, 30, Color.WHITE, false)
	top.add_theme_constant_override("outline_size", 10)
	top.add_theme_color_override("font_outline_color", Color.BLACK)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 8
	var holder := MarginContainer.new()
	root.add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	holder.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for s in ["left", "right"]:
		holder.add_theme_constant_override("margin_" + s, 150)
	holder.add_theme_constant_override("margin_bottom", 10)
	return card(holder, Color(0.03, 0.06, 0.13, 0.9))

func interview() -> void:
	var d := Game.dialogue(Game.career.talk)
	var kind: String = "press" if d.who == "صحفي" else ("office" if d.who == "رئيس النادي" else "coach")
	var v := scene_screen(kind, Color(Game.my_club().color), "المؤتمر الصحفي" if kind == "press" else "مقابلة مع " + d.who)
	label(v, d.q, 25, GOLD)
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 8)
	v.add_child(holder)
	for a in d.answers:
		button(a[0], func():
			Game.answer(a)
			for c in holder.get_children():
				c.queue_free()
			scene3d.say()
			label(holder, a[4], 26)
			label(holder, "ثقة %s %d/100  •  المعنويات %d/100" % ["المدرب" if Game.career.role == "player" else "الإدارة", Game.career.trust, Game.career.morale], 20, MUTED)
			button("متابعة", hub, holder), holder).custom_minimum_size.y = 48

## مؤتمر تقديم اللاعب في ناديه الجديد
func presentation() -> void:
	var club: Dictionary = Game.my_club()
	var v := scene_screen("sign", Color(club.color), "صفقة جديدة")
	label(v, "مرحبًا بك في %s يا %s!" % [club.name, Game.me().name], 27, GOLD)
	label(v, "%s: مستنيين منك كتير، التيشيرت ده بقى بتاعك." % Game.coach_of(str(club.name)), 20)
	button("ابدأ مشوارك", func():
		Game.career.presented = club.name
		Game.save()
		hub(), v).custom_minimum_size.y = 48

# ---------- المركز ----------
func hub() -> void:
	in_career = true
	var c := Game.career
	if not Game.world_of_career:
		Game.apply_pyramid()
	if c.role == "manager" and c.get("sacked", false):
		Jobs.sacked(self)
		return
	if c.role in ["player", "manager"] and c.get("presented", "") != Game.my_club().name:
		var club_name: String = Game.my_club().name
		Move.play(self, func():
			if Game.career.role == "player":
				presentation()
			else:
				Game.career.presented = club_name
				Game.save()
				hub())
		return
	if Move.players(self, hub):
		return
	if c.role == "player" and c.get("retire_due", false):
		Career.retire_page(self)
		return
	Plus.ensure()
	Boss.ensure()
	if Game.season_over() and c.partied != c.season and Game.standings()[0] == int(c.club):
		c.partied = c.season
		c.party = "league"
	if c.party != "":
		celebrate(c.party)
		return
	if c.has("monthly"):
		Monthly.page(self)
		return
	if c.role == "manager" and c.meeting:
		meeting()
		return
	if c.talk != "":
		interview()
		return
	if c.role == "player" and c.season_plan == "" and not Game.season_over():
		plan_screen()
		return
	if c.events.size() > 0:
		event_screen()
		return
	if c.fresh:
		c.fresh = false
		Game.save()
		press(0)
		return
	in_career = true
	Dash.home(self)
	tabs(0)
	at_hub = true

func mini_table(parent: Node) -> void:
	var v := card(parent)
	var holder: Control = v.get_parent()
	holder.size_flags_horizontal = Control.SIZE_SHRINK_END
	holder.custom_minimum_size.x = 390
	label(v, "جدول الدوري", 21, ACCENT)
	var ids: Array = Game.standings()
	var me_i: int = ids.find(int(Game.career.club))
	var show := [0, 1, 2, 3]
	for i in [me_i - 1, me_i, me_i + 1, 4, 5]:
		if i >= 0 and i < ids.size() and i not in show and show.size() < 6:
			show.append(i)
	show.sort()
	var g := grid(5, v)
	for h in ["#", "النادي", "لعب", "فرق", "نقاط"]:
		_cell(g, h, MUTED)
	for i in show:
		var t: Dictionary = Game.career.table[ids[i]]
		var col := ACCENT if i == me_i else Color.WHITE
		_cell(g, str(i + 1), col)
		var nm := label(g, Game.league().clubs[ids[i]].name, 17, col, false)
		nm.custom_minimum_size.x = 190
		nm.clip_text = true
		for x in [t.p, t.gf - t.ga, t.pts]:
			_cell(g, str(x), col)
	button("الجدول كامل", table, v).custom_minimum_size.y = 36

## شريط من أربع تبويبات فقط
func tabs(active_i: int) -> void:
	tab_i = active_i

## صورة ولون لكل زرار (الأخص الأول)
const ART := [["التشكيلة والخطة", "tactics", "#4c7dff"], ["تشكيلة", "tactics", "#4c7dff"], ["طلباتي", "requests", "#9b5cff"], ["مقابلة", "talk", "#4c7dff"],
	["رعاة", "sponsors", "#ffb020"], ["العقود والعروض", "offers", "#ff6f91"], ["عروض التدريب", "jobs", "#4c7dff"], ["بيع وإعارة", "sell", "#19c98a"], ["إعارة", "loan", "#19c98a"],
	["سوق", "market", "#19c98a"], ["قاعدة", "market", "#19c98a"], ["الحراس", "keeper", "#16c98d"], ["التدريب", "training", "#16c98d"], ["وكيل", "agent", "#9b5cff"],
	["شحن", "finance", "#2ff0a8"], ["المتجر", "shop", "#ff8a3d"], ["الجوائز", "trophies", "#ffb020"], ["حفلة", "trophies", "#ffb020"], ["ألقاب", "profile", "#8b5cf6"], ["تجديد", "renew", "#ff6f91"],
	["المالية", "finance", "#ffb020"], ["أهداف", "goals", "#ff6f91"], ["مهارات", "traits", "#52c7ff"], ["موبايل", "phone", "#9b5cff"], ["قائمة الفريق", "squad", "#52c7ff"],
	["اعتزل", "retire", "#94a3b8"], ["الرئيس", "office", "#ffb020"], ["نادي", "stadium", "#19c98a"], ["النادي", "stadium", "#19c98a"], ["خروج", "exit", "#94a3b8"]]

var tab_i := -1
var swipe_from := Vector2.INF

## سحبة يمين/شمال تنقل بين الرئيسية والصحافة ومسيرتي والدوري
func _input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if e.pressed:
		swipe_from = e.position
		return
	var d: Vector2 = e.position - swipe_from
	swipe_from = Vector2.INF
	if tab_i < 0 or not d.is_finite() or absf(d.x) < 260.0 or absf(d.y) > 90.0:
		return
	var next := clampi(tab_i + (1 if d.x > 0.0 else -1), 0, 3) # من الشمال لليمين = اللي بعده (عربي)
	if next != tab_i:
		get_viewport().set_input_as_handled()
		_go_tab.call_deferred(next)

func _go_tab(i: int) -> void:
	[hub, func(): press(0), my_page, league_page][i].call()

func _big(list: Array, t: String, cb: Callable) -> void:
	var art := "btn_profile"
	var col := "#2ff0a8"
	for a in ART:
		if a[0] in t:
			art = "btn_" + a[1]
			col = a[2]
			break
	list.append({"title": t, "sub": "اسحب للمزيد", "art": art, "color": Color(col), "cb": cb})

func my_page() -> void:
	var c := Game.career
	screen("مسيرتي" if c.role == "player" else "النادي", Game.my_club().name, Game.my_club())
	if c.role == "player":
		var p := Game.me()
		var v := card(box)
		var who := hbox(v)
		who.add_child(StarCard.make(p, Game.my_club(), true))
		var side := VBoxContainer.new() # البيانات جنب الكارت، والمهارات الأربعة على الكارت نفسه
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		side.add_theme_constant_override("separation", 12)
		who.add_child(side)
		var extra: Array = c.traits.map(func(t): return Plus.TRAITS[t].name)
		if c.captain:
			extra.push_front("كابتن الفريق")
		label(side, "%s — %s — %d سنة — %s" % [p.name, Game.POS_AR[p.pos], p.age, c.nation], 24)
		label(side, "  •  ".join(extra) if extra else "لسه بتبني اسمك", 20, ACCENT)
		label(side, "عقد %d سنة • %d ألف أسبوعياً • رصيد %d ألف" % [p.years, p.wage, p.money], 19, MUTED)
		label(side, "فورمة %.1f • إنذارات %d • %d مباراة • %d هدف" % [Game.form(), c.yellows, p.apps, p.goals], 19, MUTED)
		_bar(side, "الطاقة", c.energy)
		_bar(side, "المعنويات", c.morale)
		_bar(side, "الجماهيرية", c.fans)
	var g: Array = []
	if c.role == "player":
		_big(g, "العقود والعروض (%d)" % c.offers.size(), offers)
		_big(g, ("تدريب الحراس (%d نقطة)" if Game.me().pos == "GK" else "التدريب (%d نقطة)") % Game.me().points, training)
		_big(g, "مقابلة المدرب", ask_coach)
		_big(g, "وكيل أعمالي", agent_screen)
		_big(g, "المتجر", shop)
		_big(g, "الجوائز والمنتخب", trophies)
		_big(g, "أهداف الموسم", goals_screen)
		_big(g, "الرعاة", sponsors_screen)
		_big(g, "المهارات الخاصة", traits_screen)
		_big(g, "اطلب إعارة", func():
			var n := Plus.loan_offers()
			last_note = "وصلك %d عروض إعارة" % n
			offers())
		_big(g, "قاعدة اللاعبين", market)
		_big(g, "البروفايل والألقاب", func(): Profile.show(self))
		_big(g, "موبايلي", phone)
		_big(g, "قائمة الفريق وكروت اللعيبة", func(): Career.squad_page(self))
		_big(g, "حفلة الجوايز", func(): Awards.gala(self))
		if Game.me().age >= 30:
			_big(g, "اعتزل وابقى مدرب", func(): Career.retire_page(self))
	elif Game.is_owner():
		_big(g, "مكتب الرئيس", func(): President.office(self))
		_big(g, "رعاة النادي", func(): Sponsors.page(self))
		_big(g, "المالية", finances)
		_big(g, "سوق الانتقالات", market)
		_big(g, "بيع وإعارة لاعبيك", my_players)
		_big(g, "العقود والتجديد", contracts)
		_big(g, "نادي ملكك", func(): Career.club_page(self))
		_big(g, "قائمة الفريق والأكاديمية", func(): Career.squad_page(self))
		_big(g, "حفلة الجوايز", func(): Awards.gala(self))
		_big(g, "سجلي وألقابي", func(): Profile.show(self))
	else:
		_big(g, "التشكيلة والخطة", squad)
		_big(g, "سوق الانتقالات", market)
		_big(g, "بيع وإعارة لاعبيك", my_players)
		_big(g, "العقود والتجديد", contracts)
		_big(g, "طلباتي من الإدارة", requests)
		_big(g, "عروض التدريب (%d)" % c.get("job_offers", []).size(), func(): Jobs.page(self))
		_big(g, "المالية", finances)
		_big(g, "قائمة الفريق والأكاديمية", func(): Career.squad_page(self))
		_big(g, "حفلة الجوايز", func(): Awards.gala(self))
		_big(g, "اشتري النادي", func(): Career.club_page(self))
		_big(g, "سجلي وألقابي", func(): Profile.show(self))
	_big(g, "شحن المتجر", func(): Charge.open(self))
	_big(g, "خروج للقائمة", main_menu)
	var links := grid(4, box) # كل الأزرار بصورها قدامك من غير سحب
	for it in g:
		Profile.pic(self, links, str(it.art).trim_prefix("btn_"), it.title, it.cb)
	tabs(2)

var league_tab := 0

func league_page() -> void:
	Tables.league(self)

func table() -> void:
	league_tab = 0
	league_page()

func scorers() -> void:
	league_tab = 1
	league_page()

# ---------- الصحافة ----------
func _ink(parent: Node, t: String, size_: int, col: Color, heavy := false) -> Label:
	var l := label(parent, t, size_, col)
	if heavy:
		l.add_theme_font_override("font", load("res://fonts/bold.tres"))
	return l

func _rule(parent: Node, col: Color, h := 2) -> void:
	var r := ColorRect.new()
	r.color = col
	r.custom_minimum_size.y = h
	parent.add_child(r)

## صفحة أولى لكل خبر، والتقليب بالأزرار أو بالسحب
var press_cat := ""

func press(i: int) -> void:
	var list: Array = Game.career.press.filter(func(x): return press_cat == "" or x.get("cat", "match") == press_cat)
	screen("صحافة الرياضة")
	var cats := hbox()
	for t in [["", "الكل"], ["match", "المباريات"], ["opinion", "آراء الصحف"], ["offers", "العروض والميركاتو"]]:
		var tab := button(t[1], func():
			press_cat = t[0]
			press(0), cats)
		if press_cat == t[0]:
			primary(tab)
	if list.is_empty():
		text("مفيش أخبار في القسم ده لسه.", 24, MUTED)
		tabs(1)
		return
	i = posmod(i, list.size())
	var a: Dictionary = list[i]
	var paper: Dictionary = Press.PAPERS[a.paper]
	var pc := Color(paper.color)
	var ink := Color("#16130f")
	var page := card(box, Color("#f3efe4"))
	var mast := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = pc
	sb.set_content_margin_all(4)
	mast.add_theme_stylebox_override("panel", sb)
	page.add_child(mast)
	_ink(mast, paper.name, 28, Color.WHITE, true)
	_ink(page, "%s  •  %s  •  صفحة %d من %d" % [a.get("date", ""), paper.motto, i + 1, list.size()], 15, Color("#6b6558"))
	_rule(page, ink, 3)
	_ink(page, a.tag, 18, pc, true)
	_ink(page, a.head, 27, ink, true)
	_rule(page, Color("#bdb6a4"), 1)
	var row := hbox(page)
	if a.crest != "":
		var photo := PanelContainer.new()
		var ps := StyleBoxFlat.new()
		ps.bg_color = Color(a.color).darkened(0.35)
		ps.set_content_margin_all(8)
		photo.add_theme_stylebox_override("panel", ps)
		photo.add_child(Crest.make(a.crest, a.color, 72))
		row.add_child(photo)
	_ink(row, a.body, 22, ink).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if a.has("radar"):
		page.add_child(Radar.make(a.radar))
	var nav := hbox()
	button("الخبر السابق", func(): press(i - 1), nav)
	primary(button("الخبر التالي", func(): press(i + 1), nav))
	page.modulate.a = 0.0
	page.create_tween().tween_property(page, "modulate:a", 1.0, 0.25)
	var sc: ScrollContainer = layer.get_child(0).get_child(0)
	var from := {"x": -1.0}
	sc.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				from.x = e.position.x
			elif from.x >= 0.0 and absf(e.position.x - from.x) > 120.0:
				press(i + (1 if e.position.x > from.x else -1)))
	tabs(1)

func ask_coach() -> void:
	var c := Game.career
	if c.since_talk >= 1:
		c.talk = "bench" if c.trust < 45 else "training"
	else:
		last_note = "المدرب: لسه متكلمين، العب مباراة الأول."
	hub()

## شريط ثابت أسفل الشاشة
func nav_bar(items: Array) -> void:
	var bg: Control = layer.get_child(0)
	(bg.get_child(0) as ScrollContainer).offset_bottom = -82
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.08, 0.96)
	sb.border_color = Color(ACCENT, 0.6)
	sb.border_width_top = 2
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	bg.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_top = -82
	var row := hbox(panel)
	row.add_theme_constant_override("separation", 8)
	for it in items:
		var btn := button(it[0], it[1], row)
		btn.add_theme_font_size_override("font_size", 18)
		btn.custom_minimum_size.y = 56

# ---------- الأحداث ----------
func event_screen() -> void:
	var c := Game.career
	var e := Events.get_event(c.events[0])
	if e.is_empty():
		c.events.pop_front()
		hub()
		return
	screen(e[1], "حدث جديد • " + e[0], Game.my_club())
	var v := card(box)
	label(v, e[2], 27)
	for ch in e[3]:
		button(ch[0], func():
			c.events.pop_front()
			var effect := Game.apply(ch[1])
			screen(e[1], e[0], Game.my_club())
			var r := card(box)
			label(r, ch[2], 30, GOLD)
			if effect:
				label(r, effect, 22, ACCENT)
			primary(button("متابعة", hub)), v).custom_minimum_size.y = 60

func shop() -> void:
	screen("المتجر والحياة", "رصيدك %d ألف" % Game.me().money, Game.my_club())
	primary(button("شحن الرصيد والنقاط", func(): Charge.open(self)))
	var g := grid(3)
	for id in Events.ITEMS:
		var it: Array = Events.ITEMS[id]
		var v := card(g)
		label(v, it[0], 25, GOLD)
		label(v, it[2], 18, MUTED)
		if id in Game.career.items:
			label(v, "تملكه", 22, ACCENT)
		else:
			var b := button("شراء — %d ألف" % it[1], func():
				Game.buy(id)
				shop(), v)
			b.disabled = Game.me().money < it[1]
	button("رجوع", hub)

func trophies() -> void:
	var c := Game.career
	screen("الجوائز والمنتخب", "%s • %d مباراة دولية • %d هدف دولي" % [c.nation, c.caps, c.ngoals], Game.my_club())
	if c.awards.is_empty():
		text("لسه مفيش جوائز. اتألق وهتيجي.", 24, MUTED)
	for a in c.awards:
		text("★ " + a, 25, GOLD)
	button("رجوع", hub)

func play_international() -> void:
	var c := Game.career
	var mine: Dictionary = Game.world.nations.filter(func(x): return x.name == c.nation)[0]
	var other: Dictionary = Game.pick(Game.world.nations.slice(0, 24).filter(func(x): return x.name != c.nation))
	var a := nation_team(mine)
	var star: Dictionary = Game.me().duplicate()
	a.squad[{"GK": 0, "DF": 4, "MF": 8, "FW": 10}[star.pos]] = star
	start_match({"teams": [a, nation_team(other)], "human": 0, "lock": true, "minutes": 5}, func(s, g):
		Game.international(s[0], s[1], g)
		last_note = "دولي: %d - %d" % [s[0], s[1]]
		hub())

func _bar(parent: Node, t: String, value: int) -> void:
	var h := hbox(parent)
	var l := label(h, t, 18, MUTED, false)
	l.custom_minimum_size.x = 130
	var bar := ProgressBar.new()
	bar.max_value = 99
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size.y = 12
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.1)
	bg.set_corner_radius_all(6)
	var fill := bg.duplicate()
	fill.bg_color = ACCENT if value >= 70 else (GOLD if value >= 55 else Color("#ff6b5a"))
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	h.add_child(bar)
	label(h, str(value), 19, Color.WHITE, false).custom_minimum_size.x = 40

func sim_round() -> void:
	var c := Game.career
	var m := Game.my_match()
	var s := Game.sim_score(Game.club_strength(m[0]), Game.club_strength(m[1]))
	var mine: int = s[0] if m[0] == int(c.club) else s[1]
	var goals := 0
	var minutes := 90
	if c.role == "player":
		minutes = {"start": 90, "bench": 30, "out": 0}[Game.selection()]
		var chance: float = {"FW": 0.3, "MF": 0.14, "DF": 0.05, "GK": 0.0}[Game.me().pos] * minutes / 90.0
		for i in mine:
			if randf() < chance:
				goals += 1
	if c.role == "player" and minutes > 0 and randf() < 0.1:
		Game.book(1)
	last_note = "%d - %d  %s" % [s[0], s[1], Game.finish_round(s, goals, minutes)]
	if c.role == "player":
		Game.place_me()
	hub()

func offers() -> void:
	screen("العروض والعقود", "راتبك الحالي %d ألف — المتبقي %d سنة" % [Game.me().wage, Game.me().years])
	if last_note:
		text(last_note, 22, GOLD)
		last_note = ""
	if Game.career.offers.is_empty():
		text("لا توجد عروض الآن. العروض تصل في منتصف الموسم وبدايته حسب مستواك ووكيلك.", 22, MUTED)
	var g := grid(clampi(Game.career.offers.size(), 1, 3))
	for o in Game.career.offers:
		var li := int(o.league)
		var club: Dictionary = Game.world.leagues[li].clubs[int(o.club)]
		var title: String = {"renew": "تجديد العقد", "loan": "عرض إعارة"}.get(o.kind, "عرض انتقال")
		var rating := int(Game.me().rating)
		OfferCard.make(self, g, club, str(Game.world.leagues[li].name), title, "%d ألف أسبوعياً" % o.wage,
			[["مدة العقد", "%d سنوات" % o.years], ["دورك", OfferCard.role_for(int(club.str), rating)], ["منحة التوقيع", "%d ألف" % maxi(5, o.wage * 4)], ["الشرط الجزائي", "%d مليون" % maxi(10, rating - 45)]],
			OfferCard.quote(int(club.str), rating), "تفاوض", func():
				if not o.has("nego"):
					o.nego = Game.negotiation(o.kind, li, int(o.club), o.wage, o.years, Game.career.agent, Game.me().rating)
				negotiate(o.nego))
	button("رجوع", hub)

func agent_screen() -> void:
	screen("وكيل أعمالي", "تغيير الوكيل يؤثر على العروض والمفاوضات والعمولة")
	var g := grid(3)
	for i in Game.AGENTS.size():
		var a: Dictionary = Game.AGENTS[i]
		var v := card(g)
		label(v, a.name, 26, GOLD)
		label(v, a.info, 19, MUTED)
		label(v, "العمولة %d%%  •  %s" % [a.fee, "★".repeat(a.skill)], 20)
		if i == Game.career.agent:
			label(v, "وكيلك الحالي", 22, ACCENT)
		else:
			button("تعاقد", func():
				Game.career.agent = i
				Game.save()
				agent_screen(), v)
	button("رجوع", hub)

func news_screen() -> void:
	Screens.inbox(self)

func _cell(g: GridContainer, t: String, c: Color) -> void:
	label(g, t, 20, c, false).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func training() -> void:
	var p := Game.me()
	screen("تطوير اللاعب", "النقاط المتاحة: %d  •  النقاط بتنزل آخر الموسم" % p.points)
	button("شدة التدريب: %s (المكثف أسرع لكن إصاباته أكتر)" % Game.PLANS[Game.career.plan], func():
		Game.career.plan = (Game.career.plan + 1) % 3
		Game.save()
		training())
	for a in Game.ATTRS:
		button("%s: %d   (+1)" % [a[1], p[a[0]]], func():
			Game.upgrade(a[0])
			training())
	button("رجوع", hub)

## التشكيلة على الملعب: اضغط لاعبين للتبديل، واختار دور كل واحد
func squad(selected := -1) -> void:
	Tables.lineup(self, selected)

# ---------- المدرب: عقود ومالية واجتماعات وتدريب ----------
func contracts() -> void:
	var c := Game.career
	screen("العقود والتجديد", "الميزانية %d م  •  الرواتب %d من %d ألف" % [c.budget, Boss.wage_bill(), c.wage_cap], Game.my_club())
	rail("team", "contracts")
	if last_note:
		text(last_note, 22, GOLD)
		last_note = ""
	var list: Array = c.squad.filter(func(p): return not p.has("me") and not p.get("loan", false))
	list.sort_custom(func(a, b): return a.get("contract", 2) < b.get("contract", 2))
	var g := grid(2)
	for p in list:
		var soon: bool = int(p.contract) <= 1
		var v := card(g, Color(0.4, 0.16, 0.2, 0.94) if soon else Color(0.13, 0.11, 0.29, 0.94))
		var row := hbox(v)
		row.add_child(Avatar.make(p.name, Game.my_club().color, 72))
		label(row, "%s\n%s • %d • %d سنة\nراتب %d ألف • باقي %d سنة%s" % [p.name, Game.POS_AR[p.pos], p.rating, p.age, p.wage, p.contract, "  ⚠" if soon else ""], 18)
		var t := Boss.renew_terms(p)
		var act := hbox(v)
		for years in [2, 4]:
			button("جدّد %d سنين: %d ألف" % [years, t.wage], func():
				last_note = Boss.renew(p, years, t.wage)
				contracts(), act).add_theme_font_size_override("font_size", 16)
	button("رجوع", my_page)

func finances() -> void:
	Tables.finances(self)

func team_training() -> void:
	Screens.training(self)

func requests() -> void:
	var c := Game.career
	screen("طلبات المدير الفني", "ثقة الإدارة %d/100  •  الميزانية %d م  •  سقف الرواتب %d" % [c.trust, c.budget, c.wage_cap], Game.my_club())
	if last_note:
		text(last_note, 23, GOLD)
		last_note = ""
	var wait := Boss.request_wait()
	if wait > 0:
		text("تقدر تطلب تاني بعد %d جولات" % wait, 20, MUTED)
	var g := grid(2)
	for r in Boss.REQUESTS:
		var v := card(g)
		label(v, r[1], 23, ACCENT)
		label(v, r[2] + (" (%s)" % Game.POS_AR[Boss.weakest_pos()] if r[0] == "signing" else ""), 18, MUTED)
		var b := button("قدّم الطلب", func():
			last_note = Boss.request(r[0])
			requests(), v)
		b.disabled = wait > 0
	button("رجوع", hub)

## اجتماع مع الإدارة: خمس دقايق بالظبط
func meeting(step := 0, left := 300.0) -> void:
	var c := Game.career
	if step >= Boss.TOPICS.size() or left <= 0.0:
		c.meeting = false
		if left <= 0.0:
			c.trust = clampi(c.trust - 3, 0, 100)
		Game.news("اجتماع الإدارة انتهى • الثقة %d • الميزانية %d م" % [c.trust, c.budget])
		Game.save()
		last_note = "انتهى الاجتماع. ثقة الإدارة %d/100" % c.trust
		hub()
		return
	var v := scene_screen("office", Color(Game.my_club().color), "اجتماع الإدارة")
	var clock := label(v, "", 30, GOLD)
	label(v, "البند %d من %d" % [step + 1, Boss.TOPICS.size()], 18, MUTED)
	label(v, Boss.TOPICS[step][0], 25)
	var state := {"left": left}
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	clock.add_child(timer)
	var draw_clock := func(): clock.text = "الوقت %d:%02d" % [int(state.left) / 60, int(state.left) % 60]
	draw_clock.call()
	timer.timeout.connect(func():
		state.left -= 1.0
		draw_clock.call()
		if state.left <= 0.0:
			meeting(step, 0.0))
	for a in Boss.TOPICS[step][1]:
		button(a[0], func():
			var fx: Dictionary = a[1].duplicate()
			fx.erase("pressure")
			fx.erase("fans")
			Game.apply(fx)
			meeting(step + 1, state.left), v)


var m_filter := {"q": "", "kind": "all", "pos": "", "page": 0}

func market() -> void:
	var c := Game.career
	if Move.players(self, market):
		return
	var manager: bool = c.role == "manager"
	screen("سوق الانتقالات" if manager else "قاعدة اللاعبين", ("الميزانية: %d مليون" % c.budget) if manager else "دوّر على أي لاعب، وخلي وكيلك يكلم ناديه", Game.my_club())
	rail("transfers", "market")
	if last_note:
		text(last_note, 22, ACCENT)
		last_note = ""
	if manager:
		text(Mercato.status_line(), 22, CYAN if Mercato.window().open else GOLD)
		for bid in c.get("bids", []):
			var v := card(box)
			label(v, "عرض من %s على %s: %d مليون" % [bid.club, bid.name, bid.fee], 23, GOLD)
			var act := hbox(v)
			for k in [["sell", "وافق وبيع"], ["raise", "اطلب أكتر"], ["refuse", "ارفض"]]:
				button(k[1], func():
					last_note = Mercato.reply(bid, k[0])
					market(), act)
	var search := LineEdit.new()
	search.placeholder_text = "ابحث باسم اللاعب أو النادي (بالإنجليزي)"
	search.text = m_filter.q
	search.alignment = HORIZONTAL_ALIGNMENT_CENTER
	search.custom_minimum_size.y = 56
	box.add_child(search)
	var kinds := hbox()
	for k in [["all", "الكل"], ["free", "أحرار"], ["loan", "للإعارة"], ["young", "مواهب"], ["star", "★ المفضلة"]]:
		var b := button(k[1], func():
			m_filter.kind = k[0]
			m_filter.page = 0
			market(), kinds)
		if m_filter.kind == k[0]:
			primary(b).custom_minimum_size.y = 54
	var poss := hbox()
	for k in [["", "كل المراكز"], ["GK", "حارس"], ["DF", "دفاع"], ["MF", "وسط"], ["FW", "هجوم"]]:
		var b := button(k[1], func():
			m_filter.pos = k[0]
			m_filter.page = 0
			market(), poss)
		if m_filter.pos == k[0]:
			primary(b, CYAN).custom_minimum_size.y = 54
	var all := Plus.pool()
	all.sort_custom(func(a, b): return a.rating > b.rating)
	var results := VBoxContainer.new()
	results.add_theme_constant_override("separation", 10)
	box.add_child(results)
	_market_results(results, all)
	search.text_changed.connect(func(t):
		m_filter.q = t
		m_filter.page = 0
		_market_results(results, all))
	button("رجوع", my_page)

func _market_results(results: VBoxContainer, all: Array) -> void:
	for n in results.get_children():
		n.queue_free()
	var q := Plus.fold(m_filter.q.strip_edges())
	var list := all.filter(func(p):
		if m_filter.pos != "" and p.pos != m_filter.pos:
			return false
		if m_filter.kind == "free" and p.status != "free":
			return false
		if m_filter.kind == "loan" and p.status != "loan":
			return false
		if m_filter.kind == "star" and not Mercato.starred(p.name):
			return false
		if m_filter.kind == "young" and p.age > 21:
			return false
		return q == "" or q in Plus.fold(p.name) or q in Plus.fold(p.club))
	var pages: int = maxi(1, ceili(list.size() / 8.0))
	m_filter.page = clampi(m_filter.page, 0, pages - 1)
	label(results, "%d لاعب  •  صفحة %d من %d" % [list.size(), m_filter.page + 1, pages], 18, MUTED)
	Tables.market_rows(self, results, list.slice(m_filter.page * 8, m_filter.page * 8 + 8))
	var nav := hbox(results)
	button("السابق", func():
		m_filter.page -= 1
		_market_results(results, all), nav)
	button("التالي", func():
		m_filter.page += 1
		_market_results(results, all), nav)

func _player_card(g: Node, p: Dictionary) -> void:
	var v := card(g)
	var row := hbox(v)
	row.add_child(Avatar.make(p.name, p.color, 92))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var nm := label(info, p.name, 21, Color.WHITE, false)
	nm.clip_text = true
	nm.custom_minimum_size.x = 250
	var cl := label(info, p.club, 17, MUTED, false)
	cl.clip_text = true
	label(info, "%s • %d سنة • %d مليون" % [Game.POS_AR[p.pos], p.age, Game.price(p)], 17, MUTED, false)
	var badge := VBoxContainer.new()
	row.add_child(badge)
	label(badge, str(p.rating), 34, ACCENT, false)
	label(badge, {"free": "حر", "loan": "للإعارة", "club": ""}[p.status], 15, CYAN, false)
	var act := hbox(v)
	var act_done := func(msg: String):
		last_note = msg
		market()
	if Game.career.role == "manager":
		if p.status == "free":
			primary(button("فاوضه (ضم حر)", func(): Mercato.start(self, p, false), act))
		elif Mercato.window().open:
			primary(button("فاوض على الشراء (%d م تقريباً)" % Mercato.asking(p, false), func(): Mercato.start(self, p, false), act))
			if p.status == "loan":
				button("فاوض على الإعارة", func(): Mercato.start(self, p, true), act)
		else:
			label(act, "مقفول لحد الميركاتو الجاي", 16, MUTED)
		button("★ في المفضلة" if Mercato.starred(p.name) else "☆ ضيف للمفضلة", func():
			Mercato.star(p.name)
			Tables.offer(self, p), act)
	elif p.status != "free":
		button("خلي وكيلي يكلم النادي", func(): act_done.call(Plus.contact(p.li, p.ci)), act)

func my_players() -> void:
	var c := Game.career
	screen("بيع وإعارة", "الميزانية: %d مليون • القائمة %d لاعب" % [c.budget, c.squad.size()], Game.my_club())
	if last_note:
		text(last_note, 22, ACCENT)
		last_note = ""
	for p in c.loaned:
		text("معار للخارج: %s" % p.name, 20, MUTED)
	var g := grid(2)
	for i in c.squad.size():
		var p: Dictionary = c.squad[i]
		var v := card(g)
		var row := hbox(v)
		row.add_child(Avatar.make(p.name, Game.my_club().color, 72))
		label(row, "%s\n%s • %d • %d سنة%s" % [p.name, Game.POS_AR[p.pos], p.rating, p.age, " • مستعار" if p.get("loan", false) else ""], 19)
		var act := hbox(v)
		button("بيع %d م" % maxi(1, roundi(Game.price(p) * 0.8)), func():
			last_note = Plus.release(i, false)
			my_players(), act)
		button("إعارة", func():
			last_note = Plus.release(i, true)
			my_players(), act)
	button("رجوع", my_page)

# ---------- مسيرة اللاعب: خطة وأنشطة ----------
func plan_screen() -> void:
	screen("خطة الموسم %d" % Game.career.season, "اختار هدفك. كل ما تحقق أكتر، تاخد نقاط أكتر آخر الموسم", Game.my_club())
	var g := grid(3)
	for id in Plus.PLANS:
		var pl: Dictionary = Plus.PLANS[id]
		var v := card(g)
		label(v, pl.name, 25, ACCENT)
		label(v, pl.info, 17, MUTED)
		for goal in pl.goals:
			var t := Plus.target(goal)
			label(v, "%s: %s" % [goal[1], str(snappedf(t, 0.1))], 18)
		primary(button("أختار دي", func():
			Game.career.season_plan = id
			Game.career.stats = Plus.fresh_stats()
			Game.save()
			hub(), v))

func goals_screen() -> void:
	var c := Game.career
	screen("أهداف الموسم", Plus.PLANS[c.season_plan].name if c.season_plan != "" else "لسه مفيش خطة", Game.my_club())
	if c.season_plan != "":
		for o in Plus.objectives():
			var v := card(box)
			label(v, "%s %s:  %s من %s" % ["✔" if o[3] else "○", o[0], str(snappedf(o[1], 0.1)), str(snappedf(o[2], 0.1))], 23, ACCENT if o[3] else Color.WHITE)
	text("النقاط المتوقعة لو الموسم خلص دلوقتي: %d" % Plus.report().total, 22, CYAN)
	button("رجوع", hub)

func season_report() -> void:
	var r := Plus.report()
	screen("تقرير نهاية الموسم", "متوسط تقييمك %.1f في %d مباراة" % [Plus.value("avg"), Game.career.stats.apps], Game.my_club())
	if Game.career.season_plan != "":
		var o := card(box)
		for x in Plus.objectives():
			label(o, "%s %s:  %s من %s" % ["✔" if x[3] else "✘", x[0], str(snappedf(x[1], 0.1)), str(snappedf(x[2], 0.1))], 20, ACCENT if x[3] else MUTED)
	var v := card(box)
	for l in r.lines:
		label(v, "%s:  +%d" % [l[0], l[1]], 21)
	label(v, "المجموع: %d نقطة" % r.total, 30, ACCENT)
	primary(button("استلم النقاط ووزعها", func():
		Plus.claim()
		Game.next_season()
		Awards.gala(self, 0, training)))

func activities() -> void:
	screen("نشاط الأسبوع", "اختار حاجة واحدة قبل المباراة", Game.my_club())
	var g := grid(4)
	for a in Plus.ACTIVITIES:
		var v := card(g)
		label(v, a.name, 22, ACCENT)
		label(v, a.info, 16, MUTED)
		var b := button("نفّذ", func():
			last_note = Plus.do_activity(a)
			hub(), v)
		b.disabled = a.id == "ad" and Game.career.fans < 25
	button("رجوع", hub)

func phone() -> void:
	Profile.phone(self)

func sponsors_screen() -> void:
	screen("الرعاة", "جماهيريتك %d" % Game.career.fans, Game.my_club())
	var offer: Dictionary = Game.career.get("sponsor_offer", {})
	if not offer.is_empty():
		var o := card(box)
		var mark := Logo.make(offer.name, 54)
		mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		o.add_child(mark)
		label(o, "عرض جديد من %s: %d ألف مقدم • %d للمباراة • %d للهدف" % [offer.name, offer.sign, offer.app, offer.goal], 20, ACCENT)
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		o.add_child(h)
		button("أقبل", func():
			Plus.answer_offer(true)
			sponsors_screen(), h)
		button("أرفض", func():
			Plus.answer_offer(false)
			sponsors_screen(), h)
	var cur: Dictionary = Game.career.sponsor
	if not cur.is_empty():
		label(box, "راعيك: %s • مكافأة التألق %d ألف (تقييم 8 أو هدفين)" % [cur.name, int(cur.app) * 3], 18, CYAN)
	var g := grid(3)
	for sp in Plus.SPONSORS:
		var v := card(g)
		var sm := Logo.make(sp.name, 54)
		sm.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(sm)
		label(v, sp.name, 26, ACCENT)
		label(v, "%d ألف للمباراة • %d ألف للهدف" % [sp.app, sp.goal], 18)
		label(v, "يحتاج جماهيرية %d" % sp.fans, 17, MUTED)
		if Game.career.sponsor.get("name", "") == sp.name:
			label(v, "عقدك الحالي", 20, CYAN)
		else:
			var b := button("وقّع", func():
				Game.career.sponsor = sp
				Game.news("عقد رعاية مع " + sp.name)
				Game.save()
				sponsors_screen(), v)
			b.disabled = Game.career.fans < sp.fans
	button("رجوع", my_page)

func traits_screen() -> void:
	screen("المهارات الخاصة", "كل مهارة %d نقاط • معاك %d" % [Plus.TRAIT_COST, Game.me().points], Game.my_club())
	var g := grid(3)
	for id in Plus.TRAITS:
		var t: Dictionary = Plus.TRAITS[id]
		var v := card(g)
		label(v, t.name, 26, ACCENT)
		label(v, t.info, 18, MUTED)
		if id in Game.career.traits:
			label(v, "مفعّلة", 20, CYAN)
		else:
			var b := button("فعّل", func():
				Plus.buy_trait(id)
				traits_screen(), v)
			b.disabled = Game.me().points < Plus.TRAIT_COST
	button("رجوع", my_page)

# ---------- المباريات ----------
func start_match(cfg: Dictionary, on_end: Callable) -> void:
	layer.queue_free()
	layer = null
	match_node = load("res://scripts/Match.gd").new()
	cfg.report = not cfg.get("drill", false) and not "--shots" in OS.get_cmdline_user_args()
	cfg.lineups = cfg.report and not cfg.has("start_clock")
	if cfg.has("ref"):
		cfg.report = false
		cfg.lineups = false
	if cfg.has("net"):
		cfg.report = true
		cfg.lineups = true
	match_node.cfg = cfg
	add_child(match_node)
	match_node.finished.connect(func(s, g):
		match_node.queue_free()
		on_end.call(s, g))

## يبني إعدادات مباراة ناديي ضد خصم
var watch := false # المدرب يتفرج والكمبيوتر يلعب

func play_ucl() -> void:
	if Game.career.role == "player":
		Game.place_me()
	var cfg := club_cfg(Game.ucl_opponent(), 0)
	cfg.derby = true
	cfg.comp = Game.ucl_title()
	cfg.date = Press.date(int(Game.career.season), int(Game.career.round))
	cfg.lock = Game.career.role == "player" and Game.selection() != "out"
	start_match(cfg, func(s, _g):
		Game.ucl_result(s[0], s[1])
		hub())

func celebrate(kind: String) -> void:
	Game.career.party = ""
	Game.save()
	_clear()
	var p := Party.new()
	p.kind = kind
	p.club = Game.my_club()
	p.theme = theme
	layer.add_child(p)
	p.done.connect(hub)

func club_cfg(opp: Dictionary, human: int) -> Dictionary:
	var c := Game.career
	var mine: Dictionary = Game.my_club()
	var my_team := {"name": mine.name, "color": mine.color, "squad": c.squad, "formation": c.formation, "tactic": c.tactic}
	var other := {"name": opp.name, "color": opp.color, "squad": Game.squad_from(opp.players, int(opp.str))}
	var cfg := {"teams": [my_team, other] if human == 0 else [other, my_team], "human": human, "lock": c.role == "player", "minutes": 5}
	if c.role == "player":
		cfg.me_energy = c.energy
	else:
		cfg.manager = true
		cfg.president = Game.is_owner()
		cfg.auto = watch or cfg.president # الرئيس بيتفرج من المقصورة، مبيلعبش
		watch = false
	if c.role == "player" and Game.selection() == "bench":
		var s := Game.sim_score(Game.club_strength(int(c.club)), int(opp.str))
		var mg := int(s[0] * 0.6)
		var og := int(s[1] * 0.6)
		cfg.start_clock = 60.0
		cfg.start_score = [mg, og] if human == 0 else [og, mg]
		var sq: Array = c.squad.duplicate()
		var slot: int = {"GK": 0, "DF": 4, "MF": 8, "FW": 10}[Game.me().pos]
		sq.erase(Game.me())
		sq.insert(slot, Game.me())
		my_team.squad = sq
	return cfg

## قبل ماتش المسيرة: مقابلة كل فترة حسب مهنتك، وبعدين صافرة البداية
func play_career() -> void:
	var c := Game.career
	var who := "president" if c.role == "manager" and Game.is_owner() else ("manager" if c.role == "manager" else "player")
	var every := 4 if who == "president" else 2
	if int(c.round) % every == every - 1 and int(c.get("asked", -1)) != int(c.season) * 100 + int(c.round):
		c.asked = int(c.season) * 100 + int(c.round)
		Interviews.pre(self, who, int(c.round) / every, "قبل الماتش", _career_match)
		return
	_career_match()

func _career_match() -> void:
	var c := Game.career
	if c.role == "player":
		Game.place_me()
	var m := Game.my_match()
	var human := 0 if m[0] == int(c.club) else 1
	var cfg := club_cfg(Game.league().clubs[m[1 - human]], human)
	cfg.comp = str(Game.league().name)
	cfg.date = Press.date(int(c.season), int(c.round))
	start_match(cfg, func(s, g):
		var me_p: Footballer = match_node.locked()
		var cards: int = maxi(match_node.my_cards, me_p.data_cards if me_p else 0)
		var minutes := 30 if cfg.has("start_clock") else 90
		var hurt: int = match_node.injured_games
		var best: String = match_node.man_of_match()
		c.match_log = {"goals": match_node.goal_log.duplicate(true), "motm": best}
		var total: float = maxf(match_node.poss[0] + match_node.poss[1], 0.1)
		var both := [0, 1].map(func(k): return [match_node.poss[k] / total, match_node.shot_n[k], match_node.target_n[k], match_node.pass_n[k], match_node.corners[k], match_node.fouls[k]])
		if both[0][1] + both[1][1] + both[0][3] + both[1][3] > 0:
			c.match_log.stats = both if human == 0 else [both[1], both[0]]
		if match_node.sub_minute >= 0.0:
			minutes = maxi(1, int(match_node.sub_minute) - (60 if cfg.has("start_clock") else 0))
		last_note = "%d - %d  %s" % [s[0], s[1], Game.finish_round(s, g, minutes)]
		if hurt > 0:
			c.injury = maxi(c.injury, hurt)
			Game.news("إصابة خلال المباراة: غياب %d مباريات" % hurt)
			Game.save()
		if cards > 0:
			Game.book(cards)
		if c.role == "player":
			Game.place_me()
		Career.after_match(self, s[human], s[1 - human], g if c.role == "player" else 0))

## السوبر وبطولة الصيف: ماتشات قصيرة قبل الموسم
func play_pre() -> void:
	if Game.career.role == "player":
		Game.place_me()
	var cfg := club_cfg(Game.pre_opponent(), 0)
	cfg.comp = Game.pre_title()
	cfg.date = Press.date(int(Game.career.season), 0)
	cfg.minutes = 3
	cfg.lock = Game.career.role == "player" and Game.selection() != "out"
	start_match(cfg, func(s, _g):
		Game.pre_result(s[0], s[1])
		hub())

func play_cup() -> void:
	if Game.career.role == "player":
		Game.place_me()
	var cfg := club_cfg(Game.league().clubs[Game.cup_opponent()], 0)
	cfg.comp = Game.cup_name()
	cfg.date = Press.date(int(Game.career.season), int(Game.career.round))
	cfg.lock = Game.career.role == "player" and Game.selection() != "out"
	start_match(cfg, func(s, _g):
		Game.cup_result(s[0], s[1])
		Career.after_match(self, s[0], s[1]))

func nation_team(n: Dictionary) -> Dictionary:
	return {"name": n.name, "color": n.color, "squad": Game.squad_from(n.players, int(n.str))}

func friendly() -> void:
	var a: Dictionary = Game.pick(Game.world.nations.slice(0, 16))
	var b: Dictionary = Game.pick(Game.world.nations.slice(0, 16).filter(func(x): return x.name != a.name))
	start_match({"teams": [nation_team(a), nation_team(b)], "human": 0, "minutes": 5}, func(s, _g):
		screen("النتيجة", "%s  %d - %d  %s" % [a.name, s[0], s[1], b.name])
		button("القائمة الرئيسية", main_menu))

func choose_nation() -> void:
	screen("كأس العالم", "الأدوار الإقصائية — 16 منتخباً")
	var g := grid(4)
	for n in Game.world.nations:
		club_button(g, n, "%s (%d)" % [n.name, n.str], func():
			var others: Array = Game.world.nations.filter(func(x): return x.name != n.name)
			others.shuffle()
			cup = {"me": n, "teams": [n] + others.slice(0, 15), "log": ""}
			cup_screen())
	button("رجوع", main_menu)

func cup_screen() -> void:
	var names: Dictionary = {16: "دور الـ16", 8: "ربع النهائي", 4: "نصف النهائي", 2: "النهائي"}
	if cup.teams.size() == 1:
		screen("البطل: " + cup.teams[0].name, cup.log)
		button("القائمة الرئيسية", main_menu)
		return
	screen(names[cup.teams.size()], cup.log)
	var mine: Dictionary = cup.me
	var opp: Dictionary = cup.teams[1]
	text("%s  ×  %s" % [mine.name, opp.name], 32)
	button("العب المباراة (3D)", func():
		start_match({"teams": [nation_team(mine), nation_team(opp)], "human": 0, "minutes": 5}, func(s, _g): cup_round(s)))
	button("محاكاة", func(): cup_round(Game.sim_score(mine.str, opp.str)))
	button("انسحاب", main_menu)

func cup_round(s: Array) -> void:
	var mine: Dictionary = cup.teams[0]
	var won: bool = s[0] > s[1] or (s[0] == s[1] and randf() < 0.5)
	var line := "%s %d - %d %s%s" % [mine.name, s[0], s[1], cup.teams[1].name, " (ركلات ترجيح)" if s[0] == s[1] else ""]
	if not won:
		screen("خرجت من البطولة", line)
		button("القائمة الرئيسية", main_menu)
		return
	var next := [mine]
	for i in range(2, cup.teams.size(), 2):
		var a: Dictionary = cup.teams[i]
		var b: Dictionary = cup.teams[i + 1]
		var r := Game.sim_score(a.str, b.str)
		next.append(a if r[0] > r[1] or (r[0] == r[1] and randf() < 0.5) else b)
	cup.teams = next
	cup.log = "آخر نتيجة: " + line
	cup_screen()
