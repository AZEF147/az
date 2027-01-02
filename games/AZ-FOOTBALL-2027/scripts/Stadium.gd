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
	vec3 a = vec3(0.232, 0.446, 0.115);
	vec3 b = vec3(0.170, 0.352, 0.086);
	vec3 col = mix(a, b, stripe) * (0.97 + 0.05 * band); // خطوط قص طولية زي ملاعب التلفزيون
	col *= 1.07 - 0.13 * smoothstep(20.0, 64.0, length(world.xz * vec2(0.9, 1.25))); // النور متركز في النص
	// الهوا: موجات بتعدي على النجيلة فتلمع وتغمق، والخيوط بتتمايل
	float gust = texture(grain, world.xz * 0.028 - vec2(TIME * 0.045, TIME * 0.018)).r;
	float sway = sin(TIME * 2.2 + world.x * 0.9 + world.z * 0.6) * (0.03 + 0.09 * smoothstep(0.35, 0.7, gust));
	col *= 1.0 + (gust - 0.5) * 0.22;
	// بقع طبيعية: مفيش ملعب لونه واحد
	float patch_a = texture(grain, world.xz * 0.071 + 0.61).r;
	float patch_b = texture(grain, world.zx * 0.16 + 0.13).r;
	col *= 0.9 + 0.2 * patch_a;
	col = mix(col, col * vec3(1.14, 1.06, 0.8), smoothstep(0.52, 0.74, patch_b) * 0.35);
	float fine = texture(grain, world.xz * 0.23).r;
	float wide = texture(grain, world.xz * 0.019).r;
	col *= 0.80 + 0.32 * fine;
	// عشب رفيع: خيوط ممدودة في اتجاه القص، بتختفي من بعيد
	float near = 1.0 - smoothstep(25.0, 70.0, length(VERTEX));
	float blade = texture(grain, vec2((world.x + sway) * 3.1, world.z * 0.6)).r;
	float tuft = texture(grain, (world.zx + sway) * vec2(1.7, 0.9) + 0.37).r;
	col *= 1.0 + near * ((blade - 0.5) * 0.7 + (tuft - 0.5) * 0.45);
	float speck = texture(grain, world.xz * 4.7).r;
	col *= 1.0 + near * (speck - 0.5) * 0.3;
	col = mix(col, col * vec3(1.18, 1.08, 0.75), smoothstep(0.58, 0.85, wide) * 0.45);
	// نجيلة متاكلة قدام المرمى ونص الملعب
	float goal = 1.0 - smoothstep(1.5, 8.0, length(vec2((abs(world.x) - 50.5) * 1.3, world.z * 0.8)));
	float mid = 1.0 - smoothstep(0.5, 4.5, length(world.xz));
	float worn = clamp(goal + mid * 0.6, 0.0, 1.0) * smoothstep(0.35, 0.75, fine * 0.5 + blade * 0.5);
	col = mix(col, vec3(0.23, 0.19, 0.09), worn * 0.32);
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
varying vec3 at;
varying float part;
void vertex() {
	at = VERTEX;
	part = UV.x;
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
void fragment() {
	vec3 c = tint;
	if (part > 0.5 && part < 1.5 && at.y > 0.4 && at.z > -0.01) { // الوش: عينين وحواجب وأنف وبق
		vec2 p = vec2(abs(at.x), at.y);
		if (length((p - vec2(0.038, 0.505)) * vec2(1.0, 1.5)) < 0.018) c = vec3(0.08, 0.06, 0.06);
		else if (p.x > 0.014 && p.x < 0.066 && abs(p.y - 0.533) < 0.007) c *= 0.4;
		else if (p.x < 0.009 && p.y > 0.468 && p.y < 0.505) c *= 0.82;
		else if (length(vec2(p.x * 0.55, (p.y - 0.446) * (1.6 - excite))) < 0.017) c = vec3(0.35, 0.1, 0.1);
	}
	ALBEDO = pow(c, vec3(2.2));
	ROUGHNESS = 0.95;
}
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

static func _quad(st: SurfaceTool, y0: float, y1: float, w0: float, w1: float, x: float, part: int, arm: bool) -> void:
	for v in [Vector3(x - w0, y0, 0), Vector3(x - w1, y1, 0), Vector3(x + w1, y1, 0), Vector3(x - w0, y0, 0), Vector3(x + w1, y1, 0), Vector3(x + w0, y0, 0)]:
		st.set_normal(Vector3(0, 0, 1))
		st.set_uv(Vector2(part, 1.0 if arm else 0.0))
		st.add_vertex(v)

## متفرج قاعد: فخاد وصدر وكتاف ورقبة وراس مدور وشعر ودراعين. near = تفاصيل أكتر للصفوف القريبة
static func _person(near: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if not near: # البعيد: 8 مثلثات بس، فالمدرج يتملي من غير ما الموبايل يهنج
		_quad(st, -0.2, 0.34, 0.17, 0.21, 0.0, 0, false) # الجسم
		_quad(st, 0.33, 0.41, 0.05, 0.045, 0.0, 1, false) # الرقبة
		_quad(st, 0.40, 0.57, 0.075, 0.105, 0.0, 1, false) # الوش (دقن أضيق من الجبهة)
		_quad(st, 0.57, 0.64, 0.11, 0.065, 0.0, 2, false) # الشعر
		for side in [-1.0, 1.0]:
			_quad(st, -0.05, 0.3, 0.045, 0.06, side * 0.26, 0, true)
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

## خيوط نجيلة طبيعية حوالين الكاميرا بتتمايل مع الهوا (بتتلف حوالين center فتفضل قدامك)
const TURF := """
shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
uniform vec3 center;
uniform float size = 30.0;
uniform float wet = 0.0;
varying vec3 tone;
float hash(float n) { return fract(sin(n) * 43758.5453); }
void vertex() {
	float id = float(INSTANCE_ID);
	vec2 base = (vec2(mod(id, 80.0), floor(id / 80.0)) + vec2(hash(id * 1.7), hash(id * 3.1))) / 80.0 * size;
	vec2 w = center.xz + mod(base - center.xz + size * 0.5, size) - size * 0.5;
	float fade = 1.0 - smoothstep(size * 0.32, size * 0.49, length(w - center.xz));
	float inside = step(abs(w.x), 55.0) * step(abs(w.y), 36.5);
	float a = hash(id * 7.3) * 6.2831;
	vec3 v = VERTEX * fade * inside * (0.75 + 0.6 * hash(id * 5.9));
	v.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * v.xz;
	float tip = UV.y;
	float gust = sin(TIME * 0.9 - w.x * 0.16 - w.y * 0.07) * 0.5 + 0.5;
	v.x += tip * (0.012 + 0.04 * gust + 0.012 * sin(TIME * 3.4 + w.x * 2.3 + w.y * 1.7));
	v.z += tip * 0.01 * sin(TIME * 2.7 + w.y * 2.9);
	VERTEX = v + vec3(w.x, 0.0, w.y);
	float stripe = smoothstep(0.47, 0.53, abs(fract((w.x + 52.5) / 11.0) - 0.5) * 2.0);
	tone = mix(vec3(0.232, 0.446, 0.115), vec3(0.170, 0.352, 0.086), stripe);
	tone *= mix(0.82, 1.3 + 0.15 * gust, tip) * (0.9 + 0.2 * hash(id * 11.1));
}
void fragment() {
	ALBEDO = tone * (1.0 - 0.18 * wet);
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
"""

static func turf(host: Node3D, wet: bool) -> ShaderMaterial:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4: # حزمة من 4 ورقات
		var at := Vector3(cos(i * 1.9), 0, sin(i * 1.9)) * 0.05
		var side := Vector3(cos(i * 2.6), 0, sin(i * 2.6)) * 0.008
		var top := at * 1.7 + Vector3(0, 0.055 + 0.012 * i, 0)
		for v in [[at - side, 0.0], [at + side, 0.0], [top, 1.0]]:
			st.set_uv(Vector2(0, v[1]))
			st.add_vertex(v[0])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = 6400
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	var m := _shader(TURF)
	m.set_shader_parameter("wet", 1.0 if wet else 0.0)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3(-70, -1, -50), Vector3(140, 2, 100))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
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
static func crowd(host: Node3D, colors: Array, hw: float, hl: float, box: Callable, ads: Array = [], team := "", tv := false, level := -1) -> ShaderMaterial:
	var mat := _shader(CROWD)
	var bodies := [[], []] # قريب / بعيد
	var tints := [[], []]
	var chairs := []
	var chair_cols := []
	var home: Color = colors[0]
	var second: Color = colors[1]
	var shirts := [home, home, home, home, home.lightened(0.25), second, second, Color("#e8e8e8"), Color("#2c3550"), Color("#20232b"), Color("#8a2f2f"), Color("#c9a227")]
	var q := Game.quality()
	var empty: float = [0.35, 0.12, 0.03][q]
	if tv: # زي صورة البث: كراسي باينة بألوانها والجمهور متفرق
		empty = [0.45, 0.2, 0.08][q] # مدرج مليان، وأخف على الموبايل الضعيف
	if level >= 0: # ملعبك: الجمهور بيزيد مع كل مستوى تطوير
		empty = clampf(0.62 - level * 0.12 + [0.15, 0.05, 0.0][q], 0.03, 0.8)
	var tiers := 3 if q > 0 else 2
	if level >= 0 and level < 2:
		tiers = 2
	var seats := [Color("#cdaa80"), Color("#cdaa80"), Color("#dcc9a4"), Color("#4b6ca8"), Color("#c87a43"), Color("#8fa0bd")]
	const GAP := 11.5 # نص عرض فتحة النفق في المدرج الأمامي
	# صف كراسي: نقطة البداية، اتجاه الصف، طوله، واتجاه الوش
	var line := func(from: Vector3, along: Vector3, length: float, face: float, row: int, tier: int):
		var turn := Basis(Vector3.UP, face)
		var count := int(length / 0.62)
		for i in count:
			if i % 16 == 0 or i % 16 == 15: # سلالم
				continue
			var pos := from + along * (i * 0.62)
			var block := (i / 16) % 2 == 0
			if tv and tier == 0 and face == 0.0 and absf(pos.x) < GAP: # مكان النفق
				continue
			chairs.append(Transform3D(turn, pos + Vector3(0, -0.08, 0) - turn.z * 0.2))
			if tv:
				chair_cols.append(seats[randi() % seats.size()])
			else:
				chair_cols.append((home if (block != (tier == 1)) else home.darkened(0.45)).lerp(Color("#aab4c8"), 0.12))
			if randf() < empty:
				continue
			var lod := 0 if tier == 0 and row < 5 and q > 1 else 1
			var size := Vector3.ONE * randf_range(0.93, 1.1)
			bodies[lod].append(Transform3D(Basis(Vector3.UP, face + randf_range(-0.3, 0.3)).scaled(size), pos + Vector3(randf_range(-0.06, 0.06), 0.08, 0)))
			tints[lod].append(shirts[randi() % shirts.size()].darkened(randf() * 0.25))
	for tier in tiers:
		var rows: int = [9, 6, 5][tier]
		for row in rows:
			var y: float = (0.8 + row * 0.7) if tier == 0 else ((9.6 + row * 0.85) if tier == 1 else (16.6 + row * 1.0))
			var back: float = (row * 1.1) if tier == 0 else ((10.4 + row * 1.0) if tier == 1 else (17.0 + row * 1.0))
			var step := Color("#3d465c") if row % 2 == 0 else Color("#48526b")
			var far := hw + 6.0 + back
			var side := hl + 8.0 + back
			var thick := 0.7 if tier == 0 else 0.85
			if tv and tier == 0:
				for s in [-1.0, 1.0]:
					var w := hl + 2.0 - GAP
					box.call(Vector3(w, thick, 1.1), Vector3(s * (GAP + w / 2.0), y - 0.75, -far), step)
			else:
				box.call(Vector3(hl * 2 + 4, thick, 1.1), Vector3(0, y - 0.75, -far), step)
			if tv: # سلالم فاتحة بين البلوكات
				var x := -hl - 1.5
				while x < hl:
					if not (tier == 0 and absf(x + 0.3) < GAP + 0.6):
						box.call(Vector3(1.25, 0.16, 1.1), Vector3(x + 0.31, y - 0.36, -far), Color("#9aa596"))
					x += 16 * 0.62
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
	var seat_mesh := QuadMesh.new() # مثلثين بس للكرسي علشان الموبايل
	seat_mesh.size = Vector2(0.54, 0.54) if tv else Vector2(0.5, 0.46)
	if tv:
		_tunnel(host, hw, box)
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
	_lights(host, hw, hl, box)
	_ring(host, hw, hl, box, home)
	if team:
		_screen(host, hw, box, team)
	if level >= 1:
		_upgrades(host, hw, hl, box, home, team, level)
	if team:
		_banners(host, hw, hl, box, home, second, team)
	return mat

## شكل الملعب بعد التطوير: شريط LED بلون النادي، شاشتين كبار، وحرف سقف دهبي
static func _upgrades(host: Node3D, hw: float, hl: float, box: Callable, home: Color, team: String, level: int) -> void:
	var front := -hw - 16.0
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = home.lightened(0.15)
	var strip := func(size: Vector3, pos: Vector3):
		var mesh := BoxMesh.new()
		mesh.size = size
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = glow
		mi.position = pos
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(mi)
	strip.call(Vector3(hl * 2 + 8, 0.6, 0.5), Vector3(0, 6.45, front + 0.35))
	if level >= 2:
		for s in [-1.0, 1.0]:
			strip.call(Vector3(0.5, 0.6, hw * 2), Vector3(s * (hl + 7.3), 6.9, 0))
	if level >= 3: # شاشتين عملاقتين فوق أركان المدرج
		for s in [-1.0, 1.0]:
			var at := Vector3(s * 36.0, 13.6, -hw - 13.6)
			box.call(Vector3(13.0, 6.0, 0.4), at, Color("#05070d"))
			strip.call(Vector3(13.0, 0.3, 0.5), at + Vector3(0, 3.15, 0.05))
			strip.call(Vector3(13.0, 0.3, 0.5), at + Vector3(0, -3.15, 0.05))
			var l := Label3D.new()
			l.text = team + "\nAZ FOOTBALL 2027"
			l.font = load("res://fonts/bold.tres")
			l.font_size = 120
			l.pixel_size = minf(0.014, 11.5 / maxf(1.0, team.length() * 62.0))
			l.position = at + Vector3(0, 0, 0.3)
			host.add_child(l)
	if level >= 4:
		box.call(Vector3(hl * 2 + 27, 0.6, 0.5), Vector3(0, 25.1, -hw - 20.4), Color("#f2bd3a"))

## النفق في نص المدرج: أرضية خضرا، أعمدة بيضا، بوابة، ومنظمين
static func _tunnel(host: Node3D, hw: float, box: Callable) -> void:
	var front := -hw - 5.6
	var back := -hw - 15.4
	var white := Color("#e9ebee")
	box.call(Vector3(23, 1.0, 9.4), Vector3(0, 0.5, (front + back) / 2.0), Color("#2f8a3b"))
	box.call(Vector3(23, 0.14, 0.12), Vector3(0, 1.08, front - 0.1), white)
	box.call(Vector3(23, 6.6, 0.3), Vector3(0, 3.3, back), Color("#14171f"))
	box.call(Vector3(23.6, 0.55, 1.0), Vector3(0, 6.55, back + 0.4), white)
	box.call(Vector3(23.6, 0.18, 1.05), Vector3(0, 6.95, back + 0.4), Color("#5b6478"))
	for x in [-11.3, -6.6, -2.6, 2.6, 6.6, 11.3]:
		box.call(Vector3(0.55, 5.4, 0.55), Vector3(x, 3.7, back + 0.55), white)
	box.call(Vector3(3.8, 3.8, 0.1), Vector3(0, 2.9, back + 0.2), Color("#d8d3a8"))
	for x in [-9.0, 9.0]:
		box.call(Vector3(3.4, 3.4, 0.1), Vector3(x, 2.7, back + 0.2), Color("#0a0c12"))
	for i in 15: # قوس الدخول
		var a := PI * i / 14.0
		var at := Vector3(cos(a) * 2.7, 1.0 + sin(a) * 2.7, front - 3.4)
		box.call(Vector3(0.62, 0.62, 0.6), at, Color("#171a22"))
		if i % 2 == 0:
			box.call(Vector3(0.22, 0.22, 0.1), at + Vector3(0, 0, 0.34), Color("#f2bd3a"))
	for x in [-9.5, -7.0, -4.6, 4.2, 6.4, 8.4, 10.0]:
		var z: float = back + 2.2 + absf(fmod(x * 1.7, 2.0))
		box.call(Vector3(0.5, 0.75, 0.3), Vector3(x, 1.38, z), Color("#141821"))
		box.call(Vector3(0.66, 0.8, 0.36), Vector3(x, 2.15, z), Color("#ff7a18"))
		box.call(Vector3(0.34, 0.36, 0.32), Vector3(x, 2.75, z), Color("#c99574"))
	for s in [-1.0, 1.0]: # حيطتين الجنب
		box.call(Vector3(0.6, 6.6, 9.4), Vector3(s * 11.8, 3.3, (front + back) / 2.0), Color("#aeb5c2"))

## كشافات على حرف السقف بهالة نور
static func _lights(host: Node3D, hw: float, hl: float, box: Callable) -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 0.98, 0.88, 0.85))
	grad.set_color(1, Color(1, 0.98, 0.88, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.albedo_texture = tex
	var spots := []
	for i in 9:
		spots.append(Vector3(-hl - 6.0 + i * (hl * 2 + 12.0) / 8.0, 24.2, -hw - 20.3))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			spots.append(Vector3(x * (hl + 16.8), 24.5, z * (hw + 14.8)))
	for p in spots:
		box.call(Vector3(2.2, 0.7, 0.3), p, Color("#fffef2"))
		var q := QuadMesh.new()
		q.size = Vector2(7.0, 5.0)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = glow
		mi.position = p + Vector3(0, 0, 0.4)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(mi)

## سقف مدور حوالين التلات نواحي، بحيطة وراه وشريط نور على حرفه
static func _ring(host: Node3D, hw: float, hl: float, box: Callable, home: Color) -> void:
	var wall := Color("#141b2e")
	var roof := Color("#aeb8cc")
	var lit := Color("#fffbe6")
	var slab := func(size: Vector3, at: Vector3, yaw: float, c: Color, glow := false):
		var mi: MeshInstance3D = box.call(size, at, c)
		mi.rotation.y = yaw
		if glow:
			var m := StandardMaterial3D.new()
			m.albedo_color = c
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mi.material_override = m
	for s in [-1.0, 1.0]:
		var x: float = s * (hl + 32.0)
		box.call(Vector3(0.6, 25.0, hw * 2 + 4), Vector3(x, 12.5, 0), wall)
		box.call(Vector3(9.0, 0.45, hw * 2 + 6), Vector3(x - s * 4.5, 24.6, 0), roof)
		slab.call(Vector3(0.3, 0.35, hw * 2 + 6), Vector3(x - s * 9.1, 24.3, 0), 0.0, lit, true)
		box.call(Vector3(0.35, 0.5, hw * 2 + 4), Vector3(x - s * 8.6, 9.4, 0), home)
		for i in 8:
			box.call(Vector3(8.8, 0.22, 0.22), Vector3(x - s * 4.4, 25.0, -hw + i * hw * 2 / 7.0), Color("#7f8aa4"))
		# الركن: بيوصل سقف الجنب بسقف الضهر
		var a := Vector3(s * (hl + 11.0), 0, -hw - 26.0)
		var b := Vector3(s * (hl + 28.0), 0, -hw - 1.0)
		var mid := (a + b) * 0.5
		var len := a.distance_to(b) + 5.0
		var yaw := atan2(-(b.z - a.z), b.x - a.x)
		var out := Vector3(s * 0.83, 0, -0.56)
		slab.call(Vector3(len, 25.0, 0.6), mid + out * 4.5 + Vector3(0, 12.5, 0), yaw, wall)
		slab.call(Vector3(len, 0.45, 9.0), mid + Vector3(0, 24.6, 0), yaw, roof)
		slab.call(Vector3(len - 4.0, 0.35, 0.3), mid - out * 4.6 + Vector3(0, 24.3, 0), yaw, lit, true)

## شاشة النتيجة فوق المدرج
static func _screen(host: Node3D, hw: float, box: Callable, team: String) -> void:
	var at := Vector3(21.0, 19.5, -hw - 20.0)
	box.call(Vector3(13.4, 6.4, 0.4), at, Color("#8994ad"))
	box.call(Vector3(12.8, 5.8, 0.4), at + Vector3(0, 0, 0.1), Color("#0a1c52"))
	var l := Label3D.new()
	l.font = load("res://fonts/bold.tres")
	l.font_size = 150
	l.pixel_size = 0.0098
	l.outline_size = 0
	l.position = at + Vector3(0, 0, 0.35)
	host.add_child(l)
	host.set_meta("screen", l)
	host.set_meta("screen_team", team)
	score(host, 0, 0)

static func score(host: Node3D, a: int, b: int) -> void:
	if not host.has_meta("screen"):
		return
	var l: Label3D = host.get_meta("screen")
	var team: String = host.get_meta("screen_team")
	l.text = "%s\n%d - %d" % [team.left(19), a, b]

const CHANTS := ["يا %s يا غالي", "وراك يا %s دايماً", "%s .. عشقنا", "الليلة ليلتك يا %s", "جمهور %s مش بيسيبك", "%s فوق الكل"]

## بانرات وأعلام الجمهور بالعربي وبألوان الفريق صاحب الأرض
static func _banners(host: Node3D, hw: float, hl: float, box: Callable, home: Color, second: Color, team: String) -> void:
	var font: Font = load("res://fonts/bold.tres")
	var short := team.trim_prefix("FC ").trim_suffix(" FC").trim_suffix(" CF")
	var put := func(text: String, at: Vector3, yaw: float, width: float, bg: Color):
		var back := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(width, 1.9, 0.08)
		back.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = bg
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		back.material_override = m
		back.position = at
		back.rotation.y = yaw
		host.add_child(back)
		var l := Label3D.new()
		l.text = text
		l.font = font
		l.font_size = 96
		l.pixel_size = minf(0.014, width / maxf(text.length() * 52.0, 1.0))
		l.modulate = Color.WHITE if bg.get_luminance() < 0.6 else Color("#101010")
		l.outline_size = 0
		l.position = Vector3(0, 0, 0.06)
		back.add_child(l)
	var tones := [home.darkened(0.1), second.darkened(0.1) if second.get_luminance() < 0.75 else Color("#f4f4f4"), home.darkened(0.45)]
	for i in 5: # على سور المدرج الأمامي
		put.call(CHANTS[i] % short, Vector3(-40.0 + i * 20.0, 2.5, -hw - 6.4), 0.0, 13.0, tones[i % 3])
	for i in 3: # في الدور التالت
		put.call(CHANTS[(i + 3) % CHANTS.size()] % short, Vector3(-30.0 + i * 30.0, 17.6, -hw - 22.4), 0.0, 18.0, tones[(i + 1) % 3])
	for s in [-1.0, 1.0]: # ورا المرمى
		for i in 2:
			put.call(CHANTS[(i * 2 + int(s + 1.0)) % CHANTS.size()] % short, Vector3(s * (hl + 7.3), 2.3, -12.0 + i * 24.0), -s * PI / 2, 15.0, tones[i])
	var cloth := []
	var cols := []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(team)
	for i in [36, 60, 90][Game.quality()]: # أعلام بترفرف فوق الجمهور
		var row := rng.randi() % 8
		var at := Vector3(rng.randf_range(-hl, hl), 2.6 + row * 0.7, -hw - 6.0 - row * 1.1)
		if i % 3 == 0:
			var s := -1.0 if i % 2 == 0 else 1.0
			at = Vector3(s * (hl + 8.0 + row * 1.1), 2.6 + row * 0.7, rng.randf_range(-hw + 4, hw - 4))
		var big := 1.7 if i % 11 == 0 else rng.randf_range(0.6, 0.95)
		cloth.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * big), at))
		cols.append(Color("#f2f2f2") if i % 5 == 4 else (home if i % 2 == 0 else second))
	var flag := _shader(FLAG)
	var q := QuadMesh.new()
	q.size = Vector2(1.7, 1.1)
	q.subdivide_width = 6
	_multi(host, q, flag, cloth, cols)

