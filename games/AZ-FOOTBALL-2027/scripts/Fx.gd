class_name Fx
extends RefCounted
## مؤثرات الملعب: أشعة الكشافات، فلاشات الموبايلات، انعكاس الأرض المبلولة، رذاذ المطر، وأعلام قماش بترفرف
## كلها شيدر خفيف علشان تشتغل على رسم الموبايل (gl_compatibility)

const BEAM := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float strength = 0.11;
varying float along;
void vertex() { along = UV.y * 2.0; }
void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0); // الحرف دايب
	float fall = mix(1.0, 0.4, along) * (1.0 - smoothstep(0.82, 1.0, along));
	float dust = 0.92 + 0.08 * sin(along * 40.0 - TIME * 2.0);
	ALBEDO = vec3(0.86, 0.91, 1.0);
	ALPHA = strength * edge * fall * dust;
}
"""

const FLASH := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float rate = 0.12;
varying float on;
void vertex() {
	float seed = fract(sin(float(INSTANCE_ID) * 78.233) * 43758.5453);
	float t = TIME * (0.25 + seed * 0.5) + seed * 37.0;
	float pick = fract(sin(floor(t) * 12.9898 + float(INSTANCE_ID)) * 43758.5453);
	float f = fract(t);
	on = step(1.0 - rate, pick) * (1.0 - smoothstep(0.0, 0.16, f)); // ومضة سريعة
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= 0.4 + on;
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float core = 1.0 - smoothstep(0.08, 0.2, d);
	float halo = pow(max(0.0, 1.0 - d), 2.0); // وهج حوالين الفلاش
	ALBEDO = vec3(0.92, 0.95, 1.0);
	ALPHA = on * clamp(core + halo * 0.6, 0.0, 1.0);
}
"""

const STREAK := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
void fragment() {
	float x = 1.0 - abs(UV.x - 0.5) * 2.0;
	float y = sin(UV.y * 3.14159);
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ripple = 0.75 + 0.25 * sin(w.z * 5.0 + sin(w.x * 2.3) * 2.0 + TIME * 3.0);
	ALBEDO = vec3(0.8, 0.88, 1.0);
	ALPHA = x * x * y * ripple * 0.16;
}
"""

const FLAG := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 colour : source_color;
uniform float phase = 0.0;
varying float fold;
void vertex() {
	float free = UV.x; // الطرف المربوط في العصاية ثابت
	float w = sin(UV.x * 7.0 - TIME * 6.0 + phase) + 0.4 * sin(UV.y * 5.0 + UV.x * 11.0 - TIME * 9.0 + phase);
	VERTEX.z += w * 0.16 * free * VERTEX.x;
	VERTEX.y -= free * free * 0.08;
	fold = w * free;
}
void fragment() {
	float band = step(0.36, UV.y) * (1.0 - step(0.64, UV.y)); // شريط في نص العلم
	vec3 stripe = dot(colour, vec3(0.33)) > 0.6 ? vec3(0.08, 0.09, 0.12) : vec3(0.93);
	ALBEDO = mix(colour, stripe, band) * (0.8 + 0.28 * fold);
}
"""

static func _mat(code: String) -> ShaderMaterial:
	var s := Shader.new()
	s.code = code
	var m := ShaderMaterial.new()
	m.shader = s
	return m

