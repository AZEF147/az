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

static func _box(parent: Node3D, size_: Vector3, m: Material, pos: Vector3) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size_
	return _mesh(parent, b, m, pos)

static func _ball(parent: Node3D, r: float, m: Material, pos: Vector3) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return _mesh(parent, s, m, pos)

static func _ring(parent: Node3D, inner: float, outer: float, m: Material, pos: Vector3, upright := false) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	var mi := _mesh(parent, t, m, pos)
	if upright:
		mi.rotation.x = PI / 2.0
	return mi

## كل جايزة ليها شكل على اسمها (تصميمنا إحنا، مش نسخ من الكاسات الرسمية)
## ألوان كل بلد على كاساتها
const FLAGS := {"en": ["#f4f6fb", "#c8102e"], "es": ["#c60b1e", "#ffc400"], "de": ["#111111", "#dd0000"], "it": ["#009246", "#ce2b37"],
	"fr": ["#0055a4", "#ef4135"], "nl": ["#ff6600", "#21468b"], "pt": ["#006600", "#ff0000"], "eg": ["#ce1126", "#111111"], "iq": ["#ce1126", "#007a3d"], "ly": ["#e70013", "#239e46"], "sa": ["#006c35", "#f4f6fb"],
	"tr": ["#e30a17", "#f4f6fb"], "be": ["#fdda24", "#ef3340"], "sco": ["#005eb8", "#f4f6fb"], "gr": ["#0d5eaf", "#f4f6fb"], "at": ["#ed2939", "#f4f6fb"],
	"br": ["#009c3b", "#ffdf00"], "ar": ["#74acdf", "#f4f6fb"], "co": ["#fcd116", "#003893"], "us": ["#3c3b6e", "#b22234"], "jp": ["#bc002d", "#f4f6fb"], "cn": ["#de2910", "#ffde00"]}
const CONT_COLORS := {"eu": ["#dfe6f0", "#1d3fbf"], "af": ["#f2bd3a", "#1f8a5b"], "as": ["#f2bd3a", "#0a7f9e"], "sam": ["#dfe6f0", "#c58a2a"], "na": ["#f2bd3a", "#7a2bbf"]}

static func _sides(c: CylinderMesh, n: int) -> CylinderMesh:
	c.radial_segments = n
	return c

## مخرطة: بتلف خط جانبي [نصف القطر، الارتفاع] حوالين المحور فيطلع إناء ناعم
static func _lathe(parent: Node3D, profile: Array, m: Material, sides := 32) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	for i in profile.size() - 1: # تنعيم Catmull-Rom
		for k in 4:
			var a: Vector2 = profile[maxi(i - 1, 0)]
			var b: Vector2 = profile[i]
			var c: Vector2 = profile[i + 1]
			var d: Vector2 = profile[mini(i + 2, profile.size() - 1)]
			var p := b.cubic_interpolate(c, a, d, k / 4.0)
			pts.append(Vector2(maxf(p.x, 0.0), p.y))
	pts.append(profile[-1])
	for i in pts.size() - 1:
		for s in sides:
			var a0 := TAU * s / sides
			var a1 := TAU * (s + 1) / sides
			var v := func(p: Vector2, a: float) -> Vector3: return Vector3(cos(a) * p.x, p.y, sin(a) * p.x)
			for q in [[pts[i], a0], [pts[i], a1], [pts[i + 1], a1], [pts[i], a0], [pts[i + 1], a1], [pts[i + 1], a0]]:
				st.add_vertex(v.call(q[0], q[1]))
	st.index()
	st.generate_normals()
	var mat: Material = m.duplicate()
	if mat is BaseMaterial3D:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mesh(parent, st.commit(), mat, Vector3.ZERO)

