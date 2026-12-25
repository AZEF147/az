class_name CityView
extends Control
## المشهد ثلاثي الأبعاد لمدينة النادي

var ui: Node
var chosen := ""
var cam: Camera3D
var root: Node3D
var labels: Array = []
var boats: Array[Node3D] = []
var t := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = str(Game.my_club().name).hash()
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(holder)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	holder.add_child(vp)
	root = Node3D.new()
	vp.add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#7fb4dd")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#cfe0ff")
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	root.add_child(sun)
	_world()
	cam = Camera3D.new()
	cam.fov = 45
	cam.position = Vector3(0, 27, 33)
	root.add_child(cam)
	cam.look_at(Vector3(0, 0, -1))
	_labels()

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m

func _mesh(mesh: PrimitiveMesh, pos: Vector3, c: Color, parent: Node3D = null) -> MeshInstance3D:
	mesh.material = _mat(c)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	(parent if parent else root).add_child(mi)
	return mi

func _box(size_v: Vector3, pos: Vector3, c: Color, parent: Node3D = null) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size_v
	return _mesh(b, pos, c, parent)

func _cyl(top: float, bottom: float, h: float, pos: Vector3, c: Color) -> void:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 10
	_mesh(m, pos, c)

func _pitch(center: Vector3, w: float, d: float) -> void:
	for i in 8:
		_box(Vector3(w / 8.0, 0.1, d), center + Vector3(-w / 2 + (i + 0.5) * w / 8.0, 0, 0), Color("#2f8f3c") if i % 2 == 0 else Color("#38a046"))
	for z in [-d / 2, d / 2]:
		_box(Vector3(w, 0.03, 0.08), center + Vector3(0, 0.07, z), Color.WHITE)
	for x in [-w / 2, 0.0, w / 2]:
		_box(Vector3(0.08, 0.03, d), center + Vector3(x, 0.07, 0), Color.WHITE)

func _world() -> void:
	var lv := City.levels()
	var col := Color(Game.my_club().color)
	_box(Vector3(120, 0.4, 100), Vector3(0, -0.9, 0), Color("#24587f")) # مية
	_box(Vector3(44, 0.9, 36), Vector3(0, -0.45, -1), Color("#6f9a43"))
	_box(Vector3(30, 0.9, 8), Vector3(-24, -0.46, -24), Color("#628a3c"))
	_box(Vector3(36, 0.9, 10), Vector3(20, -0.47, -27), Color("#5a8238"))
	for z in [-9.0, 6.5]: # طرق
		_box(Vector3(44, 0.04, 1.6), Vector3(0, 0.02, z), Color("#3a3f4a"))
	for x in [-8.0, 8.0]:
		_box(Vector3(1.6, 0.05, 36), Vector3(x, 0.02, -1), Color("#3a3f4a"))
	_box(Vector3(14, 0.06, 12), Vector3(0, 0.03, -1), Color("#4a505c"))
	# الملعب: المدرجات بتعلى مع المستوى
	var rows: int = 2 + int(lv.stadium)
	_pitch(Vector3(0, 0.12, -1), 7.6, 5.0)
	for r in rows:
		var y := 0.25 + r * 0.32
		for side in [-1.0, 1.0]:
			_box(Vector3(8.6 + r * 0.9, 0.3, 0.45), Vector3(0, y, -1 + side * (3.0 + r * 0.45)), col if r % 2 == 0 else Color("#e8ecf6"))
			_box(Vector3(0.45, 0.3, 6.0 + r * 0.9), Vector3(side * (4.3 + r * 0.45), y, -1), col if r % 2 == 0 else Color("#e8ecf6"))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var h := 2.5 + rows * 0.3
			var at := Vector3(x * (4.5 + rows * 0.45), h / 2, -1 + z * (3.2 + rows * 0.45))
			_cyl(0.07, 0.1, h, at, Color("#cfd5e0"))
			_box(Vector3(0.7, 0.35, 0.2), at + Vector3(0, h / 2, 0), Color("#fffbe0"))
	# الأكاديمية
	_pitch(Vector3(-14, 0.08, 2), 6.0, 3.8)
	for i in 1 + int(lv.academy) / 2:
		_box(Vector3(3.2, 1.3, 2.0), Vector3(-15.5 + i * 3.4, 0.65, -4), Color("#c56a3c"))
		_box(Vector3(3.4, 0.2, 2.2), Vector3(-15.5 + i * 3.4, 1.4, -4), Color("#7a3a24"))
	# التدريب
	_pitch(Vector3(12.5, 0.08, 10.5), 7.0, 4.6)
	for i in 6:
		_cyl(0.02, 0.18, 0.4, Vector3(10 + i, 0.3, 10.5 + sin(i) * 1.2), Color("#ff8c1a"))
	_box(Vector3(3.0, 1.0, 1.8), Vector3(15, 0.5, 4), Color("#9aa4b8"))
	# الكشافين
	_box(Vector3(3.0, 1.1 + int(lv.scout) * 0.35, 2.4), Vector3(13, (1.1 + int(lv.scout) * 0.35) / 2, -6), Color("#4d5b78"))
	_cyl(0.9, 0.1, 0.4, Vector3(13, 1.7 + int(lv.scout) * 0.35, -6), Color("#e8ecf6"))
	# منطقة النادي
	for i in 2 + int(lv.shop) / 2:
		_box(Vector3(2.2, 1.0 + (i % 2) * 0.4, 1.8), Vector3(-6 + i * 2.6, 0.6, -13), col.lerp(Color.WHITE, 0.25 * (i % 3)))
	# شجر
	for i in 170:
		var p := Vector3(rng.randf_range(-21, 21), 0, rng.randf_range(-18, 16))
		if absf(p.x) < 9.5 and p.z > -10.5 and p.z < 7.5:
			continue
		if absf(p.x - 12.5) < 4.6 and p.z > 2.5 or absf(p.x + 14) < 4.5 and absf(p.z) < 6 or absf(p.x - 13) < 3 and absf(p.z + 6) < 3 or absf(p.z + 13) < 2 and absf(p.x) < 9:
			continue
		if absf(p.z + 9) < 1.4 or absf(p.z - 6.5) < 1.4 or absf(absf(p.x) - 8) < 1.4:
			continue
		var s := rng.randf_range(0.6, 1.1)
		_cyl(0.07 * s, 0.1 * s, 0.6 * s, p + Vector3(0, 0.3 * s, 0), Color("#6b4a2b"))
		_cyl(0.0, 0.55 * s, 1.3 * s, p + Vector3(0, 1.1 * s, 0), Color("#2e6b34").lightened(rng.randf() * 0.2))
	for i in 5: # مراكب
		var b := Node3D.new()
		b.position = Vector3(-30 + i * 2.5 if i < 3 else 27.0, -0.55, -8 + i * 5.0)
		root.add_child(b)
		_box(Vector3(1.6, 0.3, 0.6), Vector3.ZERO, Color("#f4f6ff") if i % 2 == 0 else Color("#b83232"), b)
		var sail := PrismMesh.new()
		sail.size = Vector3(0.9, 1.3, 0.05)
		_mesh(sail, Vector3(0, 0.8, 0), Color.WHITE, b)
		boats.append(b)

