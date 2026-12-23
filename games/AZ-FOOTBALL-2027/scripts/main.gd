extends Node3D

const FIELD_LENGTH := 36.0
const FIELD_WIDTH := 22.0
const PLAYER_SPEED := 7.0

var player: CharacterBody3D
var ball: RigidBody3D
var camera: Camera3D
var score_home := 0
var score_away := 0
var hud_label: Label
var message_label: Label
var touch_actions := {}

func _setup_input_actions() -> void:
	var key_map := {
		"move_left": KEY_A,
		"move_right": KEY_D,
		"move_forward": KEY_W,
		"move_back": KEY_S,
		"kick": KEY_SPACE
	}
	for action in key_map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var event := InputEventKey.new()
		event.physical_keycode = key_map[action]
		InputMap.action_add_event(action, event)

func _ready() -> void:
	_setup_input_actions()
	_build_world()
	_build_pitch()
	_build_goals()
	_build_players()
	_build_ball()
	_build_camera()
	_build_hud()

func _build_world() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#101b2a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b8c9df")
	env.ambient_light_energy = 0.7
	environment.environment = env
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

func _make_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	return mesh_instance

func _build_pitch() -> void:
	_make_box(self, Vector3(0, -0.25, 0), Vector3(FIELD_LENGTH, 0.5, FIELD_WIDTH), Color("#247a45"))
	for i in range(8):
		var stripe_color := Color("#2a854b") if i % 2 == 0 else Color("#247a45")
		_make_box(self, Vector3(-FIELD_LENGTH / 2.0 + (i + 0.5) * FIELD_LENGTH / 8.0, 0.012, 0), Vector3(FIELD_LENGTH / 8.0, 0.025, FIELD_WIDTH), stripe_color)
	var white := Color("#f3f4e8")
	_make_box(self, Vector3(0, 0.035, -FIELD_WIDTH / 2.0), Vector3(FIELD_LENGTH, 0.045, 0.12), white)
	_make_box(self, Vector3(0, 0.035, FIELD_WIDTH / 2.0), Vector3(FIELD_LENGTH, 0.045, 0.12), white)
	_make_box(self, Vector3(-FIELD_LENGTH / 2.0, 0.035, 0), Vector3(0.12, 0.045, FIELD_WIDTH), white)
	_make_box(self, Vector3(FIELD_LENGTH / 2.0, 0.035, 0), Vector3(0.12, 0.045, FIELD_WIDTH), white)
	_make_box(self, Vector3(0, 0.035, 0), Vector3(0.10, 0.045, FIELD_WIDTH), white)
	var circle := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 3.45
	ring.outer_radius = 3.55
	circle.mesh = ring
	circle.position.y = 0.06
	circle.rotation_degrees.x = 90
	circle.material_override = _material(white)
	add_child(circle)
	_make_box(self, Vector3(-FIELD_LENGTH / 2.0 + 3.0, 0.04, 0), Vector3(6, 0.05, 12), white)
	_make_box(self, Vector3(FIELD_LENGTH / 2.0 - 3.0, 0.04, 0), Vector3(6, 0.05, 12), white)

func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	return mat

func _build_goals() -> void:
	for side: float in [-1.0, 1.0]:
		var x: float = side * (FIELD_LENGTH / 2.0 + 0.65)
		var white := Color("#ffffff")
		_make_box(self, Vector3(x, 1.1, -3.2), Vector3(0.18, 2.2, 0.18), white)
		_make_box(self, Vector3(x, 1.1, 3.2), Vector3(0.18, 2.2, 0.18), white)
		_make_box(self, Vector3(x, 2.2, 0), Vector3(0.18, 0.18, 6.4), white)

func _build_players() -> void:
	player = CharacterBody3D.new()
	player.name = "AZ_Player"
	add_child(player)
	player.position = Vector3(-5, 0.9, 0)
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.48
	capsule.height = 1.8
	var body := MeshInstance3D.new()
	body.mesh = capsule
	body.material_override = _material(Color("#e9f1ff"))
	player.add_child(body)
	var shirt := MeshInstance3D.new()
	var shirt_mesh := SphereMesh.new()
	shirt_mesh.radius = 0.49
	shirt_mesh.height = 0.8
	shirt.mesh = shirt_mesh
	shirt.position.y = 0.15
	shirt.material_override = _material(Color("#1267d5"))
	player.add_child(shirt)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.48
	shape.height = 1.8
	collision.shape = shape
	player.add_child(collision)
	for i in range(5):
		var rival := MeshInstance3D.new()
		rival.mesh = capsule
		rival.position = Vector3(7.0 + float(i % 2) * 4.0, 0.9, -7.0 + float(i) * 3.4)
		rival.material_override = _material(Color("#d94343"))
		add_child(rival)

