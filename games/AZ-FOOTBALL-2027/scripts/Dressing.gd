class_name Dressing
extends Control
## غرفة اللبس بين الشوطين: كل اللاعبين قاعدين، والمدير الفني يكلمهم جماعة وفردي

signal done
signal subs

const TALKS := [["fire", "عايز أشوف روح وقتال!"], ["calm", "اهدوا وحافظوا على الكورة"], ["praise", "أنتم ممتازين، كملوا كده"], ["angry", "المستوى ده مش مقبول!"]]
# تأثير الكلام حسب النتيجة: خسران، تعادل، كسبان
const EFFECT := {"fire": [0.06, 0.05, 0.02], "calm": [0.0, 0.03, 0.06], "praise": [-0.04, 0.01, 0.04], "angry": [0.03, -0.02, -0.05]}

var m: Node
var side := 0
var people: Array[Footballer] = []
var coach: Footballer
var panel: PanelContainer
var box: VBoxContainer
var team_said := false
var talks_left := 3
var reply := "نهاية الشوط الأول. اللعيبة مستنية كلامك يا كوتش."
var t := 0.0
var talking := 0.0

func _init(match_node: Node) -> void:
	m = match_node
	side = m.cfg.human

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_room()
	panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.04, 0.14, 0.92)
	sb.set_corner_radius_all(22)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	var view := get_viewport_rect().size
	panel.position = Vector2(20, view.y * 0.4)
	panel.size = Vector2(view.x - 40, view.y * 0.6 - 12)
	add_child(panel)
	refresh()

func _room() -> void:
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(holder)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	holder.add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#11132a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#dfe4ff")
	env.ambient_light_energy = 0.65
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 20, 0)
	sun.light_energy = 0.7
	sun.shadow_enabled = true
	root.add_child(sun)
	var col := Color(m.cfg.teams[side].color)
	_box(root, Vector3(12, 0.2, 10), Vector3(0, -0.1, 0), Color("#6c6f80"))
	_box(root, Vector3(12, 4, 0.2), Vector3(0, 2, -3.1), Color("#242a4d"))
	for s in [-1.0, 1.0]:
		_box(root, Vector3(0.2, 4, 8), Vector3(s * 5.0, 2, 0), Color("#1e2342"))
		_box(root, Vector3(0.75, 0.12, 3.8), Vector3(s * 3.9, 0.5, 0.1), Color("#b98a55"))
	_box(root, Vector3(7.2, 0.12, 0.75), Vector3(0, 0.5, -2.4), Color("#b98a55"))
	for i in 9: # خزن اللبس
		var x := (i - 4) * 0.95
		_box(root, Vector3(0.85, 1.6, 0.14), Vector3(x, 2.0, -2.95), col.darkened(0.25))
		_box(root, Vector3(0.4, 0.55, 0.05), Vector3(x, 2.15, -2.86), col)
	_box(root, Vector3(2.0, 1.2, 0.08), Vector3(-3.4, 2.2, -2.85), Color("#f4f6ff"))
	_box(root, Vector3(1.6, 0.8, 0.02), Vector3(-3.4, 2.2, -2.8), Color("#1f7a42"))
	var spots := []
	for i in 5:
		spots.append([Vector3((i - 2) * 1.35, 0, -2.3), -PI / 2])
	for i in 3:
		spots.append([Vector3(-3.8, 0, -1.2 + i * 1.3), 0.0])
		spots.append([Vector3(3.8, 0, -1.2 + i * 1.3), PI])
	var team: Array = m.team(side)
	for i in team.size():
		var p := Footballer.new()
		p.data = team[i].data
		p.hero = true
		p.lite = true
		p.build(col, Color("#f2f2f2") if col.get_luminance() < 0.5 else Color("#17181c"))
		p.position = spots[i][0]
		p.rotation.y = spots[i][1]
		root.add_child(p)
		p.sit()
		people.append(p)
	coach = Footballer.new()
	coach.data = {"name": Game.career.name if Game.career.has("name") else ""}
	if Game.career.get("role", "") == "manager":
		coach.data["look"] = Game.settings.look
	coach.hero = true
	coach.build(Color("#15161f"), Color("#15161f"), true)
	coach.position = Vector3(1.4, 0, 0.5)
	coach.rotation.y = PI / 2 + 0.35
	root.add_child(coach)
	var cam := Camera3D.new()
	cam.fov = 58
	cam.position = Vector3(0, 3.5, 4.6)
	root.add_child(cam)
	cam.look_at(Vector3(0, -0.45, -1.2))

