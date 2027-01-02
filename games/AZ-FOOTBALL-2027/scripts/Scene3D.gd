extends SubViewportContainer
## مشاهد المقابلات ثلاثية الأبعاد: مكتب المدرب، المؤتمر الصحفي، غرفة التوقيع

var kind := "coach" # coach | press | office
var accent := Color("#1d4ed8")
var people: Array[Footballer] = []
var speaker: Footballer
var cam: Camera3D
var root: Node3D
var talking := 0.0
# حفل الجوايز
var spots: Array = []
var walker: Footballer
var walk_to := Vector3.INF
var suspense := 0.0
var holder: Footballer # الفايز وهو ماسك الجايزة
var held: Node3D
var t := 0.0

func _ready() -> void:
	stretch = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	root = Node3D.new()
	vp.add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0b1220")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#aab4c8")
	env.ambient_light_energy = 0.55
	if kind == "gala": # ليلة في الاستاد
		StadiumSet.sky(env)
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	root.add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(1.2, 2.3, 0.6)
	lamp.light_color = Color("#ffd8a0")
	lamp.light_energy = 0.7
	root.add_child(lamp)
	if kind == "gala":
		sun.light_energy = 0.7
		lamp.light_energy = 0.3
	cam = Camera3D.new()
	cam.fov = 38
	root.add_child(cam)
	_build()
	talking = 3.0