func _build_ball() -> void:
	ball = RigidBody3D.new()
	ball.name = "Football"
	ball.position = Vector3(-2.5, 0.45, 0)
	ball.mass = 0.45
	ball.linear_damp = 0.7
	ball.angular_damp = 0.5
	add_child(ball)
	var sphere := SphereMesh.new()
	sphere.radius = 0.38
	sphere.height = 0.76
	var visual := MeshInstance3D.new()
	visual.mesh = sphere
	visual.material_override = _material(Color("#fafafa"))
	ball.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.38
	collision.shape = shape
	ball.add_child(collision)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0, 27, 22)
	camera.rotation_degrees = Vector3(-48, 0, 0)
	camera.current = true
	add_child(camera)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.025, 0.055, 0.10, 0.88)
	panel.position = Vector2(0, 0)
	panel.size = Vector2(1280, 78)
	layer.add_child(panel)
	hud_label = Label.new()
	hud_label.text = "AZ FOOTBALL 2027     |     AZ FUTURE STUDIO     |     0 - 0"
	hud_label.position = Vector2(30, 18)
	hud_label.add_theme_font_size_override("font_size", 27)
	hud_label.add_theme_color_override("font_color", Color("#ffffff"))
	panel.add_child(hud_label)
	message_label = Label.new()
	message_label.text = "نسخة تجريبية ثلاثية الأبعاد"
	message_label.position = Vector2(30, 88)
	message_label.add_theme_font_size_override("font_size", 20)
	message_label.add_theme_color_override("font_color", Color("#ffffff"))
	layer.add_child(message_label)
	_add_touch_button(layer, "◀", Vector2(48, 560), "move_left")
	_add_touch_button(layer, "▶", Vector2(170, 560), "move_right")
	_add_touch_button(layer, "▲", Vector2(1090, 560), "move_forward")
	_add_touch_button(layer, "▼", Vector2(1090, 650), "move_back")
	_add_touch_button(layer, "تسديد", Vector2(970, 610), "kick")

func _add_touch_button(layer: CanvasLayer, caption: String, pos: Vector2, action: String) -> void:
	var button := Button.new()
	button.text = caption
	button.position = pos
	button.size = Vector2(92, 76)
	button.add_theme_font_size_override("font_size", 23)
	layer.add_child(button)
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))

func _physics_process(delta: float) -> void:
	if player == null:
		return
	var input_vector := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	var direction := Vector3(input_vector.x, 0, input_vector.y).normalized()
	player.velocity.x = direction.x * PLAYER_SPEED
	player.velocity.z = direction.z * PLAYER_SPEED
	player.velocity.y = 0
	player.move_and_slide()
	if direction.length() > 0.1:
		player.rotation.y = atan2(-direction.x, -direction.z)
		if player.global_position.distance_to(ball.global_position) < 1.65 and Input.is_action_just_pressed("kick"):
			var kick_direction := (Vector3(-1, 0.12, 0) if player.global_position.x > 0 else Vector3(1, 0.12, 0))
			ball.apply_central_impulse(kick_direction.normalized() * 11.0 + direction * 3.0)
	elif Input.is_action_just_pressed("kick") and player.global_position.distance_to(ball.global_position) < 1.8:
		ball.apply_central_impulse(Vector3(12, 2, 0))
	camera.position = camera.position.lerp(player.global_position + Vector3(0, 27, 22), delta * 2.0)
	camera.look_at(player.global_position + Vector3(0, 0, -1), Vector3.UP)
	if ball.global_position.x > FIELD_LENGTH / 2.0 + 1.2:
		score_away += 1
		_reset_ball()
	elif ball.global_position.x < -FIELD_LENGTH / 2.0 - 1.2:
		score_home += 1
		_reset_ball()
	hud_label.text = "AZ FOOTBALL 2027     |     النتيجة %d - %d" % [score_home, score_away]

func _reset_ball() -> void:
	ball.global_position = Vector3(0, 0.5, 0)
	ball.linear_velocity = Vector3.ZERO
	ball.angular_velocity = Vector3.ZERO
	message_label.text = "جوووول! استمر في اللعب"
