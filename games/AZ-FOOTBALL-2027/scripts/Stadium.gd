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
	vec3 a = vec3(0.180, 0.385, 0.085);
	vec3 b = vec3(0.115, 0.285, 0.062);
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

## أنبوبة مضلعة بين دايرتين (للجسم والدراع والراس)
static func _tube(st: SurfaceTool, rings: Array, sides: int, part: int, arm := false) -> void:
	for i in rings.size() - 1:
		var a: Array = rings[i] # [المركز، نص القطر x، نص القطر z]
		var b: Array = rings[i + 1]
		for k in sides:
			var u := TAU * k / sides
			var v := TAU * (k + 1) / sides
			var q := [[a, u], [b, u], [b, v], [a, u], [b, v], [a, v]]
			for c in q:
				var r: Array = c[0]
				var dir := Vector3(cos(c[1]), 0, sin(c[1]))
				st.set_normal(dir)
				st.set_uv(Vector2(part, 1.0 if arm else 0.0))
				st.add_vertex(r[0] + Vector3(dir.x * r[1], 0, dir.z * r[2]))

## متفرج قاعد: فخاد وصدر وكتاف ورقبة وراس مدور وشعر ودراعين. near = تفاصيل أكتر للصفوف القريبة
static func _person(near: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if not near: # البعيد: شكل خفيف (حوالي 60 مضلع) عشان الموبايل ميهنجش
		var h := func(v: float) -> Vector3: return Vector3(0, v, 0)
		_tube(st, [[h.call(-0.2), 0.16, 0.13], [h.call(0.2), 0.21, 0.13], [h.call(0.34), 0.08, 0.07]], 4, 0)
		_tube(st, [[h.call(0.36), 0.05, 0.05], [h.call(0.47), 0.11, 0.115], [h.call(0.57), 0.1, 0.11]], 4, 1)
		_tube(st, [[h.call(0.56), 0.11, 0.12], [h.call(0.66), 0.02, 0.02]], 4, 2)
		for s in [-1.0, 1.0]:
			_tube(st, [[Vector3(s * 0.26, -0.08, 0.08), 0.045, 0.045], [Vector3(s * 0.23, 0.3, 0.0), 0.06, 0.065]], 4, 0, true)
		return st.commit()
	var n := 7 if near else 5
	var y := func(h: float) -> Vector3: return Vector3(0, h, 0)
	for x in [-0.09, 0.09]: # فخاد وسيقان
		_tube(st, [[Vector3(x, -0.17, 0.0), 0.085, 0.09], [Vector3(x, -0.19, 0.26), 0.065, 0.075]], 4, 3)
		if near:
			_tube(st, [[Vector3(x, -0.52, 0.27), 0.045, 0.05], [Vector3(x, -0.19, 0.26), 0.065, 0.07]], 4, 3)
	_tube(st, [[y.call(-0.2), 0.15, 0.12], [y.call(0.0), 0.14, 0.1], [y.call(0.2), 0.21, 0.13], [y.call(0.3), 0.22, 0.11], [y.call(0.34), 0.07, 0.06]], n, 0)
	_tube(st, [[y.call(0.33), 0.055, 0.055], [y.call(0.4), 0.055, 0.055]], 4, 1)
	_tube(st, [[y.call(0.39), 0.02, 0.02], [y.call(0.43), 0.085, 0.09], [y.call(0.5), 0.11, 0.115], [y.call(0.58), 0.1, 0.11]], n, 1)
	_tube(st, [[y.call(0.57), 0.108, 0.116], [y.call(0.63), 0.085, 0.095], [y.call(0.66), 0.005, 0.005]], n, 2)
	for s in [-1.0, 1.0]:
		_tube(st, [[Vector3(s * 0.27, 0.05, 0.03), 0.048, 0.05], [Vector3(s * 0.23, 0.3, 0.0), 0.062, 0.065]], 4, 0, true)
		_tube(st, [[Vector3(s * 0.25, -0.13, 0.13), 0.03, 0.032], [Vector3(s * 0.27, 0.05, 0.03), 0.042, 0.042]], 4, 1, true)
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
## استاد بدورين ومدرجات في الأركان، كراسي بلون النادي، سلالم، وسقف على جمالونات
static func crowd(host: Node3D, colors: Array, hw: float, hl: float, box: Callable, ads: Array = []) -> ShaderMaterial:
	var mat := _shader(CROWD)
	var bodies := [[], []] # قريب / بعيد
	var tints := [[], []]
	var chairs := []
	var chair_cols := []
	var home: Color = colors[0]
	var second: Color = colors[1]
	var shirts := [home, home, home, home.lightened(0.25), second, Color("#e8e8e8"), Color("#2c3550"), Color("#20232b"), Color("#8a2f2f"), Color("#c9a227")]
	var q := int(Game.settings.quality)
	var empty: float = [0.65, 0.45, 0.12][q]
	# صف كراسي: نقطة البداية، اتجاه الصف، طوله، واتجاه الوش
	var line := func(from: Vector3, along: Vector3, length: float, face: float, row: int, tier: int):
		var turn := Basis(Vector3.UP, face)
		var count := int(length / 0.66)
		for i in count:
			if i % 16 == 0 or i % 16 == 15: # سلالم
				continue
			var pos := from + along * (i * 0.66)
			var block := (i / 16) % 2 == 0
			chairs.append(Transform3D(turn, pos + Vector3(0, -0.08, 0) - turn.z * 0.2))
			chair_cols.append((home if (block != (tier == 1)) else home.darkened(0.45)).lerp(Color("#aab4c8"), 0.12))
			if randf() < empty:
				continue
			var lod := 0 if tier == 0 and row < 3 and q > 1 else 1
			var size := Vector3.ONE * randf_range(0.93, 1.1)
			bodies[lod].append(Transform3D(Basis(Vector3.UP, face + randf_range(-0.3, 0.3)).scaled(size), pos + Vector3(randf_range(-0.06, 0.06), 0.08, 0)))
			tints[lod].append(shirts[randi() % shirts.size()].darkened(randf() * 0.25))
	for tier in (3 if q > 0 else 2):
		var rows: int = [9, 6, 5][tier]
		for row in rows:
			var y: float = (0.8 + row * 0.7) if tier == 0 else ((9.6 + row * 0.85) if tier == 1 else (16.6 + row * 1.0))
			var back: float = (row * 1.1) if tier == 0 else ((10.4 + row * 1.0) if tier == 1 else (17.0 + row * 1.0))
			var step := Color("#3d465c") if row % 2 == 0 else Color("#48526b")
			var far := hw + 6.0 + back
			var side := hl + 8.0 + back
			var thick := 0.7 if tier == 0 else 0.85
			box.call(Vector3(hl * 2 + 4, thick, 1.1), Vector3(0, y - 0.75, -far), step)
			line.call(Vector3(-hl - 1.5, y, -far), Vector3.RIGHT, hl * 2 + 3, 0.0, row, tier)
			for s in [-1.0, 1.0]:
				box.call(Vector3(1.1, thick, hw * 2), Vector3(s * side, y - 0.75, 0), step)
				line.call(Vector3(s * side, y, -hw + 1.0), Vector3.BACK, hw * 2 - 2.0, -s * PI / 2, row, tier)
				# الركن: قطعة مايلة بتوصل المدرج الخلفي بالجانبي
				var p0 := Vector3(s * (hl + 2.0), y, -far)
				var p1 := Vector3(s * side, y, -hw)
				var span := p0.distance_to(p1)
				var dir: Vector3 = (p1 - p0) / span
				var face: float = -s * PI / 4
				var step_box := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(span + 0.8, thick, 1.2)
				step_box.mesh = bm
				var paint := StandardMaterial3D.new()
				paint.albedo_color = step
				paint.roughness = 0.95
				step_box.material_override = paint
				step_box.position = (p0 + p1) * 0.5 + Vector3(0, -0.75, 0)
				step_box.rotation.y = s * PI / 4
				host.add_child(step_box)
				line.call(p0 + dir * 0.6, dir, span - 1.2, face, row, tier)
	_multi(host, _person(true), mat, bodies[0], tints[0])
	_multi(host, _person(false), mat, bodies[1], tints[1])
	var seat_mesh := BoxMesh.new()
	seat_mesh.size = Vector3(0.5, 0.46, 0.09)
	var plastic := StandardMaterial3D.new()
	plastic.vertex_color_use_as_albedo = true
	plastic.roughness = 0.6
	_multi(host, seat_mesh, plastic, chairs, chair_cols)
	# واجهة الدور التاني: شريط إعلاني منور
	var front := -hw - 16.0
	box.call(Vector3(hl * 2 + 8, 1.9, 0.5), Vector3(0, 7.7, front), Color("#10182e"))
	box.call(Vector3(hl * 2 + 8, 0.18, 0.56), Vector3(0, 8.7, front), Color("#2ff0a8"))
	for x in [-36.0, 0.0, 36.0]:
		var sign := Label3D.new()
		sign.text = "AZ FOOTBALL 2027  •  Az future studio"
		if x != 0.0 and ads: # الرعاة على الجانبين واسم اللعبة والشركة في النص
			sign.text = "  •  ".join(ads.slice(0, 2) if x < 0.0 else ads.slice(-2))
		sign.font_size = 96
		sign.pixel_size = 0.011
		sign.modulate = Color.WHITE
		sign.position = Vector3(x, 7.7, front + 0.3)
		host.add_child(sign)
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
	# سور وسقف على جمالونات ورا المدرج
	var wall := -hw - 29.0
	box.call(Vector3(hl * 2 + 30, 25.0, 0.6), Vector3(0, 12.5, wall - 0.6), Color("#161d30"))
	box.call(Vector3(hl * 2 + 26, 0.45, 9.0), Vector3(0, 24.6, wall + 4.0), Color("#c9d2e4"))
	box.call(Vector3(hl * 2 + 26, 0.3, 0.3), Vector3(0, 24.3, wall + 8.5), Color("#c8ff2e"))
	for i in 13:
		var x := -hl - 9.0 + i * (hl * 2 + 18.0) / 12.0
		box.call(Vector3(0.3, 8.4, 0.3), Vector3(x, 20.4, wall), Color("#8994ad"))
		box.call(Vector3(0.22, 0.22, 8.6), Vector3(x, 25.0, wall + 4.0), Color("#8994ad"))
		box.call(Vector3(0.9, 0.35, 0.5), Vector3(x, 24.2, wall + 8.2), Color("#fffbe6"))
	return mat