## مقبض منحني: أنبوبة ماشية على منحنى بيزيه (side = -1 شمال، 1 يمين)
static func _handle(parent: Node3D, side: float, from: Vector2, out1: Vector2, out2: Vector2, to: Vector2, r: float, m: Material) -> void:
	var prev := Vector3.ZERO
	for i in 17:
		var p := from.bezier_interpolate(out1, out2, to, i / 16.0)
		var at := Vector3(side * p.x, p.y, 0)
		if i > 0:
			var seg := _mesh(parent, _sides(_cyl(r, r, prev.distance_to(at) + r * 0.6), 10), m, (prev + at) / 2.0)
			seg.basis = Basis(Quaternion(Vector3.UP, (at - prev).normalized()))
		prev = at

## كاس البطولة: لكل دوري شكله، وغير كاس البلد والسوبر ودوري أبطال القارة
static func _comp_trophy(kind: String) -> Node3D:
	var key: String = Game.cup_key()
	var cols: Array = FLAGS.get(key, ["#f2bd3a", "#d81e45"])
	var idx: int = maxi(0, FLAGS.keys().find(key))
	if kind == "ucl":
		cols = CONT_COLORS[Game.continent()]
		idx = CONT_COLORS.keys().find(Game.continent())
	var n := Node3D.new()
	var gold := _mat(Color("#ffcc4d"), 0.62, 0.2)
	var silver := _mat(Color("#eef3fb"), 0.62, 0.2)
	var a := _mat(Color(cols[0]), 0.35, 0.15)
	var b := _mat(Color(cols[1]), 0.35, 0.15)
	var body := silver if (Game.league().has("up") or idx % 2 == 1) else gold
	var sides: int = [32, 8, 6, 12][idx % 4]
	_mesh(n, _sides(_cyl(0.13, 0.16, 0.09), sides), _mat(Color("#1a1430")), Vector3(0, 0.045, 0))
	_ring(n, 0.115, 0.14, a, Vector3(0, 0.095, 0))
	match kind:
		"league":
			_lathe(n, [Vector2(0.1, 0.09), Vector2(0.045, 0.14), Vector2(0.035, 0.2), Vector2(0.055, 0.25), Vector2(0.11, 0.3), Vector2(0.155 + (idx % 3) * 0.012, 0.4), Vector2(0.15, 0.5), Vector2(0.175, 0.57), Vector2(0.19, 0.585), Vector2(0.17, 0.59)], body, sides if sides < 16 else 32)
			_ring(n, 0.16, 0.18, gold, Vector3(0, 0.55, 0))
			for side in [-1.0, 1.0]:
				_handle(n, side, Vector2(0.17, 0.56), Vector2(0.32, 0.6), Vector2(0.28, 0.36), Vector2(0.12, 0.31), 0.016, body)
				var ribbon := _box(n, Vector3(0.032, 0.3, 0.008), a if side < 0 else b, Vector3(side * 0.25, 0.3, 0.03))
				ribbon.rotation.z = side * 0.12
			match idx % 3:
				0: # تاج
					for i in 8:
						var t := i * TAU / 8.0
						_mesh(n, _cyl(0.0, 0.026, 0.09), gold, Vector3(cos(t) * 0.15, 0.62, sin(t) * 0.15))
					_ball(n, 0.05, b, Vector3(0, 0.63, 0))
				1: # كورة
					_mesh(n, _cyl(0.05, 0.14, 0.06), body, Vector3(0, 0.6, 0))
					_ball(n, 0.075, silver, Vector3(0, 0.69, 0))
				2: # غطا بقمة
					_mesh(n, _sides(_cyl(0.02, 0.17, 0.12), sides), body, Vector3(0, 0.63, 0))
					_ball(n, 0.035, a, Vector3(0, 0.71, 0))
		"cup": # كاس البلد: أمفورة طويلة بغطا ومقبضين كبار
			_lathe(n, [Vector2(0.11, 0.09), Vector2(0.04, 0.13), Vector2(0.03, 0.2), Vector2(0.07, 0.25), Vector2(0.13, 0.34), Vector2(0.12, 0.44), Vector2(0.065, 0.53), Vector2(0.075, 0.59), Vector2(0.105, 0.61)], silver)
			_lathe(n, [Vector2(0.105, 0.61), Vector2(0.075, 0.645), Vector2(0.03, 0.675), Vector2(0.014, 0.7), Vector2(0.001, 0.705)], body)
			_ball(n, 0.03, b, Vector3(0, 0.72, 0))
			_ring(n, 0.122, 0.138, a, Vector3(0, 0.36, 0))
			_ring(n, 0.065, 0.082, b, Vector3(0, 0.535, 0))
			for side in [-1.0, 1.0]:
				_handle(n, side, Vector2(0.09, 0.59), Vector2(0.24, 0.66), Vector2(0.25, 0.4), Vector2(0.125, 0.32), 0.014, silver)
		"super": # طبق السوبر على حامل
			_lathe(n, [Vector2(0.09, 0.09), Vector2(0.035, 0.13), Vector2(0.03, 0.2), Vector2(0.06, 0.25)], gold)
			for r in [[0.25, gold, 0.0], [0.205, silver, 0.012], [0.085, gold, 0.024]]: # طبق محفور بحلقات دهب وفضة
				var disc := _mesh(n, _sides(_cyl(r[0], r[0], 0.025), 40), r[1], Vector3(0, 0.49, r[2]))
				disc.rotation.x = PI / 2
			_ring(n, 0.235, 0.258, silver, Vector3(0, 0.49, 0.012), true)
			_ring(n, 0.15, 0.162, gold, Vector3(0, 0.49, 0.026), true)
			for i in 12:
				var t := i * TAU / 12.0
				_ball(n, 0.014, a if i % 2 == 0 else b, Vector3(cos(t) * 0.182, 0.49 + sin(t) * 0.182, 0.028))
			_ball(n, 0.045, silver, Vector3(0, 0.49, 0.05))
		"ucl": # كاس القارة: كبير بودنين عاليين
			var metal := _mat(Color(cols[0]), 0.62, 0.2)
			_lathe(n, [Vector2(0.12, 0.09), Vector2(0.055, 0.14), Vector2(0.05, 0.22), Vector2(0.09, 0.28), Vector2(0.14, 0.4), Vector2(0.15, 0.52), Vector2(0.17, 0.62), Vector2(0.2, 0.69), Vector2(0.185, 0.7)], metal, sides if sides < 16 else 32)
			_ring(n, 0.128, 0.148, b, Vector3(0, 0.39, 0))
			for side in [-1.0, 1.0]: # ودنين كبار
				_handle(n, side, Vector2(0.175, 0.66), Vector2(0.42, 0.72), Vector2(0.34, 0.3), Vector2(0.1, 0.29), 0.022, metal)
			if idx == 1: # أفريقيا: كورة فوق
				_ball(n, 0.09, gold, Vector3(0, 0.76, 0))
		_: # البطولة الودية
			var bronze := _mat(Color("#d99a62"), 0.8, 0.12)
			_mesh(n, _cyl(0.03, 0.07, 0.16), bronze, Vector3(0, 0.17, 0))
			_mesh(n, _cyl(0.14, 0.06, 0.2), bronze, Vector3(0, 0.35, 0))
			for side in [-1.0, 1.0]:
				_ring(n, 0.05, 0.068, bronze, Vector3(side * 0.13, 0.37, 0), true)
	return n