static func _put(host: Node3D, mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	return mi

## أشعة نازلة من كشافات السقف البعيد على الملعب
static func beams(host: Node3D, hw: float, hl: float, strength: float) -> void:
	var mat := _mat(BEAM)
	mat.set_shader_parameter("strength", strength)
	for i in 6:
		var from := Vector3(-hl + i * hl * 2.0 / 5.0, 24.0, -hw - 19.5)
		var to := Vector3(from.x * 0.6, 0.0, -hw * 0.35)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.7
		cone.bottom_radius = 7.0
		cone.height = from.distance_to(to)
		cone.radial_segments = 20
		cone.rings = 1
		cone.cap_top = false
		cone.cap_bottom = false
		var mi := _put(host, cone, mat, (from + to) / 2.0)
		var up := (from - to).normalized()
		mi.basis = Basis(Quaternion(Vector3.UP, up))

## فلاشات موبايلات الجمهور في المدرجات
static func flashes(host: Node3D, hw: float, hl: float, count: int) -> ShaderMaterial:
	var mat := _mat(FLASH)
	var q := QuadMesh.new()
	q.size = Vector2(1.3, 1.3)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = count
	for i in count:
		var tier := i % 2
		var row := randi() % (9 if tier == 0 else 6)
		var y := (1.9 + row * 0.7) if tier == 0 else (10.8 + row * 0.85)
		var back := (row * 1.1) if tier == 0 else (10.4 + row * 1.0)
		var at := Vector3(randf_range(-hl, hl), y, -(hw + 5.4 + back))
		if i % 5 == 0: # ورا المرميين
			at = Vector3((hl + 7.4 + back) * (1.0 if i % 2 else -1.0), y, randf_range(-hw, hw))
		mm.set_instance_transform(i, Transform3D(Basis(), at))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-90, 0, -70), Vector3(180, 40, 140))
	host.add_child(mi)
	return mat

## انعكاس الكشافات على النجيلة المبلولة
static func reflections(host: Node3D, hw: float, hl: float) -> void:
	var mat := _mat(STREAK)
	for i in 6:
		var p := PlaneMesh.new()
		p.size = Vector2(3.2, hw * 1.5)
		_put(host, p, mat, Vector3((-hl + i * hl * 2.0 / 5.0) * 0.85, 0.02, -hw * 0.2))

## رذاذ المطر وهو بيخبط في الأرض
static func splashes(host: Node3D, hw: float, hl: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = 260
	p.lifetime = 0.25
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(hl, 0.0, hw)
	p.direction = Vector3.UP
	p.spread = 55.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.6
	p.gravity = Vector3(0, -9.8, 0)
	var drop := BoxMesh.new()
	drop.size = Vector3(0.09, 0.03, 0.09)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.9, 1.0, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = m
	p.mesh = drop
	p.position = Vector3(0, 0.05, 0)
	p.visibility_aabb = AABB(Vector3(-60, -1, -40), Vector3(120, 4, 80))
	host.add_child(p)

## قماشة علم بترفرف، طرفها الشمال ثابت في العصاية
static func flag(host: Node3D, at: Vector3, size: Vector2, colour: Color, yaw := 0.0) -> void:
	var p := PlaneMesh.new()
	p.size = size
	p.orientation = PlaneMesh.FACE_Z
	p.subdivide_width = 10
	p.subdivide_depth = 4
	p.center_offset = Vector3(size.x / 2.0, 0, 0)
	var m := _mat(FLAG)
	m.set_shader_parameter("colour", colour)
	m.set_shader_parameter("phase", randf() * TAU)
	var mi := _put(host, p, m, at)
	mi.rotation.y = yaw

## أعلام الجمهور الكبيرة بألوان الفريقين ورا المرميين وفي المدرج البعيد
static func crowd_flags(host: Node3D, hw: float, hl: float, colours: Array) -> void:
	var pole := StandardMaterial3D.new()
	pole.albedo_color = Color("#c9ced6")
	var spots := []
	for i in 6:
		spots.append([Vector3(-hl + 8.0 + i * (hl * 2.0 - 16.0) / 5.0, 5.2 + (i % 2) * 1.2, -hw - 10.5 - (i % 2) * 2.0), 0.0])
	for s in [-1.0, 1.0]:
		for z in [-14.0, 2.0, 18.0]:
			spots.append([Vector3(s * (hl + 11.0), 4.6, z), -s * PI / 2.0])
	for i in spots.size():
		var at: Vector3 = spots[i][0]
		var stick := CylinderMesh.new()
		stick.top_radius = 0.05
		stick.bottom_radius = 0.05
		stick.height = 3.4
		stick.radial_segments = 5
		_put(host, stick, pole, at + Vector3(0, -0.9, 0))
		flag(host, at, Vector2(2.8, 1.6), colours[i % colours.size()], spots[i][1])
