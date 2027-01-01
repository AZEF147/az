class_name Touchline
extends Control
## فوق الملعب: شريط التعليق المكتوب، أزرار الكاميرا والتخطي، ولوحة المدرب

const CAMS := ["بث", "بعيدة", "قريبة", "طولية", "من فوق", "منظور أول"]
const FILLER := [
	"%s بيحاول يبني الهجمة بهدوء", "إيقاع المباراة عالي و%s مسيطر دلوقتي", "المدرجات بتشجع %s بكل قوة",
	"%s بيدور على ثغرة في الدفاع", "تمريرات قصيرة ومتقنة من %s", "المدير الفني لـ%s واقف على الخط وبيوجه"]

var m: Node
var strip: Control
var line: Label
var queue: Array = []
var busy := 0.0
var quiet := 0.0
var skip_btn: Button
var cam_btn: Button
var coach: Control
var panel: Control
var out_pick := -1
var subs_left := 5
var speed_btn: Button
var menu_btn: Button
var menu: Control
var cam_note: Label

func _icon_button(pos: Vector2, art: Callable, cb: Callable) -> Button:
	var b := _pill("", pos, 52, cb)
	b.custom_minimum_size = Vector2(52, 42)
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(st).duplicate()
		sb.set_corner_radius_all(11)
		sb.set_border_width_all(1)
		sb.content_margin_left = 0
		sb.content_margin_right = 0
		b.add_theme_stylebox_override(st, sb)
	b.draw.connect(art.bind(b))
	return b

func _draw_camera(b: Button) -> void:
	var c := Color(1, 1, 1, 0.92)
	var o := b.size / 2.0
	b.draw_rect(Rect2(o + Vector2(-15, -8), Vector2(20, 17)), c)
	b.draw_colored_polygon(PackedVector2Array([o + Vector2(6, 0), o + Vector2(16, -9), o + Vector2(16, 10), o + Vector2(6, 2)]), c)
	b.draw_circle(o + Vector2(-9, -12), 4.0, c)
	b.draw_circle(o + Vector2(0, -12), 4.0, c)

func _draw_lines(b: Button) -> void:
	var o := b.size / 2.0
	for i in 3:
		b.draw_rect(Rect2(o + Vector2(-12, -10 + i * 8.5), Vector2(24, 3.5)), Color(1, 1, 1, 0.92))

func _next_camera() -> void:
	Game.settings.cam = (_cam() + 1) % CAMS.size()
	Game.save_settings()
	cam_note.text = "كاميرا: " + CAMS[_cam()]
	cam_note.modulate.a = 1.0
	var tw := cam_note.create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(cam_note, "modulate:a", 0.0, 0.4)

## قايمة ☰: الماتش بيقف طول ما هي مفتوحة
func open_menu() -> void:
	if menu or panel or dressing or m.done:
		return
	m.set_physics_process(false)
	m.pad.visible = false
	var view := get_viewport_rect().size
	menu = Control.new()
	add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.35)
	menu.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var items: Array = [["▶  كمّل اللعب", close_menu, Color("#2ff0a8")]]
	if m.can_forward():
		for t in [[45.5, "الشوط التاني"], [60.0, "الدقيقة 60"], [75.0, "الدقيقة 75"], [85.0, "الدقيقة 85"]]:
			if t[0] > m.clock + 3.0:
				items.append(["⏩  قدّم لحد " + t[1], func():
					close_menu()
					m.forward_to(t[0]), Color(1, 1, 1, 0.35)])
	items.append(["⏭  خلّص الماتش", func():
		close_menu()
		m.get_parent().ask("تخطي المباراة؟", "لأ، كمّل اللعب", "أيوه، خلّصها بالمحاكاة", m._skip), Color("#ff6f91")])
	var y := 60.0
	menu.add_child(_label_at("الماتش واقف  •  الدقيقة %d" % int(m.clock), Vector2(view.x - 262, y)))
	y += 30.0
	for it in items:
		var b := _pill(it[0], Vector2(view.x - 262, y), 250, it[1], it[2])
		b.add_theme_font_size_override("font_size", 17)
		b.custom_minimum_size.y = 40
		b.reparent(menu)
		y += 46.0

func _label_at(t: String, pos: Vector2) -> Label:
	var l := PlayerCard._text(t, 16, Color("#ffc857"))
	l.position = pos
	l.size = Vector2(250, 26)
	return l

