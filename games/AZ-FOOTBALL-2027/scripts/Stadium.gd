class_name Stadium
extends RefCounted
## نجيلة مخططة، جمهور بيتحرك، سقف وأبراج نور

const NUMBERS := [1, 2, 4, 5, 3, 7, 8, 6, 11, 9, 10]

const GRASS := """
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wet = 0.0;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float stripe = smoothstep(0.47, 0.53, abs(fract((world.x + 52.5) / 11.0) - 0.5) * 2.0); // شرايط قص كل 5.5 متر
	float band = step(0.5, fract((world.z + 34.0) / 13.6));
	vec3 a = vec3(0.190, 0.355, 0.095);
	vec3 b = vec3(0.128, 0.268, 0.072);
	vec3 col = mix(a, b, stripe) * (0.93 + 0.13 * band);
	col *= 1.07 - 0.16 * smoothstep(15.0, 62.0, length(world.xz * vec2(0.9, 1.25))); // النور متركز في النص
	float fine = texture(grain, world.xz * 0.23).r;
	float wide = texture(grain, world.xz * 0.019).r;
	col *= 0.80 + 0.32 * fine;
	// عشب رفيع: خيوط ممدودة في اتجاه القص، بتختفي من بعيد
	float near = 1.0 - smoothstep(25.0, 70.0, length(VERTEX));
	float blade = texture(grain, vec2(world.x * 3.1, world.z * 0.6)).r;
	float tuft = texture(grain, world.zx * vec2(1.7, 0.9) + 0.37).r;
	col *= 1.0 + near * ((blade - 0.5) * 0.7 + (tuft - 0.5) * 0.45);
	float speck = texture(grain, world.xz * 4.7).r;
	col *= 1.0 + near * (speck - 0.5) * 0.3;
	col = mix(col, col * vec3(1.18, 1.08, 0.75), smoothstep(0.58, 0.85, wide) * 0.45);
	// نجيلة متاكلة قدام المرمى ونص الملعب
	float goal = 1.0 - smoothstep(1.5, 8.0, length(vec2((abs(world.x) - 50.5) * 1.3, world.z * 0.8)));
	float mid = 1.0 - smoothstep(0.5, 4.5, length(world.xz));
	float worn = clamp(goal + mid * 0.6, 0.0, 1.0) * smoothstep(0.35, 0.75, fine * 0.5 + blade * 0.5);
	col = mix(col, vec3(0.23, 0.19, 0.09), worn * 0.55);
	if (abs(world.x) > 53.5 || abs(world.z) > 35.0) col *= 0.82;
	ALBEDO = col * (1.0 - 0.18 * wet);
	ROUGHNESS = 1.0 - 0.45 * wet;
	NORMAL_MAP = vec3(0.5 + (blade - 0.5) * near * 0.9, 0.5 + (tuft - 0.5) * near * 0.9, 1.0);
}
"""

const CROWD := """
shader_type spatial;
render_mode specular_disabled;
uniform float excite = 0.0;
varying vec3 tint;
void vertex() {
	float seed = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
	float other = fract(seed * 91.7);
	float t = TIME * (1.6 + seed * 2.2) + seed * 40.0;
	// UV.x: نوع الجزء (0 تيشيرت، 1 جلد، 2 شعر، 3 بنطلون) و UV.y = 1 للدراع
	if (UV.y > 0.5) { // الأدرع بتترفع وقت الحماس
		float up = max(excite * step(0.25, other), step(0.93, other)) * (0.8 + 0.2 * sin(t * 3.0));
		float a = up * 2.7;
		vec2 p = vec2(VERTEX.y - 0.30, VERTEX.z);
		VERTEX.y = 0.30 + p.x * cos(a) - p.y * sin(a);
		VERTEX.z = p.x * sin(a) + p.y * cos(a);
	}
	VERTEX.y += max(0.0, sin(t)) * (0.03 + excite * 0.3 * seed);
	VERTEX.x += sin(t * 0.37) * 0.035;
	vec3 skin = mix(vec3(0.91, 0.70, 0.55), vec3(0.42, 0.26, 0.17), other * other);
	vec3 hair = mix(vec3(0.05, 0.035, 0.03), vec3(0.45, 0.30, 0.13), step(0.8, fract(seed * 7.3)));
	if (UV.x < 0.5) tint = COLOR.rgb;
	else if (UV.x < 1.5) tint = skin;
	else if (UV.x < 2.5) tint = hair;
	else tint = vec3(0.12, 0.14, 0.2);
}
void fragment() { ALBEDO = pow(tint, vec3(2.2)); ROUGHNESS = 0.95; }
"""

## صندوق مسلوب (أعرض من فوق أو تحت) لبناء المتفرج
static func _part(st: SurfaceTool, c: Vector3, bottom: Vector2, top: Vector2, h: float, part: int, arm := false) -> void:
	var p := []
	for y in [-0.5, 0.5]:
		var w: Vector2 = bottom if y < 0 else top
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append(c + Vector3(q.x * w.x * 0.5, y * h, q.y * w.y * 0.5))
	for f in [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7], [3, 2, 1, 0]]:
		var n: Vector3 = (p[f[2]] - p[f[0]]).cross(p[f[1]] - p[f[0]]).normalized()
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_uv(Vector2(part, 1.0 if arm else 0.0))
			st.add_vertex(p[f[k]])

