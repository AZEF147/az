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
var _chest: Node3D
var _feet: Array[Node3D] = []
var _prev: Array = []
var _lean := 0.0
var _last_speed := 0.0
var _t := 0.0
var _kick := 0.0
var _skill := 0.0
var cheer := 0.0
var pose := "" # حركات المدرب: point, fist, jump, clap, shake, sad
var pose_t := 0.0
const KICK := 0.42
var energy := 100.0
var boost := 1.0 # تأثير كلام المدرب
var hold_up := 0.0 # رمية تماس
var hold_one := 0.0 # الحكم يرفع الكارت
var _jump := 0.0
var _slide := 0.0
var _fall := 0.0
var _dive := 0.0
var _dive_side := 1.0

func jump() -> void:
	_jump = 0.55

func slide() -> void:
	_slide = 0.55

func fall() -> void:
	_fall = 1.6

func dive(s: float) -> void:
	_dive = 0.8
	_dive_side = signf(s + 0.001)

## حالة الحركة اللي بتتبعت للضيف في الأونلاين
var _net := 0

func net_state() -> int:
	return int(_kick > 0.0) | int(_slide > 0.0) << 1 | int(_fall > 0.0) << 2 | int(_dive > 0.0) << 3 | int(_jump > 0.0) << 4 \
		| int(_skill > 0.0) << 5 | int(cheer > 0.0) << 6 | int(hold_up > 0.0) << 7 | int(hold_one > 0.0) << 8 | int(_dive_side < 0.0) << 9

func net_apply(s: int) -> void:
	var new := s & ~_net
	_net = s
	if new & 1:
		kick()
	if new & 2:
		slide()
	if new & 4:
		fall()
	if new & 8:
		dive(-1.0 if s & 512 else 1.0)
	if new & 16:
		jump()
	if new & 32:
		skill()
	cheer = 0.2 if s & 64 else 0.0
	hold_up = 0.2 if s & 128 else 0.0
	hold_one = 0.1 if s & 256 else 0.0

func busy() -> bool:
	return _slide > 0.0 or _fall > 0.0 or _dive > 0.0

func sliding() -> bool:
	return _slide > 0.0

func jumping() -> bool:
	return _jump > 0.0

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

static var _vc: StandardMaterial3D

static func vmat() -> StandardMaterial3D:
	if _vc == null:
		_vc = StandardMaterial3D.new()
		_vc.vertex_color_use_as_albedo = true
		_vc.vertex_color_is_srgb = true
		_vc.roughness = 0.7
		_vc.rim_enabled = true
		_vc.rim = 0.25
	return _vc