const FLAG := """
shader_type spatial;
render_mode unshaded, cull_disabled;
void vertex() { VERTEX.z += sin(TIME * 5.0 + VERTEX.x * 3.0 + float(INSTANCE_ID)) * 0.18 * (UV.x); }
void fragment() { vec3 c = mix(COLOR.rgb, vec3(0.93), step(abs(UV.y - 0.5), 0.14) * step(dot(COLOR.rgb, vec3(0.33)), 0.75));
	ALBEDO = pow(c, vec3(2.2)) * (0.9 + 0.1 * sin(UV.x * 9.0 - TIME * 5.0)); }
"""

## مرمى زي الملاعب الكبيرة: قوايم مدورة وشبكة عميقة بسقف وجناب. x0 خط المرمى، s اتجاه العمق
static func goal(host: Node3D, x0: float, s: float, half: float, h: float, zc := 0.0) -> ShaderMaterial:
	var white := StandardMaterial3D.new()
	white.albedo_color = Color.WHITE
	white.roughness = 0.35
	white.emission_enabled = true
	white.emission = Color(0.35, 0.35, 0.35)
	var post := func(a: Vector3, b: Vector3, r: float):
		var c := CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r
		c.height = a.distance_to(b)
		c.radial_segments = 10
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = white
		mi.position = (a + b) / 2.0
		var d := (b - a).normalized()
		if absf(d.y) < 0.999:
			mi.basis = Basis(Quaternion(Vector3.UP, d))
		host.add_child(mi)
	var top := 1.7 # عمق السقف
	var deep := 2.2 # عمق الأرض
	var at := func(depth: float, y: float, z: float) -> Vector3: return Vector3(x0 + s * depth, y, zc + z)
	for z in [-half, half]:
		post.call(at.call(0.0, 0.0, z), at.call(0.0, h, z), 0.065)
		post.call(at.call(0.0, h, z), at.call(top, h, z), 0.025)
		post.call(at.call(top, h, z), at.call(deep, 0.0, z), 0.025)
		post.call(at.call(0.0, 0.03, z), at.call(deep, 0.03, z), 0.025)
	post.call(at.call(0.0, h, -half), at.call(0.0, h, half), 0.065)
	post.call(at.call(deep, 0.03, -half), at.call(deep, 0.03, half), 0.025)
	var v := PackedVector3Array()
	var line := func(a: Vector3, b: Vector3): # متقسم حتت صغيرة علشان الشبكة تتني
		var n := maxi(1, int(ceil(a.distance_to(b) / 0.22)))
		for k in n:
			v.append_array([a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n)])
	# خيوط سداسية زي شبكة الملاعب الكبيرة، على الضهر والسقف والجنبين
	var hex := func(w: float, t: float, place: Callable, inside: Callable):
		var r := 0.095
		var dx := r * sqrt(3.0)
		for row in int(t / (r * 1.5)) + 2:
			for col in int(w / dx) + 2:
				var c := Vector2(col * dx + (dx * 0.5 if row % 2 else 0.0), row * r * 1.5)
				for k in 3: # تلات أضلاع لكل خلية كفاية، والباقي من الجيران
					var a := c + Vector2.from_angle(PI / 6.0 + k * PI / 3.0) * r
					var b := c + Vector2.from_angle(PI / 6.0 + (k + 1) * PI / 3.0) * r
					a = a.clamp(Vector2.ZERO, Vector2(w, t))
					b = b.clamp(Vector2.ZERO, Vector2(w, t))
					if a.distance_to(b) > 0.004 and inside.call((a + b) * 0.5):
						var m := (a + b) * 0.5
						v.append_array([place.call(a), place.call(m), place.call(m), place.call(b)])
	var all := func(_q: Vector2) -> bool: return true
	var slant := Vector2(deep - top, h).length()
	hex.call(half * 2.0, slant, func(q: Vector2) -> Vector3: return at.call(lerpf(deep, top, q.y / slant), h * q.y / slant, q.x - half), all)
	hex.call(half * 2.0, top, func(q: Vector2) -> Vector3: return at.call(q.y, h, q.x - half), all)
	for z in [-half, half]:
		hex.call(deep, h, func(q: Vector2) -> Vector3: return at.call(q.x, q.y, z),
			func(q: Vector2) -> bool: return q.x <= lerpf(deep, top, q.y / h))
	for z in [-half, half]: # حبال الحواف
		line.call(at.call(0.0, h, z), at.call(top, h, z))
		line.call(at.call(top, h, z), at.call(deep, 0.0, z))
	line.call(at.call(top, h, -half), at.call(top, h, half))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
	var net := ShaderMaterial.new()
	net.shader = _net_shader()
	net.set_shader_parameter("line_x", x0)
	net.set_shader_parameter("out_dir", s)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = net
	host.add_child(mi)
	return net

static var _net_sh: Shader

## الشبكة بتتهز في المكان اللي الكرة خبطت فيه وبعدين تهدى
static func _net_shader() -> Shader:
	if _net_sh == null:
		_net_sh = Shader.new()
		_net_sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;
uniform float line_x;
uniform float out_dir;
uniform vec3 hit;
uniform vec3 push;
uniform float power = 0.0;
uniform float t = 10.0;
void vertex() {
	vec3 d = VERTEX - hit;
	float pinned = clamp((VERTEX.x - line_x) * out_dir / 0.7, 0.0, 1.0);
	float near = exp(-dot(d, d) / 0.9);
	float wide = exp(-dot(d, d) / 6.0);
	float wave = near * cos(t * 13.0) * exp(-t * 2.2) + 0.3 * wide * cos(t * 13.0 - length(d) * 3.0) * exp(-t * 2.8);
	VERTEX += push * power * wave * pinned;
}
void fragment() {
	ALBEDO = vec3(0.93, 0.95, 1.0);
	ALPHA = 0.7;
}
"""
	return _net_sh