static func _trophy(kind: String) -> Node3D:
	if kind in ["league", "cup", "super", "ucl", "pre"] and Game.career.has("role"):
		return _comp_trophy(kind)
	var n := Node3D.new()
	var gold := _mat(Color("#ffcc4d"), 0.62, 0.2)
	var silver := _mat(Color("#eef3fb"), 0.62, 0.2)
	var dark := _mat(Color("#1a1430"))
	var green := _mat(Color("#1f8a5b"), 0.4, 0.1)
	_mesh(n, _cyl(0.11, 0.14, 0.08), dark, Vector3(0, 0.04, 0))
	_ring(n, 0.1, 0.125, gold, Vector3(0, 0.08, 0))
	match kind:
		"boot": # الحذاء الذهبي بمسامير
			_box(n, Vector3(0.3, 0.07, 0.12), gold, Vector3(0.02, 0.22, 0))
			_box(n, Vector3(0.13, 0.15, 0.12), gold, Vector3(-0.07, 0.32, 0))
			_ball(n, 0.065, gold, Vector3(0.16, 0.235, 0))
			for x in [-0.1, -0.03, 0.06, 0.13]:
				_mesh(n, _cyl(0.014, 0.008, 0.04), silver, Vector3(x, 0.17, 0))
			_mesh(n, _cyl(0.025, 0.045, 0.08), gold, Vector3(0, 0.12, 0))
		"ball": # كرة ذهبية على قاعدة صخر
			_mesh(n, _cyl(0.06, 0.1, 0.16), _mat(Color("#8a6a2a"), 0.6), Vector3(0, 0.16, 0))
			_ball(n, 0.15, gold, Vector3(0, 0.38, 0))
			for i in 6:
				var a := i * TAU / 6.0
				_ball(n, 0.028, _mat(Color("#a9781a"), 0.8), Vector3(cos(a) * 0.128, 0.38 + (0.04 if i % 2 == 0 else -0.04), sin(a) * 0.128))
		"afball": # الأفريقية: عمود رفيع بحلقات خضرا وكرة
			_mesh(n, _cyl(0.025, 0.06, 0.32), gold, Vector3(0, 0.24, 0))
			for y in [0.18, 0.27, 0.36]:
				_ring(n, 0.035, 0.06, green, Vector3(0, y, 0))
			_ball(n, 0.11, gold, Vector3(0, 0.5, 0))
			_ring(n, 0.11, 0.128, green, Vector3(0, 0.5, 0), true)
		"fifa": # الأفضل في العالم: ذراعين شايلين الكورة الأرضية
			for side in [-1.0, 1.0]:
				for i in 4:
					var seg := _mesh(n, _cyl(0.018, 0.024, 0.12), gold, Vector3(side * (0.05 + [0.0, 0.05, 0.07, 0.045][i]), 0.14 + i * 0.1, 0))
					seg.rotation.z = -side * [0.6, 0.35, -0.15, -0.55][i]
			_ball(n, 0.1, _mat(Color("#2b6fd6"), 0.5, 0.15), Vector3(0, 0.5, 0))
			_ring(n, 0.103, 0.115, gold, Vector3(0, 0.5, 0))
			_ring(n, 0.103, 0.115, gold, Vector3(0, 0.5, 0), true)
		"uefa", "league": # كاس كبير بودنين، والدوري عليه شرايط
			var cup := silver if kind == "uefa" else gold
			_lathe(n, [Vector2(0.11, 0.08), Vector2(0.045, 0.13), Vector2(0.035, 0.22), Vector2(0.08, 0.28), Vector2(0.15, 0.37), Vector2(0.16, 0.48), Vector2(0.18, 0.565), Vector2(0.165, 0.575)], cup)
			_ring(n, 0.158, 0.178, gold, Vector3(0, 0.53, 0))
			for side in [-1.0, 1.0]:
				_handle(n, side, Vector2(0.17, 0.54), Vector2(0.31, 0.58), Vector2(0.27, 0.34), Vector2(0.11, 0.3), 0.017, cup)
				if kind == "league":
					var ribbon := _box(n, Vector3(0.028, 0.34, 0.012), _mat(Color("#d81e45") if side < 0 else Color("#1f8a5b"), 0.0, 0.2), Vector3(side * 0.22, 0.29, 0.04))
					ribbon.rotation.z = side * 0.12
			if kind == "league":
				_ball(n, 0.055, silver, Vector3(0, 0.63, 0))
		"young": # نجمة الموهبة
			_mesh(n, _cyl(0.025, 0.06, 0.16), silver, Vector3(0, 0.16, 0))
			for i in 5:
				var a := i * TAU / 5.0
				var ray := _mesh(n, _cyl(0.0, 0.055, 0.16), gold, Vector3(sin(a) * 0.09, 0.4 + cos(a) * 0.09, 0))
				ray.rotation.z = -a
			_ball(n, 0.065, gold, Vector3(0, 0.4, 0))
		"glove": # القفاز الذهبي
			_mesh(n, _cyl(0.055, 0.06, 0.1), dark, Vector3(0, 0.14, 0))
			_box(n, Vector3(0.19, 0.17, 0.09), gold, Vector3(0, 0.27, 0))
			for i in 4:
				var x := -0.072 + i * 0.048
				var h: float = [0.13, 0.16, 0.155, 0.12][i]
				_mesh(n, _cyl(0.021, 0.023, h), gold, Vector3(x, 0.35 + h / 2.0, 0))
				_ball(n, 0.021, gold, Vector3(x, 0.35 + h, 0))
			var thumb := _mesh(n, _cyl(0.024, 0.028, 0.13), gold, Vector3(0.12, 0.32, 0))
			thumb.rotation.z = -0.8
		"coach": # المدرب: لوحة خطة فضية بإطار دهب
			_mesh(n, _cyl(0.025, 0.05, 0.14), gold, Vector3(0, 0.15, 0))
			_box(n, Vector3(0.36, 0.26, 0.03), gold, Vector3(0, 0.35, 0))
			_box(n, Vector3(0.32, 0.22, 0.012), _mat(Color("#14603f")), Vector3(0, 0.35, 0.02))
			_ring(n, 0.035, 0.042, silver, Vector3(0, 0.35, 0.03), true)
			_box(n, Vector3(0.006, 0.22, 0.006), silver, Vector3(0, 0.35, 0.03))
		_: # أحسن لاعب في الدوري: كريستالة على دهب
			var glass := _mat(Color(0.65, 0.85, 1.0, 0.75), 0.6, 0.35)
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var prism := PrismMesh.new()
			prism.size = Vector3(0.24, 0.4, 0.09)
			_mesh(n, prism, glass, Vector3(0, 0.34, 0))
			_box(n, Vector3(0.2, 0.06, 0.12), gold, Vector3(0, 0.12, 0))
	return n

