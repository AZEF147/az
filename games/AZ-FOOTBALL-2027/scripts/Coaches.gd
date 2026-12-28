class_name Coaches
extends Node
## المدربين على الخط: تعليمات، احتفال بالهدف وبالفوز، وسلام في آخر الماتش

signal over

var m: Node3D
var men: Array[Footballer] = []
var home: Array[Vector3] = []
var cine := false # الكاميرا معانا مش مع الماتش
var t := 0.0
var _phase := 0.0
var _hold := [0.0, 0.0]
var _next := 9.0
var _pip: Control
var _pip_cam: Camera3D
var _pip_side := 0
var _pip_t := 0.0
var _caption: Label
var _skip: Button

func setup(match_node: Node3D) -> void:
	m = match_node
	for side in 2:
		var c := Footballer.new()
		c.data = {"name": "المدرب"}
		if side == m.human_side() and m.cfg.get("manager", false):
			c.data["look"] = Game.settings.look
		var suit := Color("#1c2438") if side == 0 else Color("#3a3d46")
		c.build(suit, Color("#14171f"), true)
		c.tie(Color(m.cfg.teams[side].color))
		var at := Vector3(-13.0 if side == 0 else 13.0, 0, -(m.HW + 2.0))
		c.position = at
		c.facing = Vector3(0, 0, 1)
		m.add_child(c)
		men.append(c)
		home.append(at)

func title(side: int) -> String:
	return "مدرب %s" % m.cfg.teams[side].name

func goal(side: int) -> void:
	_hold[side] = 4.0
	men[side].act("jump", 4.0)
	men[1 - side].act("angry", 4.0)
	_hold[1 - side] = 4.0

## لقطة قريبة من قدام المدرب
func _frame(cam: Camera3D, at: Vector3, dist: float, swing: float) -> void:
	cam.fov = 30.0
	cam.position = at + Vector3(sin(swing) * dist, 1.9, cos(swing) * dist)
	cam.look_at(at + Vector3(0, 1.15, 0))

func goal_cut(side: int) -> void:
	_close_pip()
	_frame(m.cam, men[side].position, 5.2, sin(t * 0.8) * 0.35)

func _process(delta: float) -> void:
	t += delta
	var live: bool = not m.done and not m.halted and m.intro_t <= 0.0
	for i in 2:
		var c := men[i]
		_hold[i] = maxf(0.0, _hold[i] - delta)
		if not cine:
			c.vel = Vector3.ZERO
			if live and _hold[i] <= 0.0: # بيتحرك في منطقته ورا الكرة
				var want := clampf(home[i].x + m.ball.position.x * 0.12, home[i].x - 4.0, home[i].x + 4.0)
				var step := clampf(want - c.position.x, -1.0, 1.0)
				if absf(step) > 0.3:
					c.vel = Vector3(step * 1.6, 0, 0)
					c.position += c.vel * delta
			var look: Vector3 = m.ball.position - c.position
			c.facing = c.vel.normalized() if c.vel.length() > 0.4 else Vector3(look.x, 0, maxf(look.z, 4.0)).normalized()
		c.animate(delta)
	if _pip_t > 0.0:
		_pip_t -= delta
		if _pip_cam:
			_frame(_pip_cam, men[_pip_side].position, 3.6, sin(t * 0.7) * 0.25)
		if _pip_t <= 0.0 or not live:
			_close_pip()
	if live and not cine and m.celeb_t <= 0.0 and m.replay.is_empty():
		_next -= delta
		if _next <= 0.0:
			_next = randf_range(22.0, 34.0)
			instruct(randi() % 2)

