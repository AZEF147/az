class_name Party
extends Control
## فيديو قصير لاحتفال الفريق بالبطولة

signal done

var kind := "league"
var club := {}
var hero := ""
var cam: Camera3D
var people: Array[Footballer] = []
var cup: Node3D
var t := 0.0
var ended := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	env.background_color = Color("#070a1c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b9c2ea")
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var col := Color(club.color)
	_box(root, Vector3(60, 0.2, 40), Vector3(0, -0.1, 0), Color("#2a8a43"))
	_box(root, Vector3(9, 0.6, 3.2), Vector3(0, 0.3, 0), Color("#1a1440"))
	_box(root, Vector3(9.1, 0.12, 3.3), Vector3(0, 0.6, 0), Color("#ffcb3d"))
	for i in 160: # الجماهير
		var x := (i % 40) * 0.8 - 16.0
		var row := i / 40
		_box(root, Vector3(0.45, 0.7, 0.3), Vector3(x + randf_range(-0.1, 0.1), 1.0 + row * 0.8, -9.0 - row), col.lerp(Color.WHITE, randf() * 0.6).darkened(randf() * 0.4))
	var spots := [Vector3(0, 0.66, 0.6), Vector3(-1.2, 0.66, 0.3), Vector3(1.2, 0.66, 0.3), Vector3(-2.3, 0.66, 0.6), Vector3(2.3, 0.66, 0.6), Vector3(-3.4, 0.66, 0), Vector3(3.4, 0.66, 0),
		Vector3(-1.7, 0.66, -0.8), Vector3(1.7, 0.66, -0.8), Vector3(-0.6, 0.66, -0.9), Vector3(0.6, 0.66, -0.9)]
	for i in spots.size():
		var p := Footballer.new()
		p.data = {"name": ""}
		p.hero = true
		p.lite = true
		p.build(col, Color("#f2f2f2") if col.get_luminance() < 0.5 else Color("#17181c"))
		p.position = spots[i]
		p.facing = Vector3(0, 0, 1)
		p.rotation.y = -PI / 2
		root.add_child(p)
		people.append(p)
	cup = Node3D.new()
	root.add_child(cup)
	var gold := Color("#ffcb3d") if kind != "ucl" else Color("#dfe6f2")
	_cyl(cup, 0.34, 0.14, 0.42, Vector3(0, 0.46, 0), gold)
	_cyl(cup, 0.05, 0.08, 0.2, Vector3(0, 0.15, 0), gold.darkened(0.2))
	_cyl(cup, 0.18, 0.2, 0.08, Vector3(0, 0.02, 0), Color("#2a2140"))
	for s in [-1.0, 1.0]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.11
		tm.outer_radius = 0.15
		ring.mesh = tm
		ring.material_override = _mat(gold, true)
		ring.position = Vector3(s * 0.34, 0.5, 0)
		ring.rotation.x = PI / 2
		cup.add_child(ring)
	for c in [col, Color("#ffcb3d"), Color.WHITE]:
		var fx := CPUParticles3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.1, 0.16)
		var m := _mat(c, false)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		q.material = m
		fx.mesh = q
		fx.amount = 140
		fx.lifetime = 4.0
		fx.preprocess = 2.0
		fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		fx.emission_box_extents = Vector3(9, 0.2, 4)
		fx.position = Vector3(0, 7, 0)
		fx.direction = Vector3(0, -1, 0)
		fx.gravity = Vector3(0, -0.8, 0)
		fx.initial_velocity_min = 0.5
		fx.initial_velocity_max = 1.6
		fx.angular_velocity_min = -200.0
		fx.angular_velocity_max = 200.0
		root.add_child(fx)
	cam = Camera3D.new()
	cam.fov = 42
	root.add_child(cam)
	cam.current = true
	var title := Label.new()
	title.text = "%s\n%s — %s" % ["أبطال!", Trophy.NAMES[kind], club.name]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", load("res://fonts/bold.tres"))
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color("#ffe27a"))
	title.add_theme_color_override("font_outline_color", Color("#0b0a20"))
	title.add_theme_constant_override("outline_size", 14)
	add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 20
	var skip := Button.new()
	skip.text = "متابعة  ⏩"
	skip.custom_minimum_size = Vector2(240, 60)
	add_child(skip)
	skip.position = get_viewport_rect().size - Vector2(270, 90)
	skip.pressed.connect(_end)
	var a := AudioStreamPlayer.new()
	a.stream = load("res://audio/goal.wav")
	add_child(a)
	a.play()

func _mat(c: Color, metal: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if metal:
		m.metallic = 0.7
		m.roughness = 0.25
		m.emission_enabled = true
		m.emission = c.darkened(0.6)
	else:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func _box(root: Node3D, size_: Vector3, pos: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size_
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	mi.material_override = m
	mi.position = pos
	root.add_child(mi)

func _cyl(root: Node3D, top: float, bottom: float, h: float, pos: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var b := CylinderMesh.new()
	b.top_radius = top
	b.bottom_radius = bottom
	b.height = h
	mi.mesh = b
	mi.material_override = _mat(c, true)
	mi.position = pos
	root.add_child(mi)

func _process(delta: float) -> void:
	t += delta
	var lift := clampf((t - 1.5) / 1.2, 0.0, 1.0)
	for i in people.size():
		var p := people[i]
		p.animate(delta)
		if i == 0:
			p.hold_up = 0.2 if lift > 0.2 else 0.0
		else:
			p.cheer = 0.3
			p.position.y = 0.66 + maxf(0.0, sin(t * 7.0 + i * 1.7)) * 0.28 * lift
	cup.position = Vector3(0, lerpf(1.45, 2.75, lift) + sin(t * 5.0) * 0.06 * lift, 0.95)
	var a := sin(t * 0.32) * 0.55
	var dist := lerpf(12.0, 7.5, clampf(t / 8.0, 0.0, 1.0))
	cam.position = Vector3(sin(a) * dist, 3.0, cos(a) * dist)
	cam.look_at(Vector3(0, 1.9, 0))
	if t > 12.0:
		_end()

func _end() -> void:
	if not ended:
		ended = true
		done.emit()