func close_menu() -> void:
	if menu:
		menu.queue_free()
		menu = null
		m.pad.visible = not m.cfg.get("auto", false) or m.cfg.get("ref", false)
		m.set_physics_process(true)

func _init(match_node: Node) -> void:
	m = match_node

func _pill(t: String, pos: Vector2, w: float, cb: Callable, col := Color(1, 1, 1, 0.35)) -> Button:
	var b := Button.new()
	b.text = t
	b.position = pos
	b.custom_minimum_size = Vector2(w, 46)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 19)
	for st in [["normal", Color(0.06, 0.06, 0.14, 0.72)], ["hover", Color(0.1, 0.1, 0.22, 0.85)], ["pressed", Color(0.18, 0.9, 0.62, 0.9)]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = st[1]
		sb.set_corner_radius_all(23)
		sb.border_color = col
		sb.set_border_width_all(2)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		b.add_theme_stylebox_override(st[0], sb)
	b.pressed.connect(cb)
	add_child(b)
	return b

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := get_viewport_rect().size
	# شريط التعليق جنب النتيجة
	strip = Panel.new()
	strip.position = Vector2(410, 16)
	strip.size = Vector2(400, 34)
	strip.position.y = 70 # تحت مربع الدعاء
	strip.modulate.a = 0.0
	strip.clip_contents = true
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.12, 0.82)
	sb.border_color = Color("#2ff0a8")
	sb.border_width_right = 6
	sb.set_corner_radius_all(6)
	strip.add_theme_stylebox_override("panel", sb)
	add_child(strip)
	line = Label.new()
	line.add_theme_font_size_override("font_size", 17)
	line.position = Vector2(-2000, 3)
	strip.add_child(line)
	# زرارين صغيرين فوق على اليمين: كاميرا، و☰ للإيقاف والتخطي
	cam_btn = _icon_button(Vector2(view.x - 124, 10), _draw_camera, _next_camera)
	if not m.cfg.has("net"):
		menu_btn = _icon_button(Vector2(view.x - 66, 10), _draw_lines, open_menu)
	else:
		cam_btn.position.x = view.x - 66
	cam_note = Label.new()
	cam_note.position = Vector2(view.x - 330, 58)
	cam_note.size = Vector2(318, 28)
	cam_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cam_note.add_theme_font_size_override("font_size", 17)
	cam_note.add_theme_constant_override("outline_size", 7)
	cam_note.add_theme_color_override("font_outline_color", Color.BLACK)
	cam_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cam_note.modulate.a = 0.0
	add_child(cam_note)
	skip_btn = _pill("تخطي اللقطة  ⏩", Vector2(view.x / 2 - 100, view.y - 72), 200, m.skip_scene, Color("#ffc857"))
	if m.cfg.get("president", false):
		President.box(self, view)
		_speed_button(view, view.y - 66.0)
	elif m.cfg.get("manager", false):
		_build_coach(view)

static func _cam() -> int:
	return int(Game.settings.get("cam", 0))

func push(t: String, urgent := false) -> void:
	if urgent:
		queue = [t]
		busy = minf(busy, 0.3)
	elif queue.size() < 2:
		queue.append(t)

func _process(delta: float) -> void:
	skip_btn.visible = not m.done and m.ff_to <= 0.0 and (m.celeb_t > 0.0 or m.replay.size() > 0 or m.intro_t > 0.0)
	if menu_btn:
		menu_btn.visible = not m.done and m.ff_to <= 0.0
	busy -= delta
	quiet += delta
	# يظهر مع الجملة ويختفي بعدها
	strip.modulate.a = move_toward(strip.modulate.a, 1.0 if quiet < 3.2 else 0.0, delta * 3.0)
	if busy <= 0.0 and not queue.is_empty():
		_show(queue.pop_front())
	elif quiet > 22.0 and not m.done and m.owner_p and not m.cfg.get("drill", false):
		push(FILLER[randi() % FILLER.size()] % m.cfg.teams[m.owner_p.side].name)

## العبارة تدخل من الشمال (أول الجملة العربي يبان الأول) وتقف
func _show(t: String) -> void:
	quiet = 0.0
	busy = 2.6
	line.text = t
	line.reset_size()
	var w := line.get_minimum_size().x
	line.position.x = -w
	var target := strip.size.x - w - 20.0
	if target < 8.0: # جملة أطول من الشريط: تتحرك كاملة
		var tw := line.create_tween()
		tw.tween_property(line, "position:x", target, 0.5)
		tw.tween_interval(0.8)
		tw.tween_property(line, "position:x", 8.0, 1.6)
		busy = 3.4
	else:
		line.create_tween().tween_property(line, "position:x", target, 0.45).set_ease(Tween.EASE_OUT)