## المسرح (بيتبني جوه Scene3D): مسرح كبير، منصة تلات درجات، أعمدة، وحيطة الرعاة
static func stage(sc) -> void:
	var root: Node3D = sc.root
	var gold := _mat(Color("#d9a62e"), 0.8, 0.15)
	var marble := _mat(Color("#e9e4da"), 0.15)
	var navy := _mat(Color("#121a3f"), 0.4)
	var team := str(Game.my_club().name) if Game.career.has("role") else "AZ"
	var home := Color(Game.my_club().color) if Game.career.has("role") else Color("#1d4ed8")
	StadiumSet.build(root, home, Color("#f2f2f2"), team, -0.55, 16.0)
	# مسرح على أرض الملعب بحرف دهبي وليد
	_box(root, Vector3(10.4, 0.55, 4.8), navy, Vector3(0, -0.28, 0.25))
	for y in [-0.04, -0.5]:
		StadiumSet.lit(root, Vector3(10.46, 0.035, 4.86), Vector3(0, y, 0.25), Color("#e8b73c"))
	StadiumSet.lit(root, Vector3(10.48, 0.05, 4.88), Vector3(0, -0.1, 0.25), Color("#2ff0a8"))
	sc.label3("★  AZ FOOTBALL 2027  •  Az future studio  ★", Vector3(0, -0.3, 2.7), 0.0032, Color("#ffe9a8"))
	StadiumSet.beams(root, -7.0, -0.3, [Color("#7fe8ff"), Color("#ffe6a0"), Color.WHITE])
	StadiumSet.fireworks(root, -12.0, 4.5, [Color("#ffd36a"), Color("#2ff0a8"), Color("#7fe8ff"), Color.WHITE])
	for s in [-1.0, 1.0]:
		StadiumSet.sparks(root, Vector3(s * 4.6, 0.0, 1.9))
		StadiumSet.sparks(root, Vector3(s * 1.95, 0.0, -1.5))
	_box(root, Vector3(1.0, 0.012, 2.6), _mat(Color("#8e1027")), Vector3(0, 0.006, 1.35)) # سجادة حمرا
	# المنصة: الأول في النص وأعلى
	for p in [[0.0, 0.5, "1"], [-0.95, 0.32, "2"], [0.95, 0.2, "3"]]:
		_box(root, Vector3(0.9, p[1], 0.85), marble, Vector3(p[0], p[1] / 2.0, -0.05))
		_box(root, Vector3(0.94, 0.035, 0.89), gold, Vector3(p[0], p[1], -0.05))
		_box(root, Vector3(0.94, 0.03, 0.89), gold, Vector3(p[0], 0.015, -0.05))
		sc.label3(p[2], Vector3(p[0], p[1] / 2.0, 0.385), 0.0035, Color("#9a6f10"))
	# برجين نور على جنب المسرح بدل الحيطة، والاستاد كله باين وراهم
	for s in [-1.0, 1.0]:
		for x in [2.15, 3.35]:
			var at := Vector3(s * x, 0, -1.6)
			_box(root, Vector3(0.3, 3.3, 0.2), navy, at + Vector3(0, 1.65, 0))
			StadiumSet.lit(root, Vector3(0.06, 3.1, 0.22), at + Vector3(0, 1.65, 0.01), Color("#e8b73c"))
			for i in 6:
				_ball(root, 0.07, _mat(Color("#fff3c8"), 0.0, 2.0), at + Vector3(0, 0.55 + i * 0.5, 0.13))
			_box(root, Vector3(0.5, 0.14, 0.4), gold, at + Vector3(0, 3.35, 0))
	# شاشة الحفل: لوجو اللعبة والشركة
	_box(root, Vector3(3.6, 1.2, 0.05), gold, Vector3(0, 2.62, -1.68))
	_box(root, Vector3(3.5, 1.1, 0.06), _mat(Color("#0d1a3d"), 0.0, 0.3), Vector3(0, 2.62, -1.67))
	var logo := Sprite3D.new()
	logo.texture = load("res://art/logo.png")
	logo.pixel_size = 0.9 / logo.texture.get_height()
	logo.position = Vector3(0, 2.68, -1.62)
	root.add_child(logo)
	sc.label3("Az future studio", Vector3(0, 2.14, -1.6), 0.0024, Color("#35d07f"))
	for i in 25:
		for y in [2.0, 3.25]:
			_ball(root, 0.025, _mat(Color("#ffe29a"), 0.0, 2.0), Vector3(-1.8 + i * 0.15, y, -1.62))
	# رعاة النادي على الجنبين
	var sponsors: Array = Sponsors.for_club(Game.my_club().name) if Game.career.has("role") else []
	if sponsors.is_empty():
		sponsors = ["NOVIRA", "FALAKO Energy", "QIMMA Sport"]
	for i in 6:
		var side := -1.0 if i < 3 else 1.0
		Logo.board3(root, sponsors[i % sponsors.size()], Vector3(side * 2.75, 1.75 - (i % 3) * 0.42, -1.25), 0.95)
	for s in [-1.0, 1.0]:
		var spot := SpotLight3D.new()
		spot.position = Vector3(s * 2.2, 4.2, 2.2)
		spot.light_color = Color("#fff0c8")
		spot.light_energy = 1.4
		spot.spot_range = 9.0
		spot.spot_angle = 20.0
		root.add_child(spot)
		spot.look_at(Vector3(s * 0.25, 1.0, 0))
		sc.spots.append(spot)
	# المذيع والمايك
	sc.speaker = sc.person(Color("#111827"), Color("#0e0f14"), Vector3(2.05, 0, 0.35), Vector3(-0.4, 0, 1), false)
	_box(root, Vector3(0.45, 1.0, 0.35), _mat(Color("#2a2140")), Vector3(1.95, 0.5, 0.8))
	_box(root, Vector3(0.47, 0.04, 0.37), gold, Vector3(1.95, 1.0, 0.8))
	_box(root, Vector3(0.02, 0.22, 0.02), _mat(Color("#111111")), Vector3(1.9, 1.11, 0.8))
	_box(root, Vector3(0.07, 0.09, 0.07), _mat(Color("#111111")), Vector3(1.9, 1.24, 0.78))
	# ترابيزة الكاس
	_mesh(root, _cyl(0.2, 0.26, 0.85), _mat(Color("#1b2140"), 0.3), Vector3(-2.0, 0.43, 0.6))
	_ring(root, 0.19, 0.22, gold, Vector3(-2.0, 0.86, 0.6))
	# الحضور قاعدين في صفوف وبيسقفوا
	var xf := []
	var tints := []
	var suits := [Color("#11151f"), Color("#1c2436"), Color("#2b2f3a"), Color("#3a1620"), Color("#e9e9ec"), Color("#14305a")]
	for row in 4:
		for i in 19:
			var x := -5.6 + i * 0.6 + (row % 2) * 0.3
			if absf(x) < 0.55: # الممر
				continue
			xf.append(Transform3D(Basis(Vector3.UP, PI + randf_range(-0.2, 0.2)), Vector3(x, -0.42 - row * 0.05, 3.1 + row * 0.55)))
			tints.append(suits[randi() % suits.size()])
	var crowd := Stadium._shader(Stadium.CROWD)
	crowd.set_shader_parameter("excite", 0.45)
	Stadium._multi(root, Stadium._person(true), crowd, xf, tints)
	sc.cam.position = Vector3(0.0, 2.7, 8.9)
	sc.cam.look_at(Vector3(0, 0.62, 0))