## متفرج قاعد: رجلين وصدر ورقبة وراس وشعر ودراعين
static func _person() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_part(st, Vector3(0, -0.24, 0.1), Vector2(0.34, 0.3), Vector2(0.34, 0.34), 0.2, 3)
	_part(st, Vector3(0, 0.08, 0), Vector2(0.3, 0.22), Vector2(0.46, 0.24), 0.48, 0)
	_part(st, Vector3(0, 0.36, 0), Vector2(0.1, 0.1), Vector2(0.1, 0.1), 0.1, 1)
	_part(st, Vector3(0, 0.49, 0), Vector2(0.16, 0.17), Vector2(0.22, 0.23), 0.2, 1)
	_part(st, Vector3(0, 0.615, -0.02), Vector2(0.24, 0.24), Vector2(0.15, 0.16), 0.08, 2)
	for x in [-0.28, 0.28]:
		_part(st, Vector3(x, 0.16, 0.02), Vector2(0.09, 0.1), Vector2(0.12, 0.13), 0.3, 0, true)
		_part(st, Vector3(x, -0.08, 0.06), Vector2(0.07, 0.07), Vector2(0.09, 0.09), 0.2, 1, true)
	return st.commit()

static func _shader(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

static func grass(host: Node3D, wet: bool) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(132, 92)
	var m := _shader(GRASS)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.09
	noise.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.generate_mipmaps = true
	m.set_shader_parameter("grain", tex)
	m.set_shader_parameter("wet", 1.0 if wet else 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = m
	mi.position.y = -0.004
	host.add_child(mi)

static func _multi(host: Node3D, mesh: Mesh, mat: Material, xf: Array, cols: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cols[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)

## يرجّع خامة الجمهور عشان يتحمس وقت الأهداف
static func crowd(host: Node3D, colors: Array, hw: float, hl: float, box: Callable) -> ShaderMaterial:
	var mat := _shader(CROWD)
	var bodies := []
	var body_cols := []
	var shirts := [colors[0], colors[0], colors[1], Color("#d9d9d9"), Color("#2c3550"), Color("#7a5f4a")]
	var seat := func(pos: Vector3):
		if randf() < 0.07:
			return
		pos += Vector3(randf_range(-0.08, 0.08), randf_range(-0.05, 0.05), 0)
		# كل واحد وشه للملعب وحجمه مختلف شوية
		var face := 0.0
		if pos.x > hl + 6.0:
			face = -PI / 2
		elif pos.x < -hl - 6.0:
			face = PI / 2
		bodies.append(Transform3D(Basis(Vector3.UP, face + randf_range(-0.25, 0.25)).scaled(Vector3.ONE * randf_range(0.94, 1.12)), pos + Vector3(0, 0.05, 0)))
		body_cols.append(shirts[randi() % shirts.size()].darkened(randf() * 0.3))
	for row in 10:
		var y := 0.8 + row * 0.75
		var back := row * 1.1
		var step := Color("#3d465c") if row % 2 == 0 else Color("#48526b")
		box.call(Vector3(120, 0.8, 1.1), Vector3(0, y - 0.8, -hw - 6 - back), step)
		for i in 150:
			if i % 25 != 0: # سلالم
				seat.call(Vector3(-58 + i * 0.78, y, -hw - 6 - back))
		for s in [-1.0, 1.0]:
			box.call(Vector3(1.1, 0.8, 70), Vector3(s * (hl + 8 + back), y - 0.8, 0), step)
			for i in 88:
				if i % 22 != 0:
					seat.call(Vector3(s * (hl + 8 + back), y, -34 + i * 0.78))
	_multi(host, _person(), mat, bodies, body_cols)
	# سور أمان وأبراج النور في الأركان
	box.call(Vector3(122, 0.08, 0.08), Vector3(0, 1.15, -hw - 5.2), Color("#aab4c8"))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var at := Vector3(x * (hl + 17.0), 0, z * (hw + 15.0))
			box.call(Vector3(0.7, 24.0, 0.7), at + Vector3(0, 12, 0), Color("#4a5470"))
			var panel := MeshInstance3D.new()
			var quad := BoxMesh.new()
			quad.size = Vector3(5.0, 2.6, 0.4)
			panel.mesh = quad
			var lamp := StandardMaterial3D.new()
			lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			lamp.albedo_color = Color("#fff8d8")
			panel.material_override = lamp
			panel.position = at + Vector3(0, 24.5, 0)
			panel.rotation.y = atan2(-at.x, -at.z)
			host.add_child(panel)
	# سور وسقف ورا المدرج الرئيسي
	box.call(Vector3(122, 4.0, 0.6), Vector3(0, 9.0, -hw - 17.6), Color("#1b2233"))
	box.call(Vector3(122, 0.4, 7.0), Vector3(0, 11.6, -hw - 15.0), Color("#262f45"))
	box.call(Vector3(122, 0.25, 0.3), Vector3(0, 11.4, -hw - 11.5), Color("#c8ff2e"))
	for i in 9:
		box.call(Vector3(0.35, 11.5, 0.35), Vector3(-60 + i * 15.0, 5.7, -hw - 17.2), Color("#323c55"))
	return mat