## مجسم أملس من حلقات: [الارتفاع، نصف العمق x، نصف العرض z، إزاحة x]
## pattern: 0 سادة، 1 خطوط طولية، 2 عرضية، 3 وشاح، 4 نصفين
static func loft(key: String, rings: Array, c: Color, c2 := Color.BLACK, pattern := 0, seg := 16) -> ArrayMesh:
	var k := "%s|%s|%s|%d" % [key, c.to_html(), c2.to_html(), pattern]
	if _cache.has(k):
		return _cache[k]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sub := []
	for i in rings.size() - 1: # تنعيم بين الحلقات
		for j in 2:
			var t := j / 2.0
			var r := []
			for q in 4:
				r.append(lerpf(rings[i][q], rings[i + 1][q], t))
			sub.append(r)
	sub.append(rings[-1])
	var point := func(i: int, j: int) -> Array:
		var r: Array = sub[i]
		var a := TAU * j / seg
		var pos := Vector3(cos(a) * r[1] + r[3], r[0], sin(a) * r[2])
		var up: Array = sub[mini(i + 1, sub.size() - 1)]
		var dn: Array = sub[maxi(i - 1, 0)]
		var slope: float = ((dn[1] + dn[2]) - (up[1] + up[2])) / 2.0 / maxf(absf(up[0] - dn[0]), 0.001)
		var n := Vector3(cos(a) / maxf(r[1], 0.01), 0, sin(a) / maxf(r[2], 0.01)).normalized()
		return [pos, (n + Vector3(0, slope if up[0] > dn[0] else -slope, 0)).normalized()]
	for i in sub.size() - 1:
		for j in seg:
			var col := c
			var mid_y: float = (sub[i][0] + sub[i + 1][0]) / 2.0
			match pattern:
				1:
					if (j + 1) / 2 % 2 == 0:
						col = c2
				2:
					if int(floorf(mid_y / 0.085)) % 2 == 0:
						col = c2
				3:
					if absf(sin(TAU * (j + 0.5) / seg) * 0.16 - (mid_y - 1.25)) < 0.055:
						col = c2
				4:
					if sin(TAU * (j + 0.5) / seg) > 0.0:
						col = c2
			var q := [point.call(i, j), point.call(i + 1, j), point.call(i + 1, j + 1), point.call(i, j + 1)]
			var rising: bool = sub[i + 1][0] > sub[i][0]
			for idx in ([0, 1, 2, 0, 2, 3] if not rising else [0, 2, 1, 0, 3, 2]):
				st.set_color(col)
				st.set_normal(q[idx][1])
				st.add_vertex(q[idx][0])
	for end in [0, sub.size() - 1]: # إغلاق الطرفين
		var r: Array = sub[end]
		var top: bool = r[0] >= sub[sub.size() - 1 - end][0]
		for j in seg:
			var tri := [Vector3(r[3], r[0], 0), point.call(end, j)[0], point.call(end, j + 1)[0]]
			if not top:
				tri = [tri[0], tri[2], tri[1]]
			for v in tri:
				st.set_color(c2 if pattern == 4 and v.z > 0 else c)
				st.set_normal(Vector3.UP if top else Vector3.DOWN)
				st.add_vertex(v)
	var m := st.commit()
	_cache[k] = m
	return m

