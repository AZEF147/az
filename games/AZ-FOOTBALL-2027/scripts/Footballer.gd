class_name Footballer
extends Node3D
## مجسم لاعب ثلاثي الأبعاد مع حركة الجري

static var _cache := {}
var side := 0
var keeper := false
var data := {}
var home := Vector3.ZERO
var vel := Vector3.ZERO
var facing := Vector3.RIGHT
var cooldown := 0.0
var data_cards := 0
var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _body: Node3D
var _t := 0.0
var _kick := 0.0

static func mat(c: Color) -> StandardMaterial3D:
	if not _cache.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.85
		_cache[c] = m
	return _cache[c]

func _part(parent: Node3D, mesh: Mesh, c: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(c)
	mi.position = pos
	parent.add_child(mi)
	return mi

func _capsule(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 8
	m.rings = 2
	return m

func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

func build(shirt: Color, shorts: Color) -> void:
	var skin: Color = [Color("#f1c7a1"), Color("#d9a374"), Color("#a9744f"), Color("#6b4630")][randi() % 4]
	var hair: Color = [Color("#111111"), Color("#3b2416"), Color("#7a5a2a")][randi() % 3]
	_body = _pivot(self, Vector3.ZERO)
	var torso := _part(_body, _capsule(0.23, 0.72), shirt, Vector3(0, 1.24, 0))
	torso.scale = Vector3(0.8, 1, 1.15)
	_part(_body, _capsule(0.2, 0.34), shorts, Vector3(0, 0.93, 0)).scale = Vector3(0.85, 1, 1.15)
	var head := SphereMesh.new()
	head.radius = 0.14
	head.height = 0.3
	head.radial_segments = 10
	head.rings = 6
	_part(_body, head, skin, Vector3(0, 1.74, 0))
	_part(_body, head, hair, Vector3(-0.025, 1.8, 0)).scale = Vector3(1.05, 0.7, 1.08)
	for s in [-1.0, 1.0]:
		var hip := _pivot(_body, Vector3(0, 0.92, 0.13 * s))
		_part(hip, _capsule(0.095, 0.48), skin, Vector3(0, -0.22, 0))
		_part(hip, _capsule(0.11, 0.26), shorts, Vector3(0, -0.11, 0))
		var knee := _pivot(hip, Vector3(0, -0.44, 0))
		_part(knee, _capsule(0.08, 0.46), shirt, Vector3(0, -0.21, 0))
		var boot := BoxMesh.new()
		boot.size = Vector3(0.28, 0.1, 0.13)
		_part(knee, boot, Color("#161616"), Vector3(0.06, -0.43, 0))
		_legs.append(hip)
		_knees.append(knee)
		var shoulder := _pivot(_body, Vector3(0, 1.47, 0.31 * s))
		shoulder.rotation.x = -0.12 * s
		_part(shoulder, _capsule(0.075, 0.28), shirt, Vector3(0, -0.1, 0))
		_part(shoulder, _capsule(0.055, 0.4), skin, Vector3(0, -0.37, 0))
		_arms.append(shoulder)

func number(n: int, col: Color) -> void:
	var l := Label3D.new()
	l.text = str(n)
	l.font_size = 64
	l.pixel_size = 0.0042
	l.modulate = col
	l.outline_size = 0
	l.position = Vector3(-0.2, 1.3, 0)
	l.rotation.y = -PI / 2
	_body.add_child(l)

func kick() -> void:
	_kick = 0.25

func animate(delta: float) -> void:
	var speed := vel.length()
	_t += delta * (2.0 + speed * 1.7)
	var amp := clampf(speed / 7.0, 0.0, 1.0)
	for i in 2:
		var ph := _t + PI * i
		_legs[i].rotation.z = sin(ph) * 0.9 * amp
		_knees[i].rotation.z = -maxf(0.0, cos(ph)) * 1.3 * amp
		_arms[i].rotation.z = -sin(ph) * 0.8 * amp
	if _kick > 0.0:
		_kick -= delta
		_legs[1].rotation.z = 1.3 * sin((0.25 - _kick) / 0.25 * PI)
	_body.rotation.z = -0.18 * amp
	_body.position.y = absf(sin(_t)) * 0.06 * amp
	rotation.y = lerp_angle(rotation.y, atan2(-facing.z, facing.x), minf(1.0, delta * 12.0))