func _labels() -> void:
	var lv := City.levels()
	for p in City.PLACES:
		var b: Button = ui.button("", func(): _pick(p[0]), self)
		b.size = Vector2(216, 62)
		b.custom_minimum_size = Vector2(216, 62)
		for st in ["normal", "hover", "pressed"]:
			var sb: StyleBoxFlat = ui._sb(Color("#10183a") if st != "pressed" else Color("#1d4a52"), Color("#2ff0a8"))
			sb.set_border_width_all(0)
			sb.border_width_bottom = 3
			b.add_theme_stylebox_override(st, sb)
		var ic := Icon.make(p[2], Color("#2ff0a8"), 34)
		ic.position = Vector2(10, 14)
		b.add_child(ic)
		var name_l := PlayerCard._text(p[1], 17, Color.WHITE)
		name_l.position = Vector2(48, 6)
		name_l.size = Vector2(122, 50)
		b.add_child(name_l)
		var ring := Ring.make(int(lv[p[0]]), 40)
		ring.position = Vector2(170, 11)
		ring.size = Vector2(40, 40)
		b.add_child(ring)
		var stem := ColorRect.new()
		stem.color = Color(0.18, 0.94, 0.66, 0.8)
		stem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(stem)
		move_child(stem, 1)
		labels.append([b, stem, p[3]])
	if chosen:
		_panel()

func _pick(key: String) -> void:
	City.open(ui, key)

func _panel() -> void:
	var place: Array = City.PLACES.filter(func(p): return p[0] == chosen)[0]
	var level := int(City.levels()[chosen])
	var holder := VBoxContainer.new()
	add_child(holder)
	var v: VBoxContainer = ui.card(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	holder.offset_left = 90
	holder.offset_right = -90
	holder.offset_top = -190
	Dash.line(v, "%s  •  المستوى %d من 5" % [place[1], level], 24, Color("#ffc857"))
	Dash.line(v, place[4], 17)
	if ui.last_note:
		Dash.line(v, ui.last_note, 18, Color("#2ff0a8"))
		ui.last_note = ""
	var h := Dash.row(v)
	if Game.career.role == "manager" and level < 5:
		ui.primary(ui.button("طوّر بـ %d مليون" % City.COST[level], func():
			ui.last_note = City.upgrade(chosen)
			City.open(ui, chosen), h)).custom_minimum_size.y = 48
	ui.button("إغلاق", func(): City.open(ui), h)

func _process(delta: float) -> void:
	t += delta
	for i in boats.size():
		boats[i].position.z += sin(t * 0.3 + i) * delta * 0.5
	for l in labels:
		var anchor: Vector2 = cam.unproject_position(l[2]) * (size / Vector2(cam.get_viewport().size))
		var lift := 70.0
		l[0].position = Vector2(clampf(anchor.x - 108, 4, size.x - 220), maxf(4.0, anchor.y - lift - 62))
		l[1].position = Vector2(anchor.x - 1.5, l[0].position.y + 62)
		l[1].size = Vector2(3, maxf(0.0, anchor.y - l[1].position.y))
