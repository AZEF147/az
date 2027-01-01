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

const SKY := """
shader_type sky;
uniform vec3 top : source_color;
uniform vec3 low : source_color;
uniform vec3 cloud : source_color;
uniform float cover = 0.4;
uniform float stars = 0.0;
uniform vec3 orb_dir = vec3(-0.4, 0.35, -0.85);
uniform vec3 orb : source_color;
uniform float orb_size = 0.03;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { float a = 0.5; float s = 0.0; for (int i = 0; i < 5; i++) { s += a * noise(p); p *= 2.1; a *= 0.5; } return s; }
void sky() {
	float h = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 col = mix(low, top, pow(h, 0.55));
	vec2 uv = EYEDIR.xz / (h + 0.12);
	float d = fbm(uv * 1.3 + 7.0);
	float c = smoothstep(1.0 - cover, 1.0 - cover + 0.3, d) * smoothstep(0.0, 0.12, h);
	if (stars > 0.0) {
		vec2 g = floor(uv * 90.0);
		float s = step(0.992, hash(g)) * (1.0 - smoothstep(0.1, 0.35, length(fract(uv * 90.0) - 0.5)));
		col += vec3(s * stars * (0.4 + hash(g + 3.0))) * smoothstep(0.03, 0.2, h);
	}
	float a = distance(EYEDIR, normalize(orb_dir));
	col += orb * (1.0 - smoothstep(orb_size * 0.85, orb_size, a)) + orb * 0.25 * pow(max(0.0, 1.0 - a * 2.2), 3.0);
	col = mix(col, cloud * (0.82 + 0.35 * fbm(uv * 4.0)), c);
	COLOR = col;
}
"""

## سما حقيقية: نهار بسحاب وشمس، ليل بنجوم وقمر، غيم مطر، وغروب (0..3 زي الجو)
static func sky(env: Environment, weather: int) -> void:
	var looks := [
		{"top": Color("#2f6fd0"), "low": Color("#93c2ee"), "cloud": Color("#ffffff"), "cover": 0.45, "stars": 0.0, "orb": Color("#fff3c4"), "orb_size": 0.035},
		{"top": Color("#02040b"), "low": Color("#14233f"), "cloud": Color("#1b2236"), "cover": 0.3, "stars": 1.0, "orb": Color("#dfe6f5"), "orb_size": 0.028},
		{"top": Color("#3c4656"), "low": Color("#7b8593"), "cloud": Color("#596273"), "cover": 0.95, "stars": 0.0, "orb": Color("#000000"), "orb_size": 0.01},
		{"top": Color("#33427a"), "low": Color("#ff9d5c"), "cloud": Color("#e87a78"), "cover": 0.45, "stars": 0.15, "orb": Color("#ffc46b"), "orb_size": 0.06}]
	var s := Shader.new()
	s.code = SKY
	var m := ShaderMaterial.new()
	m.shader = s
	var look: Dictionary = looks[clampi(weather, 0, 3)]
	for k in look:
		m.set_shader_parameter(k, look[k])
	if weather == 3:
		m.set_shader_parameter("orb_dir", Vector3(-0.5, 0.12, -0.85))
	var sk := Sky.new()
	sk.sky_material = m
	sk.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sk
	env.background_mode = Environment.BG_SKY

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

## آثار في الأرض: خطوات الجري وزحلقة العرقلة (حلقة بتتعاد، فمفيش تقل على الموبايل)
const MARK := """
shader_type spatial;
render_mode depth_draw_never, specular_disabled, shadows_disabled;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	vec2 d = (UV - 0.5) * 2.0;
	float edge = 1.0 - smoothstep(0.55, 1.0, length(d));
	float soil = fract(sin(dot(floor(UV * vec2(28.0, 9.0)), vec2(12.9, 78.2))) * 43758.5);
	ALBEDO = tint.rgb * (0.8 + 0.4 * soil);
	ALPHA = tint.a * edge * (0.7 + 0.3 * soil);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
"""
const MARKS := 700

static func marks(host: Node3D) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = MARKS
	for i in MARKS:
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat(MARK)
	mi.custom_aabb = AABB(Vector3(-60, -1, -40), Vector3(120, 2, 80))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("next", 0)
	host.add_child(mi)
	return mi

static func mark(mi: MultiMeshInstance3D, at: Vector3, way: Vector3, length: float, wide: float, colour: Color) -> void:
	var i: int = mi.get_meta("next")
	mi.set_meta("next", (i + 1) % MARKS)
	var b := Basis(Vector3.UP, atan2(-way.z, way.x)) * Basis.from_scale(Vector3(length, 1, wide))
	mi.multimesh.set_instance_transform(i, Transform3D(b, Vector3(at.x, 0.012 + (i % 7) * 0.0004, at.z)))
	mi.multimesh.set_instance_color(i, colour)

## رذاذ المطر وهو بيخبط في الأرض
static func splashes(host: Node3D, hw: float, hl: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = 420
	p.lifetime = 0.35
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(hl, 0.0, hw)
	p.gravity = Vector3.ZERO
	p.lifetime_randomness = 0.4
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.2))
	grow.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	var drop := TorusMesh.new() # حلقة بتوسع على النجيلة
	drop.inner_radius = 0.085
	drop.outer_radius = 0.1
	drop.rings = 10
	drop.ring_segments = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.9, 1.0, 0.45)
	m.vertex_color_use_as_albedo = true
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
