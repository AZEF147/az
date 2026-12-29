class_name Gala
extends RefCounted
## حفل الجوايز: مسرح ثلاثي الأبعاد، مذيع بينادي المرشحين، وبعدين اسم الفايز وهو طالع يستلم الكاس

static func _mat(c: Color, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = 0.3 if metal > 0.0 else 0.8
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

static func _mesh(parent: Node3D, mesh: Mesh, m: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi

static func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	return c

## الكاس: تصميمنا (كرة ذهبية، حذاء، أو كأس)
static func _trophy(kind: String) -> Node3D:
	var n := Node3D.new()
	var gold := _mat(Color("#f2bd3a"), 0.85, 0.12)
	_mesh(n, _cyl(0.1, 0.13, 0.08), _mat(Color("#1a1430")), Vector3(0, 0.04, 0))
	if kind == "boot":
		var sole := BoxMesh.new()
		sole.size = Vector3(0.3, 0.07, 0.12)
		_mesh(n, sole, gold, Vector3(0.02, 0.2, 0))
		var heel := BoxMesh.new()
		heel.size = Vector3(0.13, 0.15, 0.12)
		_mesh(n, heel, gold, Vector3(-0.07, 0.3, 0))
		_mesh(n, _cyl(0.025, 0.04, 0.1), gold, Vector3(0, 0.12, 0))
	elif kind in ["ball", "afball", "fifa", "uefa", "young"]:
		_mesh(n, _cyl(0.04, 0.09, 0.18), gold, Vector3(0, 0.17, 0))
		var s := SphereMesh.new()
		s.radius = 0.14
		s.height = 0.28
		_mesh(n, s, gold, Vector3(0, 0.39, 0))
	else:
		_mesh(n, _cyl(0.03, 0.08, 0.2), gold, Vector3(0, 0.18, 0))
		_mesh(n, _cyl(0.16, 0.05, 0.22), gold, Vector3(0, 0.39, 0))
	return n

## المسرح (بيتبني جوه Scene3D)
static func stage(sc) -> void:
	var root: Node3D = sc.root
	sc.box(Vector3(12, 0.1, 6), Vector3(0, -0.05, 0.4), Color("#141a2e"))
	sc.box(Vector3(12, 0.04, 0.08), Vector3(0, 0.02, 1.9), Color("#f2bd3a"))
	sc.box(Vector3(12, 5, 0.1), Vector3(0, 2.4, -1.7), Color("#0c1024"))
	for i in 22: # ستارة حمرا على الجنبين
		var x := 2.6 + i * 0.16
		for s in [-1.0, 1.0]:
			_mesh(root, _cyl(0.11, 0.11, 4.6), _mat(Color("#7a0f22") if i % 2 == 0 else Color("#5c0a19")), Vector3(s * x, 2.3, -1.45 + (i % 2) * 0.06))
	sc.label3("AZ FOOTBALL 2027", Vector3(0, 2.28, -1.62), 0.0036, Color("#f2bd3a"))
	sc.label3("Az future studio", Vector3(0, 2.01, -1.62), 0.0022, Color("#35d07f"))
	for i in 17: # لمبات حوالين الشاشة
		var b := SphereMesh.new()
		b.radius = 0.028
		b.height = 0.056
		for y in [1.84, 2.48]:
			_mesh(root, b, _mat(Color("#ffe29a"), 0.0, 2.0), Vector3(-1.6 + i * 0.2, y, -1.6))
	for s in [-1.0, 1.0]:
		var spot := SpotLight3D.new()
		spot.position = Vector3(s * 1.8, 3.6, 1.6)
		spot.light_color = Color("#fff0c8")
		spot.light_energy = 1.5
		spot.spot_range = 8.0
		spot.spot_angle = 20.0
		root.add_child(spot)
		spot.look_at(Vector3(s * 0.25, 0.7, 0))
		sc.spots.append(spot)
	# المذيع والمايك
	sc.speaker = sc.person(Color("#111827"), Color("#0e0f14"), Vector3(1.25, 0, 0.1), Vector3(-0.35, 0, 1), false)
	sc.box(Vector3(0.45, 1.0, 0.35), Vector3(1.2, 0.5, 0.55), Color("#2a2140"))
	sc.box(Vector3(0.02, 0.22, 0.02), Vector3(1.15, 1.1, 0.55), Color("#111111"))
	sc.box(Vector3(0.07, 0.09, 0.07), Vector3(1.15, 1.22, 0.53), Color("#111111"))
	_mesh(root, _cyl(0.22, 0.26, 0.85), _mat(Color("#1b2140")), Vector3(0.6, 0.43, 0.35))
	# الحضور من ضهرهم
	for row in 2:
		for i in 11:
			var x := -3.0 + i * 0.6 + row * 0.3
			var z := 2.55 + row * 0.55
			var head := SphereMesh.new()
			head.radius = 0.12
			head.height = 0.26
			_mesh(root, head, _mat(Color("#07090f")), Vector3(x, 0.28 - row * 0.05, z))
			_mesh(root, _cyl(0.14, 0.25, 0.3), _mat(Color("#05060b")), Vector3(x, 0.06 - row * 0.05, z))
	sc.cam.position = Vector3(0.0, 1.6, 5.35)
	sc.cam.look_at(Vector3(0, 0.85, 0))

static func _club_color(name: String) -> Color:
	for l in Game.world.leagues:
		for club in l.clubs:
			if club.name == name:
				return Color(club.color)
	return Color("#1d4ed8")

static func _confetti(root: Node3D) -> void:
	for col in [Color("#f2bd3a"), Color.WHITE, Color("#2ff0a8")]:
		var p := CPUParticles3D.new()
		p.amount = 70
		p.lifetime = 4.0
		p.one_shot = true
		p.explosiveness = 0.35
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(2.2, 0.1, 0.8)
		p.direction = Vector3.DOWN
		p.spread = 30.0
		p.initial_velocity_min = 0.3
		p.initial_velocity_max = 1.0
		p.gravity = Vector3(0, -1.1, 0)
		p.angle_max = 360.0
		var q := BoxMesh.new()
		q.size = Vector3(0.05, 0.008, 0.035)
		q.material = _mat(col, 0.0, 0.6)
		p.mesh = q
		p.position = Vector3(0, 3.3, 0.2)
		root.add_child(p)
		p.emitting = true

static func _applause(sc) -> void:
	var a := AudioStreamPlayer.new()
	a.stream = load("res://audio/goal.wav")
	a.volume_db = linear_to_db(maxf(float(Game.settings.get("vol_crowd", 70)) / 100.0, 0.0001))
	sc.add_child(a)
	a.play()

static func show(ui, list: Array, step: int, then: Callable) -> void:
	var a: Dictionary = list[step]
	var v: VBoxContainer = ui.scene_screen("gala", Color("#1d4ed8"), "حفل الجوايز  •  %d من %d" % [step + 1, list.size()])
	var sc = ui.scene3d
	var head: Label = ui.label(v, a.title, 30, ui.GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var info: Label = ui.label(v, "", 22)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var act: HBoxContainer = ui.hbox(v)
	var go_next := func():
		Voice.stop()
		Awards.gala(ui, step + 1, then)
	var next: Button = ui.primary(ui.button("الجايزة اللي بعدها" if step < list.size() - 1 else "إنهاء الحفل", go_next, act))
	next.disabled = true
	ui.button("تخطي الحفل", func():
		Voice.stop()
		Awards.gala(ui, list.size(), then), act)
	if a.top.is_empty():
		info.text = "مفيش مرشحين السنة دي"
		next.disabled = false
		return
	var w: Dictionary = a.top[0]
	var names: Array = a.top.map(func(x): return str(x.name))
	info.text = "المرشحين:  " + "  •  ".join(names)
	var welcome := "أهلاً بيكم في حفل الجوايز. " if step == 0 else ""
	Voice.speak("%sالمرشحين لجايزة %s هم: %s" % [welcome, a.title, "، ".join(names.map(func(n): return Voice.arabic(n)))], true)
	var trophy := _trophy(a.kind)
	trophy.position = Vector3(0.6, 0.86, 0.35)
	sc.root.add_child(trophy)
	var coach: bool = a.kind == "coach"
	var winner: Footballer = sc.person(_club_color(w.club), Color("#f2f2f2"), Vector3(-4.2, 0, 0.3), Vector3(1, 0, 0), false,
		Game.settings.look if w.get("me", false) else {}, coach)
	winner.data["name"] = w.name
	sc.people.erase(winner)
	sc.walker = winner
	var tw: Tween = sc.create_tween()
	tw.tween_interval(4.5)
	tw.tween_callback(func():
		info.text = "والفايز هو..."
		info.add_theme_font_size_override("font_size", 30)
		sc.suspense = 2.4
		Voice.speak("والفايز هو", true))
	tw.tween_interval(2.6)
	tw.tween_callback(func():
		info.text = "★  %s  ★\n%s%s" % [w.name, w.club, "  •  مبروك! الجايزة بتاعتك" if w.get("me", false) else ""]
		info.add_theme_color_override("font_color", ui.ACCENT)
		Voice.speak("%s! مبروك" % Voice.arabic(w.name), true)
		_applause(sc)
		_confetti(sc.root)
		winner.facing = Vector3(1, 0, 0)
		sc.walk_to = Vector3(0.05, 0, 0.3))
	tw.tween_interval(3.0)
	tw.tween_callback(func():
		winner.facing = Vector3(0, 0, 1)
		winner.hold_up = 60.0
		var lift := trophy.create_tween()
		lift.tween_property(trophy, "position", winner.position + Vector3(0, 1.98 * winner.scale.y, 0.05), 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		next.disabled = false)
