class_name StadiumSet
extends RefCounted
## استاد حقيقي بالليل ورا منصة التتويج: نجيلة وخطوط وجمهور وكشافات وألعاب نارية

static func box(host: Node3D, size_: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size_
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Footballer.mat(c)
	mi.position = pos
	host.add_child(mi)
	return mi

## خامة منورة من غير ظل (شاشات وشرايط ليد)
static func glow(c: Color, alpha := 1.0, add := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha < 1.0 or add:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m

static func lit(host: Node3D, size_: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi := box(host, size_, pos, c)
	mi.material_override = glow(c)
	return mi

## الاستاد كله: ground ارتفاع النجيلة، back بُعد المدرج الخلفي عن المنصة
static func build(root: Node3D, home: Color, second: Color, team: String, ground: float, back: float) -> Node3D:
	var hw := 34.0
	var hl := 52.5
	var host := Node3D.new()
	host.position = Vector3(0, ground, hw + 6.0 - back)
	root.add_child(host)
	var put := func(size_: Vector3, pos: Vector3, c: Color) -> MeshInstance3D: return box(host, size_, pos, c)
	box(host, Vector3(150, 0.2, 110), Vector3(0, -0.15, 0), Color("#142d18"))
	Stadium.grass(host, false)
	var white := Color("#e8ece8")
	for s in [-1.0, 1.0]:
		box(host, Vector3(hl * 2, 0.01, 0.15), Vector3(0, 0.006, hw * s), white)
		box(host, Vector3(0.15, 0.01, hw * 2), Vector3(hl * s, 0.006, 0), white)
		Stadium.goal(host, hl * s, s, 3.66, 2.44)
	box(host, Vector3(0.15, 0.01, hw * 2), Vector3(0, 0.006, 0), white)
	for k in 48:
		var a := TAU * k / 48.0
		box(host, Vector3(0.15, 0.01, 1.25), Vector3(cos(a) * 9.15, 0.007, sin(a) * 9.15), white).rotation.y = -a
	var ads: Array = Sponsors.for_club(team) if Game.career.has("role") else []
	Stadium.crowd(host, [home, second], hw, hl, put, ads, team)
	for i in 14: # لوحات الإعلانات
		lit(host, Vector3(7.5, 1.0, 0.2), Vector3(-49.4 + i * 7.6, 0.5, -hw - 3.5), Color("#0e7a4a") if i % 2 == 0 else Color("#123a75"))
		var l := Label3D.new()
		l.text = ads[(i / 2) % ads.size()] if i % 2 == 1 and ads else "Az future studio"
		l.font = load("res://fonts/bold.tres")
		l.font_size = 96
		l.pixel_size = 0.0075
		l.position = Vector3(-49.4 + i * 7.6, 0.5, -hw - 3.38)
		host.add_child(l)
	return host

## سما ليل وإضاءة ملعب
static func sky(env: Environment) -> void:
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#070c1f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b4bfe0")
	env.ambient_light_energy = 0.48
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.14

## عواميد نور بتتحرك في السما
static func beams(root: Node3D, at_z: float, base_y: float, colors: Array) -> void:
	for i in 6:
		var pivot := Node3D.new()
		pivot.position = Vector3(-10.0 + i * 4.0, base_y, at_z)
		root.add_child(pivot)
		var cone := CylinderMesh.new()
		cone.top_radius = 1.1
		cone.bottom_radius = 0.06
		cone.height = 16.0
		cone.radial_segments = 12
		cone.cap_top = false
		cone.cap_bottom = false
		var mi := MeshInstance3D.new()
		mi.mesh = cone
		mi.material_override = glow(colors[i % colors.size()], 0.06, true)
		mi.position.y = 8.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(mi)
		var lean := (i - 2.5) * 0.14
		pivot.rotation.z = -lean - 0.25
		var tw := pivot.create_tween().set_loops()
		tw.tween_property(pivot, "rotation:z", -lean + 0.25, 1.8 + i * 0.15).set_trans(Tween.TRANS_SINE)
		tw.tween_property(pivot, "rotation:z", -lean - 0.25, 1.8 + i * 0.15).set_trans(Tween.TRANS_SINE)

static func _spark(c: Color, size_: float) -> Mesh:
	var q := BoxMesh.new()
	q.size = Vector3(size_, size_, size_)
	q.material = glow(c)
	return q

## ألعاب نارية بتفرقع ورا المنصة كل شوية
static func fireworks(root: Node3D, z: float, y: float, colors: Array) -> void:
	for i in 5:
		var p := CPUParticles3D.new()
		p.amount = 70
		p.lifetime = 1.5
		p.explosiveness = 0.97
		p.direction = Vector3.UP
		p.spread = 180.0
		p.initial_velocity_min = 2.4
		p.initial_velocity_max = 4.2
		p.gravity = Vector3(0, -2.2, 0)
		p.damping_min = 0.8
		p.damping_max = 1.6
		var fade := Curve.new()
		fade.add_point(Vector2(0, 1))
		fade.add_point(Vector2(0.6, 0.8))
		fade.add_point(Vector2(1, 0))
		p.scale_amount_curve = fade
		p.mesh = _spark(colors[i % colors.size()], 0.14)
		p.position = Vector3(-9.0 + i * 4.5, y + (i % 2) * 2.2, z)
		p.preprocess = i * 0.31
		root.add_child(p)

## نافورة شرار دهبي على طرف المنصة
static func sparks(root: Node3D, pos: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 90
	p.lifetime = 1.1
	p.direction = Vector3.UP
	p.spread = 9.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 4.6
	p.gravity = Vector3(0, -6.0, 0)
	p.mesh = _spark(Color("#ffd36a"), 0.035)
	p.position = pos
	root.add_child(p)
	return p