## الاسم من غير اللي بين القوسين (زي عدد الأهداف)، علشان يتنطق صح
static func _clean(n: String) -> String:
	return n.get_slice(" (", 0).trim_prefix("مدرب ")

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
	Voice.speak("%sالمرشحين لجايزة %s هم: %s" % [welcome, a.title, "، ".join(names.map(func(n): return Voice.arabic(_clean(n))))], true)
	var trophy := _trophy(a.kind)
	trophy.position = Vector3(-2.0, 0.87, 0.6)
	sc.root.add_child(trophy)
	var coach: bool = a.kind == "coach"
	var club_award: bool = a.kind == "league"
	if not coach and not club_award: # التاني والتالت واقفين على درجاتهم
		for i in range(1, a.top.size()):
			sc.person(_club_color(a.top[i].club), Color("#f2f2f2"), Vector3(-0.95, 0.335, -0.05) if i == 1 else Vector3(0.95, 0.215, -0.05), Vector3(0, 0, 1), false)
	var winner: Footballer = sc.person(_club_color(w.club), Color("#f2f2f2"), Vector3(-4.0, 0, 0.6), Vector3(1, 0, 0), false,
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
		info.text = "★  %s  ★    %s%s" % [w.name, w.club, "  •  مبروك! الجايزة بتاعتك" if w.get("me", false) else ""]
		info.add_theme_color_override("font_color", ui.ACCENT)
		Voice.speak("%s! مبروك" % Voice.arabic(_clean(w.name)), true)
		_applause(sc)
		_confetti(sc.root)
		winner.facing = Vector3(1, 0, 0)
		sc.walk_to = Vector3(0.0, 0.52, -0.05))
	tw.tween_interval(3.4)
	tw.tween_callback(func():
		winner.facing = Vector3(0, 0, 1)
		winner.cup_t = 90.0
		if not coach:
			winner.medal()
		sc.holder = winner
		sc.held = trophy # من هنا الكاس بيمشي مع إيديه
		var lift := winner.create_tween()
		lift.tween_interval(1.3)
		lift.tween_property(winner, "cup_up", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
		next.disabled = false)
