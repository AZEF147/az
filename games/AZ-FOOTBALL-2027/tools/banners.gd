extends SceneTree
## يصوّر صور الأحداث من جوه اللعبة: xvfb-run godot --path . -s tools/banners.gd
const SHOTS := [
	["ev_week", ["Real Madrid", "Barcelona"], "run", Vector3(5.5, 1.5, 6.5), Vector3(0, 1.0, 0)],
	["ev_cup", ["Liverpool", "Liverpool"], "cheer", Vector3(0, 1.3, 7.0), Vector3(0, 1.1, 0)],
	["ev_comeback", ["Arsenal", "Juventus"], "kick", Vector3(-3.5, 0.6, 5.0), Vector3(0.3, 1.0, 0)],
	["ev_derby", ["Al Ahly", "Zamalek"], "face", Vector3(0, 1.5, 6.0), Vector3(0, 1.2, 0)]]
var f := 0
var i := 0
var world: Node3D
var ps := []

func _box(size: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	world.add_child(mi)
	return mi

func _build() -> void:
	var F = load("res://scripts/Footballer.gd")
	var C = load("res://scripts/Colors.gd")
	var S = load("res://scripts/Stadium.gd")
	var shot: Array = SHOTS[i]
	seed(11 + i)
	world = Node3D.new()
	root.add_child(world)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#0a1030")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#aab4e8")
	e.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = e
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 30, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	S.grass(world, false)
	S.crowd(world, [Color(C.find(shot[1][0])[0]), Color(C.find(shot[1][1])[0])], 6.0, 30.0, _box)
	ps = []
	for k in 4:
		var side := k % 2
		var kit: Array = C.find(shot[1][side])
		var p = F.new()
		p.data = {"name": ["a", "c", "b", "d"][k]}
		p.build(Color(kit[0]), C.shorts_for(shot[1][side], Color(kit[0])), false, Color(kit[1]), kit[2])
		world.add_child(p)
		var at := Vector3([-1.1, 1.1, -3.0, 3.0][k], 0, [0.0, 0.0, -1.6, -1.6][k])
		p.position = at
		p.home = at
		p.facing = Vector3(1 - 2 * side, 0, 0.7).normalized() if shot[2] == "face" else Vector3(0.35 if side == 0 else -0.35, 0, 1).normalized()
		if shot[2] == "run":
			p.vel = Vector3(1.2 if side == 0 else -1.2, 0, 4.5)
			p.facing = p.vel.normalized()
		ps.append(p)
	var ball := _box(Vector3.ONE * 0.01, Vector3.ZERO, Color.WHITE)
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	ball.mesh = sm
	ball.position = Vector3(0, 0.16, 0.7)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.fov = 34
	cam.position = shot[3]
	cam.look_at(shot[4])
	cam.current = true

func _process(_d: float) -> bool:
	if f == 0:
		_build()
	f += 1
	for k in ps.size():
		var p = ps[k]
		var keep: Vector3 = p.position
		if SHOTS[i][2] == "cheer":
			p.cheer = 0.2
		if SHOTS[i][2] == "kick" and f == 30 and k == 0:
			p.kick()
		p.animate(1.0 / 60.0)
		p._process(1.0 / 60.0)
		p.position = keep
	if f == 38:
		var img := root.get_texture().get_image()
		img.resize(960, 400, Image.INTERPOLATE_LANCZOS)
		img.save_png("res://art/%s.png" % SHOTS[i][0])
		world.queue_free()
		f = 0
		i += 1
	return i >= SHOTS.size()