## تعليمات من الخط في شاشة صغيرة من غير ما اللعب يقف
func instruct(side: int) -> void:
	var order: String = m.cfg.teams[side].name
	men[side].act("point", 3.4)
	_hold[side] = 3.4
	m.say("%s واقف على الخط وبيدّي تعليمات" % title(side))
	if int(Game.settings.quality) < 2 or DisplayServer.get_name() == "headless":
		return
	_close_pip()
	_pip_side = side
	_pip_t = 3.2
	var view: Vector2 = m.hud.get_viewport().get_visible_rect().size
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.1, 0.95)
	sb.border_color = Color(m.cfg.teams[side].color)
	sb.border_width_bottom = 4
	sb.set_content_margin_all(3)
	panel.add_theme_stylebox_override("panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = Vector2(view.x - 318, 70)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)
	var holder := SubViewportContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(holder)
	var vp := SubViewport.new()
	vp.size = Vector2i(300, 168)
	vp.world_3d = m.get_viewport().world_3d
	holder.add_child(vp)
	_pip_cam = Camera3D.new()
	vp.add_child(_pip_cam)
	_pip_cam.current = true
	var l := Label.new()
	l.text = "تعليمات %s" % title(side)
	l.add_theme_font_size_override("font_size", 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.custom_minimum_size.x = 300
	box.add_child(l)
	_pip = panel
	m.hud.add_child(panel)
	_frame(_pip_cam, men[side].position, 3.6, 0.0)

func _close_pip() -> void:
	_pip_t = 0.0
	_pip_cam = null
	if is_instance_valid(_pip):
		_pip.queue_free()
	_pip = null

func _say_big(text: String) -> void:
	_caption.text = text

## نهاية الماتش: فرحة الكسبان وبعدين السلام
func ceremony() -> void:
	if cine:
		return
	_close_pip()
	cine = true
	_phase = 0.0
	var view: Vector2 = m.hud.get_viewport().get_visible_rect().size
	_caption = m._label(34, Control.PRESET_CENTER_BOTTOM)
	_caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_caption.position.y -= 24
	_skip = Button.new()
	_skip.text = "تخطي ▸▸"
	_skip.position = Vector2(view.x - 190, 24)
	_skip.size = Vector2(160, 52)
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.add_theme_font_override("font", load("res://fonts/bold.tres"))
	_skip.pressed.connect(_finish)
	m.hud.add_child(_skip)
	await over

func _finish() -> void:
	if not cine:
		return
	_phase = 99.0
	_caption.queue_free()
	_skip.queue_free()
	over.emit()

func _physics_process(delta: float) -> void:
	if not cine or _phase >= 99.0:
		return
	_phase += delta
	m.lbl_msg.text = ""
	if m.lbl_name:
		m.lbl_name.visible = false
	var winner: int = 0 if m.score[0] > m.score[1] else (1 if m.score[1] > m.score[0] else -1)
	var star: int = winner if winner >= 0 else m.human_side()
	for p in m.players:
		p.vel = Vector3.ZERO
		if p.side == winner:
			p.cheer = 0.2
		p.animate(delta)
	if _phase < 3.4:
		var c := men[star]
		c.facing = Vector3(0, 0, 1)
		c.act("fist" if winner >= 0 else "clap", 0.2)
		if winner >= 0:
			men[1 - star].act("angry", 0.2)
		_say_big(("فرحة %s بالفوز" % title(star)) if winner >= 0 else ("%s بيحيّي الجماهير" % title(star)))
		_frame(m.cam, c.position, lerpf(6.0, 3.8, _phase / 3.4), lerpf(-0.6, 0.45, _phase / 3.4))
		return
	if winner >= 0 and _phase < 5.8: # المدرب الخسران زعلان
		var sad := men[1 - winner]
		sad.facing = Vector3(0, 0, 1)
		sad.act("angry" if _phase < 4.6 else "sad", 0.2)
		_say_big("%s زعلان من الخسارة" % title(1 - winner))
		_frame(m.cam, sad.position, 4.0, lerpf(0.4, -0.3, (_phase - 3.4) / 2.4))
		return
	var meet := Vector3(0, 0, -(m.HW + 1.6))
	var arrived := true
	for i in 2:
		var c := men[i]
		# كل واحد مزاح نص كتف عشان الإيدين اليمين يتقابلوا
		var spot := meet + Vector3(-0.47 if i == 0 else 0.47, 0, -0.19 if i == 0 else 0.19)
		var to := spot - c.position
		if to.length() > 0.08:
			arrived = false
			c.vel = to.limit_length(1.0) * 6.5
			c.position += c.vel * delta if to.length() > (c.vel * delta).length() else to
			c.facing = to.normalized()
		else:
			c.vel = Vector3.ZERO
			c.facing = Vector3(1 if i == 0 else -1, 0, 0)
			c.act("shake", 0.2)
	_say_big("المدربين بيسلّموا على بعض" if arrived else "")
	_frame(m.cam, meet, 4.0, sin((_phase - 3.4) * 0.35) * 0.3)
	if _phase > (11.0 if winner >= 0 else 9.0):
		_finish()
