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
	float stripe = step(0.5, fract((world.x + 52.5) / 15.0));
	float band = step(0.5, fract((world.z + 34.0) / 13.6));
	vec3 a = vec3(0.128, 0.318, 0.112);
	vec3 b = vec3(0.095, 0.256, 0.090);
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
	float t = TIME * (1.6 + seed * 2.2) + seed * 40.0;
	VERTEX.y += max(0.0, sin(t)) * (0.05 + excite * 0.35 * seed);
	tint = COLOR.rgb;
}
void fragment() { ALBEDO = pow(tint, vec3(2.2)); ROUGHNESS = 0.95; }
"""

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
	var torso := CapsuleMesh.new()
	torso.radius = 0.24
	torso.height = 0.72
	torso.radial_segments = 6
	torso.rings = 1
	var head := SphereMesh.new()
	head.radius = 0.15
	head.height = 0.32
	head.radial_segments = 6
	head.rings = 3
	var bodies := []
	var body_cols := []
	var heads := []
	var head_cols := []
	var skins := [Color("#eab98f"), Color("#d39a6c"), Color("#b57c52"), Color("#8a5a3b")]
	var shirts := [colors[0], colors[0], colors[1], Color("#d9d9d9"), Color("#2c3550"), Color("#7a5f4a")]
	var seat := func(pos: Vector3):
		if randf() < 0.07:
			return
		pos += Vector3(randf_range(-0.08, 0.08), randf_range(-0.05, 0.05), 0)
		bodies.append(Transform3D(Basis(), pos))
		body_cols.append(shirts[randi() % shirts.size()].darkened(randf() * 0.3))
		heads.append(Transform3D(Basis(), pos + Vector3(0, 0.5, 0)))
		head_cols.append(skins[randi() % skins.size()].darkened(randf() * 0.25))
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
	_multi(host, torso, mat, bodies, body_cols)
	_multi(host, head, mat, heads, head_cols)
	# سور وسقف ورا المدرج الرئيسي
	box.call(Vector3(122, 4.0, 0.6), Vector3(0, 9.0, -hw - 17.6), Color("#1b2233"))
	box.call(Vector3(122, 0.4, 7.0), Vector3(0, 11.6, -hw - 15.0), Color("#262f45"))
	box.call(Vector3(122, 0.25, 0.3), Vector3(0, 11.4, -hw - 11.5), Color("#c8ff2e"))
	for i in 9:
		box.call(Vector3(0.35, 11.5, 0.35), Vector3(-60 + i * 15.0, 5.7, -hw - 17.2), Color("#323c55"))
	return mat