func _lp(parent: Node3D, mesh: Mesh, pos := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = vmat()
	mi.position = pos
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

## detail: وجه كامل وبدلة (للمقابلات)
func build(shirt: Color, shorts: Color, detail := false, second := Color.WHITE, pattern := 0) -> void:
	var skin: Color = [Color("#f6d0ae"), Color("#eab98f"), Color("#d39a6c"), Color("#b57c52"), Color("#8a5a3b"), Color("#63402a")][randi() % 6]
	var hair: Color = [Color("#14100e"), Color("#3b2416"), Color("#8a6428"), Color("#1d1612"), Color("#c9a45c")][randi() % 5]
	var trim := Color("#ffffff") if shirt.get_luminance() < 0.6 else Color("#16213a")
	var sleeve := second if pattern == 4 else shirt
	_body = _pivot(self, Vector3.ZERO)
	var spine := _pivot(_body, Vector3(0, 1.0, 0))
	_chest = _pivot(spine, Vector3(0, -1.0, 0))
	_lp(_chest, loft("torso", [[0.98, .098, .142, 0], [1.08, .092, .138, 0], [1.2, .112, .168, .006], [1.33, .132, .205, .01],
		[1.43, .118, .232, 0], [1.49, .085, .19, -.006], [1.535, .055, .08, -.004]], shirt, second, pattern, 20))
	_lp(_body, loft("hips", [[0.84, .09, .14, 0], [0.91, .115, .17, -.008], [0.99, .102, .146, 0], [1.02, .098, .142, 0]], shorts))
	_lp(_chest, loft("neck", [[1.5, .056, .062, 0], [1.6, .048, .052, .006], [1.66, .05, .052, .01]], skin), Vector3.ZERO, false)
	_lp(_chest, loft("collar", [[1.515, .07, .09, -.003], [1.545, .06, .072, 0]], trim), Vector3.ZERO, false)
	_head = _pivot(_chest, Vector3(0, 1.72, 0))
	_lp(_head, loft("head", [[-.135, .03, .028, .045], [-.11, .075, .062, .025], [-.06, .102, .088, .008], [0, .11, .102, 0],
		[.06, .11, .1, -.004], [.11, .085, .078, -.01], [.14, .03, .03, -.012]], skin))
	var style := randi() % 5
	if style == 0: # قصير
		_lp(_head, loft("hair0", [[.035, .112, .106, -.014], [.08, .112, .104, -.008], [.125, .08, .074, -.006], [.155, .02, .02, -.006]], hair), Vector3.ZERO, false)
	elif style == 1: # قمة مرفوعة
		_lp(_head, loft("hair1", [[.05, .112, .104, -.016], [.1, .11, .09, .006], [.155, .09, .065, .02], [.185, .03, .025, .03]], hair), Vector3.ZERO, false)
	elif style == 2: # مجعد
		for i in 11:
			var a := TAU * i / 8.0
			var rr := 0.075 if i < 8 else 0.03
			_part(_head, _sphere(0.047), hair, Vector3(cos(a) * rr - 0.02, 0.09 if i < 8 else 0.14, sin(a) * rr))
	elif style == 3: # طويل
		_lp(_head, loft("hair3", [[-.09, .05, .1, -.075], [0, .075, .115, -.05], [.07, .12, .112, -.012], [.135, .085, .08, -.008], [.162, .02, .02, -.006]], hair), Vector3.ZERO, false)
	else: # حليق
		_lp(_head, loft("hair4", [[.055, .113, .103, -.008], [.11, .089, .081, -.01], [.143, .032, .032, -.012]], hair.lerp(skin, 0.45)), Vector3.ZERO, false)
	if randf() < 0.3: # لحية
		_lp(_head, loft("beard", [[-.142, .032, .03, .048], [-.11, .081, .067, .026], [-.07, .1, .084, .016]], hair), Vector3.ZERO, false)
	if not detail and randf() < 0.12:
		_lp(_head, loft("band", [[.055, .116, .108, -.008], [.075, .115, .106, -.008]], trim), Vector3.ZERO, false)
	for s in [-1.0, 1.0]:
		_part(_head, _sphere(0.026), skin, Vector3(-0.005, -0.005, 0.103 * s), Vector3(0.8, 1.15, 0.45))
		if detail:
			_part(_head, _sphere(0.016), Color("#f4f4f4"), Vector3(0.098, 0.012, 0.036 * s))
			_part(_head, _sphere(0.009), Color("#1a1a1a"), Vector3(0.11, 0.012, 0.036 * s))
			_part(_head, _cube(Vector3(0.014, 0.011, 0.042)), hair, Vector3(0.105, 0.042, 0.038 * s))
	if not detail: # ملامح الوجه
		for s in [-1.0, 1.0]:
			_part(_head, _sphere(0.017), Color("#f4f4f4"), Vector3(0.097, 0.012, 0.037 * s), Vector3(0.6, 0.8, 1))
			_part(_head, _sphere(0.01), Color("#17120e"), Vector3(0.108, 0.012, 0.037 * s))
			_part(_head, _cube(Vector3(0.012, 0.012, 0.044)), hair, Vector3(0.105, 0.042, 0.039 * s))
		_part(_head, _sphere(0.019), skin.darkened(0.08), Vector3(0.11, -0.02, 0), Vector3(0.9, 1.3, 0.9))
		_part(_head, _cube(Vector3(0.012, 0.012, 0.046)), Color("#8e3f38"), Vector3(0.097, -0.065, 0))
		var tall := randf_range(0.95, 1.07)
		var wide := tall * randf_range(0.94, 1.07)
		scale = Vector3(wide, tall, wide)
	if detail:
		_part(_head, _sphere(0.02), skin, Vector3(0.11, -0.022, 0), Vector3(0.9, 1.35, 0.9))
		_part(_head, _cube(Vector3(0.012, 0.011, 0.05)), Color("#96463f"), Vector3(0.096, -0.066, 0))
	var sock := shorts if detail else shirt
	var boot: Color = Color("#141414") if detail else [Color("#141414"), Color("#f4f4f4"), Color("#ff5a1f"), Color("#12d6e8"), Color("#c8ff2e")][randi() % 5]
	for s in [-1.0, 1.0]:
		var hip := _pivot(_body, Vector3(0, 0.92, 0.093 * s))
		_lp(hip, loft("thigh", [[-.45, .052, .052, 0], [-.36, .062, .058, .004], [-.2, .082, .074, .008], [-.04, .092, .084, 0]], skin if not detail else shorts))
		_lp(hip, loft("shortleg", [[-.25, .093, .086, .008], [-.1, .104, .094, .004], [.02, .1, .09, 0]], shorts))
		var knee := _pivot(hip, Vector3(0, -0.45, 0))
		_part(knee, _sphere(0.051), skin if not detail else shorts, Vector3(0.006, 0, 0)) # ركبة
		_lp(knee, loft("shin", [[-.41, .036, .034, 0], [-.3, .043, .042, -.006], [-.14, .066, .058, -.018], [-.03, .052, .052, 0], [.02, .053, .052, .002]], skin if not detail else shorts))
		if not detail:
			_lp(knee, loft("sock", [[-.415, .04, .038, 0], [-.3, .048, .046, -.006], [-.14, .071, .062, -.018], [-.09, .067, .06, -.012]], sock))
			_lp(knee, loft("socktop", [[-.11, .072, .064, -.015], [-.078, .069, .062, -.011]], trim), Vector3.ZERO, false)
		var ankle := _pivot(knee, Vector3(0, -0.41, 0))
		_part(ankle, _sphere(0.062), boot, Vector3(0.045, -0.02, 0), Vector3(2.0, 0.72, 0.9))
		_part(ankle, _sphere(0.042), sock if not detail else boot, Vector3(0.0, 0.004, 0))
		_part(ankle, _cube(Vector3(0.22, 0.018, 0.085)), Color("#202020"), Vector3(0.05, -0.06, 0))
		_feet.append(ankle)
		_legs.append(hip)
		_knees.append(knee)
		var shoulder := _pivot(_chest, Vector3(0, 1.43, 0.232 * s))
		shoulder.rotation.x = -0.14 * s
		_part(shoulder, _sphere(0.064), sleeve, Vector3(0, -0.012, -0.008 * s), Vector3(0.95, 1.0, 1.0))
		_lp(shoulder, loft("upper", [[-.29, .042, .04, 0], [-.16, .053, .05, 0], [-.04, .06, .058, 0], [.035, .048, .05, 0]], sleeve if detail or keeper else skin))
		if not detail and not keeper:
			_lp(shoulder, loft("sleeve", [[-.16, .059, .056, 0], [-.04, .067, .065, 0], [.042, .052, .054, 0]], sleeve))
		var elbow := _pivot(shoulder, Vector3(0, -0.29, 0))
		_lp(elbow, loft("fore", [[-.26, .028, .026, 0], [-.1, .046, .042, 0], [.015, .043, .041, 0]], sleeve if detail or keeper else skin))
		var glove := Color("#f4f4f4") if keeper else skin
		var big := 1.4 if keeper else 1.0
		_part(elbow, _sphere(0.033 * big), glove, Vector3(0, -0.285, 0), Vector3(1.0, 1.15, 0.62)) # كف
		for f in 4: # صوابع
			_part(elbow, _capsule(0.0085 * big, 0.06 * big), glove, Vector3((f - 1.5) * 0.017 * big, -0.285 - 0.044 * big, 0))
		_part(elbow, _capsule(0.0105 * big, 0.052 * big), glove, Vector3(0.03 * big, -0.29, -0.012 * s), Vector3.ONE).rotation.z = 0.7
		_part(elbow, _sphere(0.04), sleeve if detail or keeper else skin, Vector3(0, -0.003, 0))
		_arms.append(shoulder)
		_elbows.append(elbow)
	_merge(_body)

## بندمج قطع كل مفصل في مجسم واحد عشان الموبايل يرسم أسرع
func _merge(node: Node3D) -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var index := PackedInt32Array()
	var shadowed := false
	for c in node.get_children():
		if not c is MeshInstance3D:
			_merge(c)
			continue
		var arr: Array = c.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var own = arr[Mesh.ARRAY_COLOR]
		var flat: Color = Color.WHITE if c.material_override == vmat() else c.material_override.albedo_color
		var tr: Transform3D = c.transform
		var nb := tr.basis.inverse().transposed()
		var base := verts.size()
		for i in v.size():
			verts.append(tr * v[i])
			norms.append((nb * nr[i]).normalized())
			cols.append(own[i] if c.material_override == vmat() and own != null else flat)
		var idx = arr[Mesh.ARRAY_INDEX]
		if idx == null or idx.size() == 0:
			for i in v.size():
				index.append(base + i)
		else:
			for i in idx:
				index.append(base + i)
		if c.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			shadowed = true
		node.remove_child(c)
		c.free()
	if verts.is_empty():
		return
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = norms
	out[Mesh.ARRAY_COLOR] = cols
	out[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	_lp(node, mesh, Vector3.ZERO, shadowed)

func number(n: int, col: Color) -> void:
	var l := Label3D.new()
	l.text = str(n)
	l.font_size = 64
	l.pixel_size = 0.004
	l.modulate = col
	l.outline_size = 0
	l.position = Vector3(-0.145, 1.3, 0)
	l.font = load("res://fonts/bold.tres")
	l.rotation.y = -PI / 2
	_chest.add_child(l)

## اسم اللاعب على ضهر الفانلة وشارة الكابتن
func shirt_name(n: String, col: Color) -> void:
	var l := Label3D.new()
	l.text = PreMatch.surname(n).to_upper()
	l.font = load("res://fonts/bold.tres")
	l.font_size = 40
	l.pixel_size = 0.0017 * minf(1.0, 10.0 / maxf(l.text.length(), 1.0))
	l.modulate = col
	l.outline_size = 0
	l.position = Vector3(-0.15, 1.42, 0)
	l.rotation.y = -PI / 2
	_chest.add_child(l)

func armband() -> void:
	_part(_arms[0], _capsule(0.066, 0.17), Color("#ffe14d"), Vector3(0, -0.11, 0), Vector3(1.0, 0.55, 1.0))

func act(kind: String, secs: float) -> void:
	pose = kind
	pose_t = secs

func tie(c: Color) -> void:
	_part(_chest, _cube(Vector3(0.012, 0.26, 0.045)), c, Vector3(0.14, 1.34, 0))

func _pose(delta: float) -> void:
	pose_t -= delta
	var beat := sin(_t * 4.0)
	match pose:
		"point": # إيد بتشاور وإيد عند البق
			_arms[1].rotation = Vector3(-0.25 + beat * 0.25, 0, 1.55)
			_elbows[1].rotation.z = 0.1 + maxf(0.0, beat) * 0.6
			_arms[0].rotation = Vector3(0.35, 0, 1.15)
			_elbows[0].rotation.z = 2.1
			_head.rotation.z = beat * 0.08
		"fist":
			_t += delta * 3.0
			var up := maxf(0.0, sin(_t * 2.0))
			_arms[1].rotation = Vector3(-0.2, 0, 0.9 + up * 1.6)
			_elbows[1].rotation.z = 2.0 - up * 1.3
			_arms[0].rotation = Vector3(0.3, 0, 0.6)
			_elbows[0].rotation.z = 1.9
			_body.position.y = up * 0.14
			_body.rotation.z = -0.06
		"jump":
			_t += delta * 3.0
			for i in 2:
				_arms[i].rotation = Vector3(0.45 if i == 0 else -0.45, 0, 2.75)
				_elbows[i].rotation.z = 0.3 + absf(beat) * 0.3
			_body.position.y = absf(sin(_t * 2.0)) * 0.3
		"clap":
			_t += delta * 4.0
			for i in 2:
				var gap := 0.05 + absf(sin(_t * 2.5)) * 0.3
				_arms[i].rotation = Vector3(-gap if i == 0 else gap, 0, 1.5)
				_elbows[i].rotation.z = 0.7
		"shake": # الإيد اليمين قدام بتهز، والشمال بتطبطب
			_t += delta * 2.0
			var pump := sin(_t * 5.0) * 0.09
			_arms[1].rotation = Vector3(0.0, 0, 0.75 + pump)
			_elbows[1].rotation.z = 0.75 - pump
			_arms[0].rotation = Vector3(-0.12, 0, 0.9)
			_elbows[0].rotation.z = 0.9
			_head.rotation.z = -0.06 + pump * 0.4
			_body.position.y = 0.0
		"angry": # بيهز راسه ويرمي إيديه
			_t += delta * 3.0
			var throw := maxf(0.0, sin(_t * 1.7))
			for i in 2:
				_arms[i].rotation = Vector3((0.5 if i == 0 else -0.5) * throw, 0, 0.5 + throw * 1.5)
				_elbows[i].rotation.z = 2.3 - throw * 1.6
			_head.rotation = Vector3(0, sin(_t * 5.0) * 0.45, -0.15)
			_chest.get_parent().rotation.z = -0.18 * (1.0 - throw)
			_body.position.y = -0.03
		"sad":
			_head.rotation.z = -0.35
			for i in 2:
				_arms[i].rotation = Vector3(0.45 if i == 0 else -0.45, 0, 0.3)
				_elbows[i].rotation.z = 1.9

func kick() -> void:
	_kick = KICK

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

func _joints() -> Array:
	return _legs + _knees + _feet + _arms + _elbows + [_chest.get_parent(), _head, _body]

## حركة بشرية: خطوة بكعب ومشط، وسط وكتف عكس بعض، وكل وضع بيدخل على اللي بعده بنعومة
func animate(delta: float) -> void:
	var joints := _joints()
	if _prev.size() != joints.size():
		_prev = joints.map(func(j): return j.rotation)
	var speed := vel.length()
	var prev_t := _t
	_t = prev_t + delta * (2.2 + speed * 1.45)
	var amp := clampf(speed / 6.5, 0.0, 1.0)
	var run := clampf((speed - 2.5) / 4.0, 0.0, 1.0) # مشي → جري
	var accel := (speed - _last_speed) / maxf(delta, 0.001)
	_last_speed = speed
	_lean = lerpf(_lean, clampf(accel * 0.012, -0.12, 0.16), minf(1.0, delta * 6.0))
	var breathe := sin(_t * 0.9) * (1.0 - amp)
	var spine: Node3D = _chest.get_parent()
	for i in 2:
		var ph := _t + PI * i
		var swing := sin(ph)
		var lift := maxf(0.0, cos(ph)) # الرجل وهي راجعة لقدام
		_legs[i].rotation = Vector3(0, 0, swing * lerpf(0.5, 0.95, run) * amp + 0.12 * run + 0.03 * (1.0 - amp))
		_knees[i].rotation = Vector3(0, 0, -(lift * lerpf(0.9, 1.9, run) + maxf(0.0, -sin(ph + 0.6)) * 0.25) * amp - 0.07)
		_feet[i].rotation = Vector3(0, 0, (swing * 0.28 - lift * 0.35) * amp + 0.04)
		_arms[i].rotation = Vector3((0.14 if i == 0 else -0.14), 0, -swing * lerpf(0.45, 0.95, run) * amp + 0.05 * breathe)
		_elbows[i].rotation = Vector3(0, 0, 0.22 + amp * lerpf(0.35, 1.25, run) + maxf(0.0, -swing) * 0.35 * amp)
	spine.rotation = Vector3(0, sin(_t) * 0.16 * amp, -(0.05 + 0.13 * run) * amp - _lean + 0.012 * breathe)
	_head.rotation = Vector3(0, -sin(_t) * 0.12 * amp + sin(_t * 0.23) * 0.2 * (1.0 - amp), (0.05 + 0.08 * run) * amp)
	_body.rotation = Vector3(0, -sin(_t) * 0.07 * amp, -_lean * 0.5)
	_body.position = Vector3(0, (absf(cos(_t)) * lerpf(0.025, 0.075, run) - 0.02 * run) * amp + 0.004 * breathe, 0)
	var still := 1.0 - clampf(speed / 1.2, 0.0, 1.0)
	if still > 0.0: # واقف: وقفة استعداد وبينقل وزنه من رجل لرجل
		var sway := sin(_t * 0.6 + home.x)
		for i in 2:
			var flex := (0.12 + 0.06 * sway * (1 if i == 0 else -1)) * still
			_legs[i].rotation += Vector3((-0.05 if i == 0 else 0.05) * still, 0, flex * 0.6)
			_knees[i].rotation.z -= flex * 1.2
			_feet[i].rotation.z += flex * 0.6
			_elbows[i].rotation.z += 0.25 * still
		_body.position += Vector3(0, -0.018 * still, 0.018 * sway * still)
	var quick := 18.0
	if _kick > 0.0: # مرجحة للخلف، ضربة، ومتابعة
		_kick -= delta
		var k := clampf(1.0 - _kick / KICK, 0.0, 1.0)
		var hip := lerpf(0.0, -0.75, k / 0.3) if k < 0.3 else (lerpf(-0.75, 1.35, (k - 0.3) / 0.35) if k < 0.65 else lerpf(1.35, 0.3, (k - 0.65) / 0.35))
		_legs[1].rotation.z = hip
		_knees[1].rotation.z = -1.5 * clampf(1.0 - absf(k - 0.3) / 0.3, 0.0, 1.0) - 0.1
		_feet[1].rotation.z = -0.5
		_legs[0].rotation.z = 0.12
		_knees[0].rotation.z = -0.28
		spine.rotation = Vector3(0, lerpf(-0.3, 0.45, k), 0.1 - 0.3 * k)
		_arms[0].rotation = Vector3(0.9, 0, 0.3)
		_arms[1].rotation = Vector3(-0.5, 0, -0.5)
		quick = 32.0
	if cheer > 0.0: # احتفال
		cheer -= delta
		_t += delta * 3.0
		_arms[0].rotation = Vector3(2.5, 0, sin(_t * 2.0) * 0.2)
		_arms[1].rotation = Vector3(-2.5, 0, sin(_t * 2.0) * 0.2)
		_elbows[0].rotation.z = 0.25
		_elbows[1].rotation.z = 0.25
		_head.rotation.z = 0.2
		_body.position.y = absf(sin(_t * 2.2)) * 0.28
	rotation.y = lerp_angle(rotation.y, atan2(-facing.z, facing.x), minf(1.0, delta * 10.0))
	if hold_up > 0.0:
		hold_up -= delta
		for i in 2:
			_arms[i].rotation.z = 2.9
			_elbows[i].rotation.z = 0.5
	if hold_one > 0.0:
		hold_one -= delta
		_arms[1].rotation.z = 3.0
		_elbows[1].rotation.z = 0.0
	if _jump > 0.0:
		_jump -= delta
		var up := sin(clampf(1.0 - _jump / 0.55, 0.0, 1.0) * PI)
		_body.position.y = up * 0.55
		for i in 2:
			_knees[i].rotation.z = -0.9 * up
			_feet[i].rotation.z = -0.6 * up
			_arms[i].rotation.z = 1.2 * up
	if _slide > 0.0:
		_slide -= delta
		_body.rotation.z = 1.15
		_body.position.y = -0.3
		_legs[0].rotation.z = 0.5
		_knees[0].rotation.z = -0.1
		_legs[1].rotation.z = 0.2
		_knees[1].rotation.z = -1.3
		_arms[0].rotation = Vector3(0.8, 0, -0.8)
		_arms[1].rotation = Vector3(-0.5, 0, -0.4)
		spine.rotation.z = -0.35
	if _fall > 0.0:
		_fall -= delta
		var k := clampf((1.6 - _fall) * 5.0, 0.0, 1.0) * clampf(_fall * 3.0, 0.0, 1.0)
		_body.rotation.z = -1.5 * k
		_body.position.y = 0.18 * k
		for i in 2:
			_arms[i].rotation.z = 1.6 * k
			_knees[i].rotation.z = -(0.4 + 0.7 * i) * k
	if _dive > 0.0:
		_dive -= delta
		var k := sin(clampf(1.0 - _dive / 0.8, 0.0, 1.0) * PI)
		_body.rotation.x = 1.35 * k * _dive_side
		_body.position.y = 0.55 * k
		for i in 2:
			_arms[i].rotation.z = 2.8
			_elbows[i].rotation.z = 0.1
	if pose_t > 0.0:
		_pose(delta)
	var mix := 1.0 - exp(-quick * delta)
	for i in joints.size():
		var j: Node3D = joints[i]
		var from: Vector3 = _prev[i]
		j.rotation = Vector3(lerp_angle(from.x, j.rotation.x, mix), lerp_angle(from.y, j.rotation.y, mix), lerp_angle(from.z, j.rotation.z, mix))
		_prev[i] = j.rotation
	if _skill > 0.0: # مراوغة: دوران كامل (برّه التنعيم)
		_skill -= delta
		_body.rotation.y = (0.45 - _skill) / 0.45 * TAU