# ---------- المدرب على الخط ----------
func _build_coach(view: Vector2) -> void:
	coach = Control.new()
	coach.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(coach)
	var y := view.y - 66.0
	var styles := ["دفاعي", "متوازن", "هجومي"]
	var side: int = m.cfg.human
	_pill("التبديلات", Vector2(22, y), 140, open_subs, Color("#2ff0a8"))
	var style_btn := _pill("الأسلوب: " + styles[int(m.cfg.teams[side].get("tactic", 1))], Vector2(174, y), 190, func(): pass)
	style_btn.pressed.connect(func():
		var t: int = (int(m.cfg.teams[side].get("tactic", 1)) + 1) % 3
		m.cfg.teams[side].tactic = t
		style_btn.text = "الأسلوب: " + styles[t]
		push("المدرب يغير الأسلوب إلى " + styles[t], true))
	_speed_button(view, y)
	speed_btn.position.x = 376 # بعيد عن زرار الجري

func open_subs() -> void:
	if panel or m.done:
		return
	out_pick = -1
	m.set_physics_process(false)
	_subs_panel()

func close_subs() -> void:
	if panel:
		panel.queue_free()
		panel = null
	m.set_physics_process(true)
	if dressing: # نحدّث الوشوش بعد التبديل
		var old := dressing
		old.queue_free()
		var fresh := Dressing.new(m)
		fresh.team_said = old.team_said
		fresh.talks_left = old.talks_left
		fresh.reply = old.reply
		dressing = fresh
		add_child(fresh)
		fresh.subs.connect(open_subs)
		fresh.done.connect(func():
			fresh.queue_free()
			dressing = null
			m.halted = false)

func _subs_panel() -> void:
	if panel:
		panel.queue_free()
	var view := get_viewport_rect().size
	panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#0d0a26")
	sb.border_color = Color("#2ff0a8")
	sb.border_width_top = 5
	sb.set_corner_radius_all(22)
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(24, 20)
	panel.size = view - Vector2(48, 40)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var side: int = m.cfg.human
	var team: Array = m.team(side)
	v.add_child(PlayerCard._text("التبديلات  •  فاضل %d" % subs_left, 26, Color("#ffcb3d")))
	v.add_child(PlayerCard._text("اختار الخارج من الملعب وبعدين البديل من الدكة" if out_pick < 0 else "مين ينزل بدل %s؟" % team[out_pick].data.name, 18, Color("#a9a4d6")))
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 16)
	v.add_child(cols)
	for half_i in 2:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(col)
		col.add_child(PlayerCard._text("▼ في الملعب" if half_i == 0 else "▲ دكة البدلاء", 20, Color("#ff6f91") if half_i == 0 else Color("#2ff0a8")))
		var sc := ScrollContainer.new()
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		col.add_child(sc)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(list)
		var people: Array = team if half_i == 0 else m.bench(side)
		for i in people.size():
			var d: Dictionary = people[i].data if half_i == 0 else people[i]
			var card := PlayerCard.make(d, m.cfg.teams[side].color, people[i].energy if half_i == 0 else 100.0, half_i == 0 and i == out_pick)
			if half_i == 0:
				card.pressed.connect(func():
					out_pick = i
					_subs_panel())
			else:
				card.pressed.connect(func():
					if out_pick >= 0 and subs_left > 0:
						m.substitute(side, out_pick, d)
						subs_left -= 1
						out_pick = -1
						_subs_panel())
			list.add_child(card)
	var back := Button.new()
	back.text = "تم  ✓"
	back.custom_minimum_size.y = 56
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(close_subs)
	v.add_child(back)

# ---------- غرفة اللبس ----------
var dressing: Dressing

func open_dressing() -> void:
	dressing = Dressing.new(m)
	add_child(dressing)
	dressing.subs.connect(open_subs)
	dressing.done.connect(func():
		dressing.queue_free()
		dressing = null
		m.halted = false)

func _speed_button(view: Vector2, y: float) -> void:
	speed_btn = _pill("السرعة ×1", Vector2(view.x - 172, y), 150, func():
		m.sim_speed = {1: 2, 2: 4, 4: 1}[m.sim_speed]
		speed_btn.text = "السرعة ×%d" % m.sim_speed)
