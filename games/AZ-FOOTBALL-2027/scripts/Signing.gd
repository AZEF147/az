class_name Signing
## تقديم اللاعب الجديد: خلفية بشعار النادي، المدرب بيستقبله، والتيشيرت بألوان النادي

static func colours(club: Dictionary) -> Array:
	var real := Colors.find(str(club.name))
	if not real.is_empty():
		return [Color(real[0]), Color(real[1]), int(real[2])]
	var c := Color(str(club.color))
	return [c, Color("#f4f4f4") if c.get_luminance() < 0.6 else Color("#14213d"), 0]

static func stage(sc) -> void:
	var club: Dictionary = Game.my_club()
	var col := colours(club)
	var main: Color = col[0]
	var second: Color = col[1]
	var root: Node3D = sc.root
	sc.box(Vector3(14, 0.1, 10), Vector3(0, -0.05, 0), main.darkened(0.75))
	# شعار النادي بيترسم مرة ويتعلق على مربعات الخلفية
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.add_child(Crest.make(str(club.name), str(club.color), 256))
	root.add_child(vp) # تحت عقدة 3D عشان ما يترسمش على الشاشة
	var badge := StandardMaterial3D.new()
	badge.albedo_texture = vp.get_texture()
	badge.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	badge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var sponsors: Array = Sponsors.for_club(str(club.name))
	var words: Array = sponsors if not sponsors.is_empty() else ["AZ FUTURE STUDIO", "AZ FOOTBALL 2027"]
	var tile := main.darkened(0.35)
	for row in 7:
		for i in 11:
			var at := Vector3((i - 5) * 0.62, 0.25 + row * 0.44, -1.2)
			var white := (row + i) % 2 == 1
			sc.box(Vector3(0.61, 0.43, 0.04), at, Color("#eef0f4") if white else tile)
			if white:
				var word := str(words[(row + i / 2) % words.size()])
				sc.label3(word, at + Vector3(0, 0, 0.03), minf(0.0016, 0.55 / (word.length() * 40.0)), tile)
			else:
				var q := MeshInstance3D.new()
				var m := QuadMesh.new()
				m.size = Vector2(0.38, 0.38)
				q.mesh = m
				q.material_override = badge
				q.position = at + Vector3(0, 0, 0.03)
				root.add_child(q)
	var player: Footballer = sc.person(Color("#111a2e"), Color("#0d1322"), Vector3(-0.28, 0, 0), Vector3(0.05, 0, 1), false, Game.settings.look, true)
	var coach: Footballer = sc.person(Color("#20242c"), Color("#16181f"), Vector3(0.6, 0, -0.08), Vector3(-0.35, 0, 1), false, {}, true)
	player.rotation.y = -PI / 2.0
	coach.rotation.y = -PI / 2.0 - 0.3
	sc.speaker = coach
	sc.holder = player
	sc.held = _shirt(root, main, second, col[2])
	for p in sc.get_meta("unused", []):
		p.queue_free()
	sc.set_meta("signer", player)
	sc.set_meta("coach", coach)
	# ترابيزة بقماش النادي ومايكات القنوات قدامه
	sc.box(Vector3(2.5, 0.56, 0.42), Vector3(0.1, 0.28, 0.72), main.darkened(0.25))
	sc.box(Vector3(2.54, 0.04, 0.46), Vector3(0.1, 0.58, 0.72), Color("#f2f2f2"))
	sc.label3(str(club.name), Vector3(0.1, 0.34, 0.945), minf(0.0022, 2.0 / maxf(1.0, str(club.name).length() * 34.0)))
	var tags := [["AZ TV", "#c8202f"], ["SPORT 7", "#1f57c3"], ["الملعب", "#178a46"], ["MIC ON", "#17181c"], ["نجوم", "#ef7a16"]]
	for i in tags.size():
		var x := -0.62 + i * 0.36
		var lean := (2 - i) * 0.12
		for part in [[Vector3(0.018, 0.26, 0.018), Vector3(0, 0.88, 0), Color("#202228")], [Vector3(0.085, 0.085, 0.085), Vector3(0, 1.0, -0.02), Color(tags[i][1])], [Vector3(0.055, 0.07, 0.055), Vector3(0, 1.07, -0.03), Color("#15161a")], [Vector3(0.14, 0.015, 0.1), Vector3(0, 0.765, 0), Color("#202228")]]:
			var box: MeshInstance3D = sc.box(part[0], Vector3(x, -0.16, 0.74) + part[1], part[2])
			box.position.x += lean * (part[1].y - 0.76) * 0.3
		sc.label3(tags[i][0], Vector3(x, 0.84, 0.8), 0.0006)
	var l := OmniLight3D.new()
	l.position = Vector3(-0.8, 2.0, 1.6)
	l.light_energy = 0.6
	root.add_child(l)
	sc.cam.fov = 32
	sc.cam.position = Vector3(0.1, 1.5, 4.25)
	sc.cam.look_at(Vector3(0.05, 1.06, 0))

