class_name MenuPlayers
extends SubViewportContainer
## تلات لاعيبة 3D بخلفية شفافة في القائمة

var shirt := Color("#2f6bff")
var people: Array[Footballer] = []
var t := 0.0

func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#aab4e8")
	env.ambient_light_energy = 0.65
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 25, 0)
	root.add_child(sun)
	for spec in [[Vector3(0, 0, 0.45), 10], [Vector3(-0.85, 0, -0.1), 7], [Vector3(0.85, 0, -0.1), 9]]:
		var p := Footballer.new()
		p.data = {"name": ""}
		p.hero = true
		p.lite = true
		p.build(shirt, Color("#f2f2f2") if shirt.get_luminance() < 0.6 else Color("#17181c"))
		p.number(spec[1], Color.WHITE if shirt.get_luminance() < 0.6 else Color.BLACK)
		p.position = spec[0]
		p.rotation.y = -PI / 2
		root.add_child(p)
		people.append(p)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.position = Vector3(0, 1.35, 4.6)
	root.add_child(cam)
	cam.look_at(Vector3(0, 1.0, 0))

func _process(delta: float) -> void:
	t += delta
	for i in people.size():
		people[i].idle(t + i * 1.7, false)