func box(size_: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size_
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Footballer.mat(c)
	mi.position = pos
	root.add_child(mi)
	return mi

func person(shirt: Color, trousers: Color, pos: Vector3, face: Vector3, sit := true, look := {}, suit := true) -> Footballer:
	var p := Footballer.new()
	if look:
		p.data = {"name": "", "look": look}
	p.hero = true
	p.build(shirt, trousers, suit)
	p.position = pos
	p.facing = face.normalized()
	p.rotation.y = atan2(-p.facing.z, p.facing.x)
	root.add_child(p)
	if sit:
		p.sit()
		box(Vector3(0.5, 0.08, 0.55), pos + Vector3(0, 0.47, 0), Color("#22262e"))
		box(Vector3(0.08, 0.8, 0.55), pos + Vector3(0, 0.9, 0) - p.facing * 0.3, Color("#22262e"))
	people.append(p)
	return p

func label3(txt: String, pos: Vector3, size_: float, c := Color.WHITE) -> void:
	var l := Label3D.new()
	l.text = txt
	l.font = load("res://fonts/bold.tres")
	l.font_size = 64
	l.pixel_size = size_
	l.modulate = c
	l.position = pos
	root.add_child(l)

func _build() -> void:
	if kind == "leave" or kind == "welcome":
		Move.stage(self)
		return
	if kind == "sign":
		Signing.stage(self)
		return
	if kind == "gala":
		Gala.stage(self)
		return
	if kind.begins_with("life"):
		Life.stage(self)
		return
	box(Vector3(14, 0.1, 10), Vector3(0, -0.05, 0), Color("#3a2f28"))
	if kind == "press":
		box(Vector3(10, 4, 0.1), Vector3(0, 2, -1.2), Color("#10203a"))
		var ads := Sponsors.for_club(Game.my_club().name)
		for row in 5:
			for col in 6:
				var kind_ := (row + col) % 3
				var alt := kind_ == 0
				var word := "AZ FUTURE STUDIO" if alt else "AZ FOOTBALL 2027"
				if kind_ == 2 and ads:
					word = ads[(row * 2 + col / 3) % ads.size()]
				label3(word, Vector3(-3.6 + col * 1.45, 0.6 + row * 0.55, -1.13), 0.0021, Color.WHITE if alt else Color("#35d07f"))
		speaker = person(accent, Color("#1b1f27"), Vector3(0, 0, -0.35), Vector3(0, 0, 1), true, Game.settings.look)
		box(Vector3(3.0, 0.85, 0.6), Vector3(0, 0.43, 0.3), accent.darkened(0.55))
		for i in 4:
			var x := -0.45 + i * 0.3
			box(Vector3(0.03, 0.3, 0.03), Vector3(x, 1.0, 0.4), Color("#111111"))
			box(Vector3(0.09, 0.11, 0.09), Vector3(x, 1.17, 0.38), [Color("#d62828"), Color("#111111"), Color("#1d4ed8"), Color("#111111")][i])
		for i in 7:
			var j := person(Color.from_hsv(randf(), 0.35, 0.45), Color("#20242c"), Vector3(-2.7 + i * 0.9, -0.45, 2.3 + (i % 2) * 0.4), Vector3(0, 0, -1), false)
			j.scale = Vector3.ONE * 0.9
		cam.position = Vector3(0.0, 1.85, 4.3)
		cam.look_at(Vector3(0, 0.55, 0))
		return
	if kind == "flash": # واقف قدام خلفية الرعاة والمايك قدامه
		box(Vector3(10, 4, 0.1), Vector3(0, 2, -1.2), Color("#10203a"))
		var ads := Sponsors.for_club(Game.my_club().name) if Game.career.has("role") else []
		for row in 6:
			for col in 6:
				var word := "AZ FUTURE STUDIO" if (row + col) % 2 == 0 else "AZ FOOTBALL 2027"
				if (row + col) % 3 == 2 and ads:
					word = ads[(row + col / 2) % ads.size()]
				label3(word, Vector3(-3.6 + col * 1.45, 0.4 + row * 0.45, -1.13), 0.0021, Color.WHITE if (row + col) % 2 == 0 else Color("#35d07f"))
		speaker = person(accent, Color("#f2f2f2"), Vector3(-0.3, 0, 0), Vector3(0.25, 0, 1), false, Game.settings.look, false)
		var asker := person(Color("#3a3f4d"), Color("#20242c"), Vector3(1.0, -0.05, 0.6), Vector3(-1, 0, -0.1), false)
		asker.scale = Vector3.ONE * 0.95
		box(Vector3(0.3, 0.05, 0.05), Vector3(0.22, 1.36, 0.42), Color("#111111"))
		box(Vector3(0.11, 0.11, 0.11), Vector3(0.05, 1.38, 0.42), Color("#d62828"))
		cam.position = Vector3(0.15, 1.5, 3.6)
		cam.look_at(Vector3(0.1, 1.05, 0))
		return
	# مكتب
	box(Vector3(12, 4, 0.1), Vector3(0, 2, -1.9), Color("#263349") if kind == "coach" else (Color("#14243f") if kind == "board" else Color("#402a2a")))
	box(Vector3(2.0, 1.1, 0.05), Vector3(-1.9, 2.0, -1.82), Color("#0e1726"))
	box(Vector3(1.9, 1.0, 0.05), Vector3(-1.9, 2.0, -1.8), Color("#2f7d43"))
	for i in 7:
		box(Vector3(0.09, 0.09, 0.02), Vector3(-2.6 + i * 0.23, 1.75 + absf(3 - i) * 0.14, -1.76), Color("#f4f4f4") if i % 2 == 0 else Color("#e63946"))
	for i in 3:
		box(Vector3(0.9, 0.05, 0.3), Vector3(1.9, 1.3 + i * 0.5, -1.72), Color("#6b4a32"))
		for k in 3:
			var cup := CylinderMesh.new()
			cup.top_radius = 0.09
			cup.bottom_radius = 0.03
			cup.height = 0.22
			var mi := MeshInstance3D.new()
			mi.mesh = cup
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("#e9b949")
			m.metallic = 0.8
			m.roughness = 0.3
			mi.material_override = m
			mi.position = Vector3(1.6 + k * 0.3, 1.44 + i * 0.5, -1.72)
			root.add_child(mi)
	label3("AZ FUTURE STUDIO", Vector3(0, 2.55, -1.82), 0.003, Color("#35d07f"))
	box(Vector3(1.0, 0.07, 1.5), Vector3(0, 0.78, 0), Color("#7a5232"))
	box(Vector3(0.85, 0.75, 1.3), Vector3(0, 0.38, 0), Color("#4d331f"))
	box(Vector3(0.3, 0.012, 0.4), Vector3(0.05, 0.825, 0.15), Color("#f5f5f0"))
	box(Vector3(0.05, 0.3, 0.45), Vector3(-0.2, 1.0, -0.45), Color("#15181e"))
	# اللي بيسأل على اليمين، وإنت على الشمال في مكتب رئيس النادي
	if kind == "board":
		var ads := Sponsors.for_club(Game.my_club().name)
		for i in ads.size():
			label3(ads[i], Vector3(1.9, 2.3 - i * 0.3, -1.6), 0.0024, Color.WHITE)
		speaker = person(Color("#111827"), Color("#111318"), Vector3(-0.95, 0, 0), Vector3(1, 0, 0.45), true, Game.settings.look)
		person(Color("#4b5563"), Color("#20242c"), Vector3(0.95, 0, 0.05), Vector3(-1, 0, 0.35))
	else:
		speaker = person(Color("#1f2937") if kind == "coach" else Color("#111827"), Color("#111318"), Vector3(-0.95, 0, 0), Vector3(1, 0, 0.45))
		var me_look: Dictionary = Game.settings.look if Game.career.get("role", "") == "player" else {}
		person(accent, Color("#f2f2f2"), Vector3(0.95, 0, 0.05), Vector3(-1, 0, 0.35), true, me_look, me_look.is_empty())
	cam.position = Vector3(0.15, 1.75, 3.5)
	cam.look_at(Vector3(0, 0.62, 0))

func say() -> void:
	talking = 2.5

func _process(delta: float) -> void:
	t += delta
	for p in people:
		p.idle(t + p.position.x * 3.0, p == speaker and talking > 0.0)
	talking -= delta
	if kind == "sign":
		Signing.pose(self)
	if walker:
		var gap := walk_to - walker.position if walk_to != Vector3.INF else Vector3.ZERO
		walker.vel = gap.normalized() * minf(1.7, gap.length() * 3.0) if gap.length() > 0.04 else Vector3.ZERO
		walker.position += walker.vel * delta
		walker.animate(delta)
	if kind == "leave" or kind == "welcome":
		Move.pose(self)
	if held and holder:
		held.position = held.position.lerp(holder.grip() + (Vector3(0, 0.02, 0.07) if kind == "sign" else Vector3(0, -0.02, 0.03)), 1.0 - exp(-delta * 14.0))
	if kind == "gala":
		talking = 1.0
		suspense -= delta
		for i in spots.size(): # الكشافات بتلف وقت التشويق
			var s := -1.0 if i == 0 else 1.0
			var sweep := sin(t * 5.0 + i * PI) * 1.8 if suspense > 0.0 else 0.0
			spots[i].look_at(Vector3(s * 0.25 + sweep, 0.7, 0))
	cam.position.x = lerpf(cam.position.x, sin(t * 0.25) * 0.2, delta)