## وضع الإيدين كل فريم: اللاعب ماسك التيشيرت والمدرب بيسلم عليه
static func pose(sc) -> void:
	var p: Footballer = sc.get_meta("signer")
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		p._arms[i].rotation = Vector3(s * 0.1, 0, 0.62) # كل إيد ماسكة كتف التيشيرت
		p._elbows[i].rotation = Vector3(-s * 0.06, 0, 1.35)
	var coach: Footballer = sc.get_meta("coach")
	coach._arms[0].rotation = Vector3(0.1, 0, 0.45 + sin(sc.t * 4.0) * 0.04) # إيده على كتف اللاعب ترحيب
	coach._elbows[0].rotation = Vector3(0, 0, 0.7)

static func _flat(parent: Node3D, pts: PackedVector2Array, c: Color, z: float) -> void:
	var tris := Geometry2D.triangulate_polygon(pts)
	if tris.is_empty():
		return
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	for i in tris:
		v.append(Vector3(pts[i].x, pts[i].y, z - absf(pts[i].x) * 0.07)) # القماش بينحني شوية
		n.append(Vector3(pts[i].x * 0.5, 0, 1).normalized())
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.35
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	parent.add_child(mi)

## تيشيرت النادي بالاسم والرقم (ضهره للكاميرا)
static func _shirt(root: Node3D, main: Color, second: Color, pattern: int) -> Node3D:
	var node := Node3D.new()
	root.add_child(node)
	var body := PackedVector2Array([Vector2(-.2, .03), Vector2(-.08, .045), Vector2(0, .015), Vector2(.08, .045), Vector2(.2, .03),
		Vector2(.19, -.2), Vector2(.2, -.54), Vector2(.07, -.555), Vector2(-.07, -.555), Vector2(-.2, -.54), Vector2(-.19, -.2)])
	_flat(node, body, main, 0.0)
	if pattern == 1: # أقلام طولية
		for x in [-.16, -.02, .12]:
			for piece in Geometry2D.intersect_polygons(body, PackedVector2Array([Vector2(x, .1), Vector2(x + .06, .1), Vector2(x + .06, -.6), Vector2(x, -.6)])):
				_flat(node, piece, second, 0.003)
	elif pattern == 2:
		for y in [-.14, -.3, -.46]:
			for piece in Geometry2D.intersect_polygons(body, PackedVector2Array([Vector2(-.3, y), Vector2(.3, y), Vector2(.3, y - .07), Vector2(-.3, y - .07)])):
				_flat(node, piece, second, 0.003)
	for s in [-1.0, 1.0]: # الأكمام وحرفها
		_flat(node, PackedVector2Array([Vector2(s * .2, .03), Vector2(s * .35, -.07), Vector2(s * .29, -.18), Vector2(s * .19, -.12)]), main if pattern == 1 else second, -0.004)
		_flat(node, PackedVector2Array([Vector2(s * .35, -.07), Vector2(s * .29, -.18), Vector2(s * .27, -.168), Vector2(s * .33, -.058)]), second if pattern == 1 else main, 0.004)
	_flat(node, PackedVector2Array([Vector2(-.08, .045), Vector2(0, .015), Vector2(.08, .045), Vector2(0, .028)]), second, 0.006)
	var ink := Color.WHITE if main.get_luminance() < 0.65 else Color("#14213d")
	var name_ := str(Game.me().get("name", "")) if Game.career.role == "player" else ""
	var number := int(Game.me().get("number", 10)) if name_ != "" else 10
	for item in [[name_, -0.09, 0.00055], [str(number), -0.27, 0.0021]]:
		var t := Label3D.new()
		t.text = item[0]
		t.font = load("res://fonts/bold.tres")
		t.font_size = 96
		t.outline_size = 10
		t.pixel_size = minf(item[2], 0.34 / maxf(1.0, str(item[0]).length() * 52.0))
		t.modulate = ink
		t.outline_modulate = main.darkened(0.5) if ink == Color.WHITE else Color.WHITE
		t.position = Vector3(0, item[1], 0.02)
		node.add_child(t)
	node.scale = Vector3.ONE * 1.12
	return node