func _box(root: Node3D, size_v: Vector3, pos: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size_v
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	root.add_child(mi)

func _process(delta: float) -> void:
	t += delta
	talking -= delta
	coach.idle(t, talking > 0.0)
	for i in people.size():
		people[i].idle(t + i, false)

func _label(t_: String, size_px: int, c := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t_
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", c)
	box.add_child(l)
	return l

func _button(t_: String, parent: Node, cb: Callable, col := Color("#322a68")) -> Button:
	var b := Button.new()
	b.text = t_
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 48
	b.add_theme_font_size_override("font_size", 19)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col.darkened(0.35) if st == "disabled" else (col.lightened(0.15) if st == "pressed" else col)
		sb.set_corner_radius_all(14)
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _row() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	box.add_child(h)
	return h

func refresh(chosen := -1) -> void:
	if box:
		panel.remove_child(box)
		box.queue_free()
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var mine: int = m.score[side]
	var theirs: int = m.score[1 - side]
	_label("غرفة اللبس  •  %d - %d" % [mine, theirs], 23, Color("#ffcb3d"))
	_label(reply, 18)
	if not team_said:
		var g := GridContainer.new()
		g.columns = 4
		box.add_child(g)
		for talk in TALKS:
			_button(talk[1], g, func(): team_talk(talk[0]))
	elif chosen >= 0:
		var d: Dictionary = m.team(side)[chosen].data
		_label("بتكلم %s" % d.name, 20, Color("#2ff0a8"))
		var h := _row()
		for opt in [["trust", "أنا واثق فيك"], ["role", "التزم بدورك"], ["run", "اجري أكتر!"]]:
			_button(opt[1], h, func(): player_talk(chosen, opt[0]))
	else:
		_label("اختار لاعب تكلمه لوحده (فاضل %d)" % talks_left, 17, Color("#a9a4d6"))
	var cards := GridContainer.new()
	cards.columns = 6
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(cards)
	var team: Array = m.team(side)
	for i in team.size():
		var c := PlayerCard.make(team[i].data, m.cfg.teams[side].color, team[i].energy, i == chosen, true)
		c.pressed.connect(func():
			if team_said and talks_left > 0:
				refresh(i))
		cards.add_child(c)
	var bottom := _row()
	_button("التبديلات", bottom, func(): subs.emit(), Color("#1c6b8a"))
	var styles := ["دفاعي", "متوازن", "هجومي"]
	_button("الأسلوب: " + styles[int(m.cfg.teams[side].get("tactic", 1))], bottom, func():
		m.cfg.teams[side].tactic = (int(m.cfg.teams[side].get("tactic", 1)) + 1) % 3
		refresh(chosen), Color("#5a3b8c"))
	_button("يلا للشوط التاني  ▶", bottom, func(): done.emit(), Color("#0f8f66"))

func team_talk(kind: String) -> void:
	var diff: int = m.score[side] - m.score[1 - side]
	var effect: float = EFFECT[kind][clampi(signi(diff), -1, 1) + 1]
	for p in m.team(side):
		p.boost = 1.0 + effect
		p.energy = minf(100.0, p.energy + 8.0)
	team_said = true
	talking = 2.5
	reply = "اللعيبة قامت متحمسة! الكلام جه في وقته." if effect >= 0.04 else ("اللعيبة هزت راسها وفهمت المطلوب." if effect >= 0.0 else "الجو اتوتر… الكلام ما عجبهمش.")
	refresh()

func player_talk(i: int, kind: String) -> void:
	var p: Footballer = m.team(side)[i]
	var good := true
	if kind == "trust":
		p.boost += 0.04
	elif kind == "role":
		p.boost += 0.02
		p.energy = minf(100.0, p.energy + 5.0)
	else:
		good = p.energy > 60.0
		p.boost += 0.06 if good else -0.04
	talks_left -= 1
	talking = 1.8
	reply = "%s: %s" % [p.data.name, "تمام يا كوتش، مش هخذلك." if good else "أنا تعبان يا كوتش، مش قادر أكتر من كده."]
	refresh()
