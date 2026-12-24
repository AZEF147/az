class_name Footballer
extends Node3D
## مجسم لاعب ثلاثي الأبعاد: رأس ووجه وشعر وأكمام وجوارب وحركة

static var _cache := {}
var side := 0
var keeper := false
var data := {}
var data_cards := 0
var home := Vector3.ZERO
var vel := Vector3.ZERO
var facing := Vector3.RIGHT
var cooldown := 0.0
var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _body: Node3D
var _head: Node3D
var _t := 0.0
var _kick := 0.0
var _skill := 0.0

static func mat(c: Color) -> StandardMaterial3D:
	if not _cache.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.75
		_cache[c] = m
	return _cache[c]

func _part(parent: Node3D, mesh: Mesh, c: Color, pos: Vector3, sc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(c)
	mi.position = pos
	mi.scale = sc
	parent.add_child(mi)
	return mi

static func _capsule(r: float, h: float) -> CapsuleMesh:
	var key := "c%.3f_%.3f" % [r, h]
	if not _cache.has(key):
		var m := CapsuleMesh.new()
		m.radius = r
		m.height = h
		m.radial_segments = 10
		m.rings = 3
		_cache[key] = m
	return _cache[key]

static func _sphere(r: float) -> SphereMesh:
	var key := "s%.3f" % r
	if not _cache.has(key):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = 12
		m.rings = 7
		_cache[key] = m
	return _cache[key]

static func _cube(s: Vector3) -> BoxMesh:
	var key := "b" + str(s)
	if not _cache.has(key):
		var m := BoxMesh.new()
		m.size = s
		_cache[key] = m
	return _cache[key]

func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

## detail: وجه كامل وأكمام طويلة (للمقابلات)
func build(shirt: Color, shorts: Color, detail := false) -> void:
	var skin: Color = [Color("#f1c7a1"), Color("#d9a374"), Color("#a9744f"), Color("#6b4630")][randi() % 4]
	var hair: Color = [Color("#14100e"), Color("#3b2416"), Color("#7a5a2a"), Color("#1d1612")][randi() % 4]
	var trim := Color("#ffffff") if shirt.get_luminance() < 0.6 else Color("#16213a")
	_body = _pivot(self, Vector3.ZERO)
	_part(_body, _capsule(0.2, 0.62), shirt, Vector3(0, 1.22, 0), Vector3(0.78, 1, 1.12))
	_part(_body, _sphere(0.2), shirt, Vector3(0, 1.38, 0), Vector3(0.85, 0.8, 1.35)) # الأكتاف
	_part(_body, _capsule(0.18, 0.34), shorts, Vector3(0, 0.93, 0), Vector3(0.85, 1, 1.1))
	_part(_body, _capsule(0.062, 0.18), skin, Vector3(0, 1.56, 0))
	_part(_body, _cube(Vector3(0.14, 0.035, 0.17)), trim, Vector3(0, 1.51, 0))
	_head = _pivot(_body, Vector3(0, 1.72, 0))
	_part(_head, _sphere(0.125), skin, Vector3.ZERO, Vector3(0.95, 1.15, 0.92))
	match randi() % 3:
		0:
			_part(_head, _sphere(0.128), hair, Vector3(-0.022, 0.045, 0), Vector3(1.0, 0.9, 0.98))
		1:
			_part(_head, _sphere(0.135), hair, Vector3(-0.03, 0.05, 0), Vector3(1.05, 0.95, 1.02))
			_part(_head, _sphere(0.07), hair, Vector3(0.04, 0.13, 0), Vector3(1.3, 0.8, 1.2))
		2:
			_part(_head, _sphere(0.124), hair.lerp(skin, 0.35), Vector3(-0.015, 0.035, 0), Vector3(1.0, 0.95, 0.98))
	if detail:
		for s in [-1.0, 1.0]:
			_part(_head, _sphere(0.017), Color("#f4f4f4"), Vector3(0.11, 0.018, 0.04 * s))
			_part(_head, _sphere(0.009), Color("#1a1a1a"), Vector3(0.124, 0.018, 0.04 * s))
			_part(_head, _cube(Vector3(0.015, 0.012, 0.045)), hair, Vector3(0.115, 0.048, 0.042 * s))
			_part(_head, _sphere(0.025), skin, Vector3(0, 0, 0.116 * s), Vector3(0.8, 1.2, 0.5))
		_part(_head, _sphere(0.022), skin, Vector3(0.12, -0.012, 0), Vector3(0.9, 1.3, 0.9))
		_part(_head, _cube(Vector3(0.012, 0.012, 0.055)), Color("#8a3f3a"), Vector3(0.11, -0.055, 0))
	for s in [-1.0, 1.0]:
		var hip := _pivot(_body, Vector3(0, 0.92, 0.12 * s))
		_part(hip, _capsule(0.085, 0.46), skin if not detail else shorts, Vector3(0, -0.22, 0))
		_part(hip, _capsule(0.102, 0.28), shorts, Vector3(0, -0.11, 0))
		var knee := _pivot(hip, Vector3(0, -0.44, 0))
		_part(knee, _capsule(0.07, 0.44), shirt if not detail else shorts, Vector3(0, -0.2, 0))
		if not detail:
			_part(knee, _capsule(0.074, 0.15), trim, Vector3(0, -0.055, 0))
		var boot: Color = Color("#111111") if detail else [Color("#111111"), Color("#f2f2f2"), Color("#ff6b00"), Color("#00c2d1")][randi() % 4]
		_part(knee, _capsule(0.062, 0.25), boot, Vector3(0.055, -0.43, 0), Vector3.ONE).rotation.z = PI / 2
		_legs.append(hip)
		_knees.append(knee)
		var shoulder := _pivot(_body, Vector3(0, 1.43, 0.27 * s))
		shoulder.rotation.x = -0.13 * s
		_part(shoulder, _capsule(0.068, 0.3), shirt, Vector3(0, -0.11, 0))
		var elbow := _pivot(shoulder, Vector3(0, -0.27, 0))
		_part(elbow, _capsule(0.047, 0.3), shirt if detail or keeper else skin, Vector3(0, -0.11, 0))
		_part(elbow, _sphere(0.047), Color("#f4f4f4") if keeper else skin, Vector3(0, -0.28, 0), Vector3(1, 1.2, 0.8))
		_arms.append(shoulder)
		_elbows.append(elbow)

func number(n: int, col: Color) -> void:
	var l := Label3D.new()
	l.text = str(n)
	l.font_size = 64
	l.pixel_size = 0.004
	l.modulate = col
	l.outline_size = 0
	l.position = Vector3(-0.185, 1.28, 0)
	l.rotation.y = -PI / 2
	_body.add_child(l)

func kick() -> void:
	_kick = 0.25

func skill() -> void:
	_skill = 0.45

func sit() -> void:
	_body.position.y = -0.38
	for i in 2:
		_legs[i].rotation.z = 1.5
		_knees[i].rotation.z = -1.45
		_arms[i].rotation.z = 0.35
		_elbows[i].rotation.z = 1.0

func idle(time: float, talk: bool) -> void:
	_head.rotation.z = sin(time * (7.0 if talk else 1.1)) * (0.07 if talk else 0.025)
	_head.rotation.y = sin(time * 0.7) * 0.12
	_elbows[1].rotation.z = 1.0 + (maxf(0.0, sin(time * 3.0)) * 0.7 if talk else 0.0)
	_arms[1].rotation.z = 0.35 + (maxf(0.0, sin(time * 3.0)) * 0.35 if talk else 0.0)

func animate(delta: float) -> void:
	var speed := vel.length()
	_t += delta * (2.0 + speed * 1.7)
	var amp := clampf(speed / 7.0, 0.0, 1.0)
	for i in 2:
		var ph := _t + PI * i
		_legs[i].rotation.z = sin(ph) * 0.9 * amp
		_knees[i].rotation.z = -maxf(0.0, cos(ph)) * 1.4 * amp
		_arms[i].rotation.z = -sin(ph) * 0.8 * amp
		_elbows[i].rotation.z = 0.25 + 1.1 * amp
	if _kick > 0.0:
		_kick -= delta
		_legs[1].rotation.z = 1.3 * sin((0.25 - _kick) / 0.25 * PI)
	_body.rotation.z = -0.18 * amp
	_body.rotation.y = 0.0
	if _skill > 0.0: # مراوغة: دوران كامل
		_skill -= delta
		_body.rotation.y = (0.45 - _skill) / 0.45 * TAU
	_body.position.y = absf(sin(_t)) * 0.06 * amp
	rotation.y = lerp_angle(rotation.y, atan2(-facing.z, facing.x), minf(1.0, delta * 12.0))
