class_name Footballer
extends Node3D
## مجسم لاعب ثلاثي الأبعاد: رأس ووجه وشعر وأكمام وجوارب وحركة

static var _cache := {}
var side := 0
var keeper := false
var data := {}
var data_cards := 0
var home := Vector3.ZERO
var vel := Vector3.ZERO
var facing := Vector3.RIGHT
var cooldown := 0.0
var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _body: Node3D
var _head: Node3D
var _neck: Node3D
var _hands: Array[Node3D] = []
var _toes: Array[Node3D] = []
var _chest: Node3D
var _feet: Array[Node3D] = []
var _prev: Array = []
var _lean := 0.0
var _turn := 0.0
var _spin := 0.0 # سرعة لف الجسم: بيبدأ ويقف بنعومة زي البني آدم
var _last_speed := 0.0
var _t := 0.0
var _kick := 0.0
var _skill := 0.0
var cheer := 0.0
var pose := "" # حركات المدرب: point, fist, jump, clap, shake, sad
var pose_t := 0.0
const KICK := 0.5
var energy := 100.0
var boost := 1.0 # تأثير كلام المدرب
var hold_up := 0.0 # رمية تماس
var hold_one := 0.0 # الحكم يرفع الكارت
var _gait := 0.0 # مكان الرجل في الخطوة (0..1) ماشي مع المسافة، فالقدم ما تزحلقش
var _mw := 0.0 # قد إيه الحركة المتسجلة واخدة من الجسم
var cup_t := 0.0 # ماسك الكاس بإيديه الاتنين
var cup_up := 0.0 # 0 قدام صدره، 1 فوق راسه
var _jump := 0.0
var _slide := 0.0
var _fall := 0.0
var _dive := 0.0
var _dive_side := 1.0
var _dive_h := 1 # 0 واطية، 1 نص، 2 عالية
var _dive_mid := false # الكرة جاية عليه
var _dive_shift := 0.0 # المسافة اللي هيطيرها
var _dive_prog := 0.0
const DIVE := 1.05

func jump() -> void:
	_jump = 0.55

func slide() -> void:
	_slide = 0.55

func fall() -> void:
	_fall = 1.6

## ارتماء: الجنب، ارتفاع الكرة، المسافة اللي هيطيرها، والكرة جاية عليه ولا لأ
func dive(s: float, height := 1.0, shift := 0.0, middle := false) -> void:
	_dive = DIVE
	_dive_side = signf(s + 0.001)
	_dive_h = 0 if height < 0.7 else (1 if height < 1.6 else 2)
	_dive_shift = shift
	_dive_mid = middle
	_dive_prog = 0.0

func diving() -> bool:
	return _dive > 0.0

## حالة الحركة اللي بتتبعت للضيف في الأونلاين
var _net := 0

func net_state() -> int:
	return int(_kick > 0.0) | int(_slide > 0.0) << 1 | int(_fall > 0.0) << 2 | int(_dive > 0.0) << 3 | int(_jump > 0.0) << 4 \
		| int(_skill > 0.0) << 5 | int(cheer > 0.0) << 6 | int(hold_up > 0.0) << 7 | int(hold_one > 0.0) << 8 | int(_dive_side < 0.0) << 9 \
		| _dive_h << 10 | int(_dive_mid) << 12

func net_apply(s: int) -> void:
	var new := s & ~_net
	_net = s
	if new & 1:
		kick()
	if new & 2:
		slide()
	if new & 4:
		fall()
	if new & 8:
		dive(-1.0 if s & 512 else 1.0, [0.3, 1.1, 2.0][mini(2, (s >> 10) & 3)], 0.0, s & 4096 != 0)
	if new & 16:
		jump()
	if new & 32:
		skill()
	cheer = 0.2 if s & 64 else 0.0
	hold_up = 0.2 if s & 128 else 0.0
	hold_one = 0.1 if s & 256 else 0.0

func stride() -> float:
	return _t

func busy() -> bool:
	return _slide > 0.0 or _fall > 0.0 or _dive > 0.0

func sliding() -> bool:
	return _slide > 0.0

func jumping() -> bool:
	return _jump > 0.0

static func mat(c: Color) -> StandardMaterial3D:
	if not _cache.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.75
		_cache[c] = m
	return _cache[c]

func _part(parent: Node3D, mesh: Mesh, c: Color, pos: Vector3, sc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(c)
	mi.position = pos
	mi.scale = sc
	parent.add_child(mi)
	return mi

static func _capsule(r: float, h: float) -> CapsuleMesh:
	var key := "c%.3f_%.3f" % [r, h]
	if not _cache.has(key):
		var m := CapsuleMesh.new()
		m.radius = r
		m.height = h
		m.radial_segments = 10
		m.rings = 3
		_cache[key] = m
	return _cache[key]

static func _sphere(r: float) -> SphereMesh:
	var key := "s%.3f" % r
	if not _cache.has(key):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = 12
		m.rings = 7
		_cache[key] = m
	return _cache[key]

static func _cube(s: Vector3) -> BoxMesh:
	var key := "b" + str(s)
	if not _cache.has(key):
		var m := BoxMesh.new()
		m.size = s
		_cache[key] = m
	return _cache[key]

func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

static var _vc: StandardMaterial3D

static func vmat() -> StandardMaterial3D:
	if _vc == null:
		_vc = StandardMaterial3D.new()
		_vc.vertex_color_use_as_albedo = true
		_vc.vertex_color_is_srgb = true
		_vc.roughness = 0.7
		_vc.rim_enabled = true
		_vc.rim = 0.25
	return _vc

## مجسم أملس من حلقات: [الارتفاع، نصف العمق x، نصف العرض z، إزاحة x]
## pattern: 0 سادة، 1 خطوط طولية، 2 عرضية، 3 وشاح، 4 نصفين
static func loft(key: String, rings: Array, c: Color, c2 := Color.BLACK, pattern := 0, seg := 16) -> ArrayMesh:
	var k := "%s|%s|%s|%d" % [key, c.to_html(), c2.to_html(), pattern]
	if _cache.has(k):
		return _cache[k]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sub := []
	for i in rings.size() - 1: # تنعيم بين الحلقات
		for j in 2:
			var t := j / 2.0
			var r := []
			for q in 4:
				r.append(lerpf(rings[i][q], rings[i + 1][q], t))
			sub.append(r)
	sub.append(rings[-1])
	var point := func(i: int, j: int) -> Array:
		var r: Array = sub[i]
		var a := TAU * j / seg
		var pos := Vector3(cos(a) * r[1] + r[3], r[0], sin(a) * r[2])
		var up: Array = sub[mini(i + 1, sub.size() - 1)]
		var dn: Array = sub[maxi(i - 1, 0)]
		var slope: float = ((dn[1] + dn[2]) - (up[1] + up[2])) / 2.0 / maxf(absf(up[0] - dn[0]), 0.001)
		var n := Vector3(cos(a) / maxf(r[1], 0.01), 0, sin(a) / maxf(r[2], 0.01)).normalized()
		return [pos, (n + Vector3(0, slope if up[0] > dn[0] else -slope, 0)).normalized()]
	for i in sub.size() - 1:
		for j in seg:
			var col := c
			var mid_y: float = (sub[i][0] + sub[i + 1][0]) / 2.0
			match pattern:
				1:
					if (j + 1) / 2 % 2 == 0:
						col = c2
				2:
					if int(floorf(mid_y / 0.085)) % 2 == 0:
						col = c2
				3:
					if absf(sin(TAU * (j + 0.5) / seg) * 0.16 - (mid_y - 1.25)) < 0.055:
						col = c2
				4:
					if sin(TAU * (j + 0.5) / seg) > 0.0:
						col = c2
			var q := [point.call(i, j), point.call(i + 1, j), point.call(i + 1, j + 1), point.call(i, j + 1)]
			var rising: bool = sub[i + 1][0] > sub[i][0]
			for idx in ([0, 1, 2, 0, 2, 3] if not rising else [0, 2, 1, 0, 3, 2]):
				st.set_color(col)
				st.set_normal(q[idx][1])
				st.add_vertex(q[idx][0])
	for end in [0, sub.size() - 1]: # إغلاق الطرفين
		var r: Array = sub[end]
		var top: bool = r[0] >= sub[sub.size() - 1 - end][0]
		for j in seg:
			var tri := [Vector3(r[3], r[0], 0), point.call(end, j)[0], point.call(end, j + 1)[0]]
			if not top:
				tri = [tri[0], tri[2], tri[1]]
			for v in tri:
				st.set_color(c2 if pattern == 4 and v.z > 0 else c)
				st.set_normal(Vector3.UP if top else Vector3.DOWN)
				st.add_vertex(v)
	var m := st.commit()
	_cache[k] = m
	return m

func _lp(parent: Node3D, mesh: Mesh, pos := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = vmat()
	mi.position = pos
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

## جسم بشري حقيقي (أصول MakeHuman برخصة CC0) بهيكل 13 عضمة، والطقم بيترسم بالشيدر
const KIT := """
shader_type spatial;
render_mode cull_back;
uniform vec3 shirt : source_color;
uniform vec3 second : source_color;
uniform vec3 shorts : source_color;
uniform vec3 socks : source_color;
uniform vec3 trim : source_color;
uniform vec3 boot : source_color;
uniform vec3 skin : source_color;
uniform vec3 hair : source_color;
uniform vec3 glove : source_color;
uniform int pattern = 0;
uniform float sleeve = 0.17;
uniform float hem = 0.555;
uniform float gloves = 0.0;
uniform float suit = 0.0;
uniform float beard = 0.0;
uniform vec3 eye_at; // x أمام، y ارتفاع، z جنب
uniform vec3 mouth_at;
uniform float shoulder_y = 1.44;
uniform float neck_y = 1.55;
uniform float wrist_y = 0.91;
uniform sampler2D skin_map : source_color, filter_linear_mipmap; // بشرة حقيقية (MakeHuman CC0)
uniform vec3 skin_gain = vec3(1.0);
uniform float brows = 1.0;
uniform float shoulder_z = 0.17;
uniform float badge_on = 1.0;
uniform float bulk = 1.0; // عضلات وملبس: المجسم أملى ومتناسق
uniform float flutter = 0.0; // القماش بيرفرف مع الجري
varying vec2 real;
void vertex() {
	real = CUSTOM0.xy;
	if (COLOR.a < 0.5 && COLOR.b < 0.5 && suit < 0.5) {
		float y = UV.y;
		float grow;
		if (COLOR.r > 0.5) grow = 0.013 * smoothstep(wrist_y + 0.01, wrist_y + 0.3, y); // دراع وكتف
		else {
			grow = mix(0.017, 0.003, smoothstep(neck_y - 0.11, neck_y - 0.01, y)); // صدر وضهر
			grow = mix(grow, 0.011, 1.0 - smoothstep(0.98, 1.08, y)); // شورت
			grow = mix(grow, 0.012, 1.0 - smoothstep(hem - 0.04, hem + 0.02, y)); // فخد
			grow = mix(grow, 0.010, 1.0 - smoothstep(0.42, 0.52, y)); // سمانة
			grow *= smoothstep(0.05, 0.16, y);
		}
		VERTEX += NORMAL * grow * bulk;
		if (COLOR.r < 0.5) VERTEX.z *= 1.0 + 0.09 * smoothstep(0.94, 1.08, y) * (1.0 - smoothstep(1.14, 1.34, y));
		if (COLOR.r < 0.5 && flutter > 0.0) { // التيشيرت والشورت
			float cloth = smoothstep(0.62, 0.74, y) * (1.0 - smoothstep(shoulder_y - 0.16, shoulder_y - 0.02, y));
			float wave = sin(TIME * 17.0 + y * 38.0 + VERTEX.z * 31.0) + 0.5 * sin(TIME * 11.0 - y * 23.0 + VERTEX.x * 27.0);
			VERTEX += NORMAL * wave * 0.0085 * cloth * flutter;
		}
	}
}
vec3 jersey(float y, float z) {
	bool alt = false;
	if (pattern == 1) alt = mod(floor((z + 1.02) / 0.052), 2.0) < 0.5;
	else if (pattern == 2) alt = mod(floor(y / 0.085), 2.0) < 0.5;
	else if (pattern == 3) alt = abs(z * 0.75 - (y - 1.25)) < 0.05;
	else if (pattern == 4) alt = z > 0.0;
	return alt ? second : shirt;
}
void fragment() {
	float z = UV.x, y = UV.y, x = UV2.x;
	float rough = 0.78;
	vec3 c;
	vec3 flesh = texture(skin_map, real).rgb * skin_gain;
	if (COLOR.a > 0.5) { // العين
		float iris = length(vec2(abs(z) - eye_at.z, y - eye_at.y));
		c = iris < 0.0062 ? vec3(0.035, 0.022, 0.015) : vec3(0.62);
		rough = 0.25;
	} else if (COLOR.b > 0.5) { // الراس
		c = flesh;
		float face = step(eye_at.x - 0.035, x);
		if (brows > 0.5 && x > eye_at.x - 0.012 && abs(abs(z) - eye_at.z - 0.004) < 0.022 && abs(y - eye_at.y - 0.022 + pow((abs(z) - eye_at.z) * 4.0, 2.0)) < 0.0055) c = mix(flesh, hair, 0.7);
		float jaw = smoothstep(eye_at.x - 0.065, eye_at.x - 0.02, x) * (1.0 - smoothstep(mouth_at.y - 0.002, mouth_at.y + 0.022, y)) * smoothstep(mouth_at.y - 0.085, mouth_at.y - 0.05, y);
		float lips = 1.0 - smoothstep(0.6, 1.3, length(vec2(z / 0.028, (y - mouth_at.y + 0.003) / 0.012)));
		float grain = 0.75 + 0.5 * fract(sin(dot(floor(vec3(z, y, x) * 600.0), vec3(12.99, 78.23, 37.71))) * 43758.5);
		c = mix(c, hair, clamp(beard * 0.75 * jaw * (1.0 - lips) * grain, 0.0, 1.0));
		// ملامح بعمق: لون الشفايف، ظل العين وتحت المناخير والدقن، ودفا الخدود
		float front = smoothstep(eye_at.x - 0.05, eye_at.x - 0.015, x);
		c = mix(c, c * vec3(1.08, 0.78, 0.76), lips * front * 0.55);
		float socket = 1.0 - smoothstep(0.6, 1.5, length(vec2((abs(z) - eye_at.z) / 0.022, (y - eye_at.y - 0.006) / 0.016)));
		c *= 1.0 - 0.16 * socket * front;
		float nose = 1.0 - smoothstep(0.5, 1.4, length(vec2(z / 0.018, (y - mouth_at.y - 0.019) / 0.007)));
		c *= 1.0 - 0.2 * nose * front;
		c *= 1.0 - 0.22 * (1.0 - smoothstep(neck_y + 0.005, mouth_at.y - 0.04, y));
		float cheek = 1.0 - smoothstep(0.5, 1.5, length(vec2((abs(z) - 0.045) / 0.022, (y - mouth_at.y - 0.022) / 0.02)));
		c = mix(c, c * vec3(1.07, 0.93, 0.9), cheek * front * 0.6);
		rough = 0.62;
	} else if (COLOR.r > 0.5) { // الدراع
		float t = shoulder_y - y;
		if (t < sleeve) c = (suit < 0.5 && t > sleeve - 0.02) ? trim : (pattern == 0 && suit < 0.5 ? (abs(z) > shoulder_z ? second : shirt) : (pattern == 1 ? shirt : jersey(y, z)));
		else if (gloves > 0.5 && y < wrist_y + 0.015) c = glove;
		else { c = flesh; rough = 0.62; }
	} else if (y > neck_y - 0.004) {
		c = flesh; rough = 0.62;
	} else if (y > 1.03) {
		float collar = length(vec2(x - 0.02, z));
		if (y > neck_y - 0.045 && collar < 0.095 && suit < 0.5) c = trim;
		else if (suit > 0.5 && x > 0.05 && abs(z) < (y - 1.2) * 0.2) c = vec3(0.8);
		else c = jersey(y, z);
		if (suit < 0.5 && pattern == 0 && abs(z) > shoulder_z && y > shoulder_y - sleeve) c = second;
		if (suit < 0.5) {
			if (x > 0.04 && y > neck_y - 0.09 && abs(abs(z) - (y - neck_y + 0.09) * 0.8) < 0.009) c = trim;
			vec2 b = vec2(z - 0.068, y - 1.365);
			float half_w = b.y > 0.0 ? 0.021 : 0.021 * sqrt(max(0.0, 1.0 + b.y / 0.03));
			if (badge_on > 0.5 && x > 0.05 && b.y < 0.022 && b.y > -0.03 && abs(b.x) < half_w) c = (abs(b.x) > half_w - 0.005 || b.y > 0.015) ? trim : (abs(b.y - 0.002) < 0.006 ? trim : second);
			if (abs(x + 0.004) < 0.016 && abs(z) > 0.125 && y < 1.34) c = second;
		}
	} else if (y > hem) {
		c = shorts;
		if (y > 1.014) c = mix(shorts, shirt, 0.6);
		else if (suit < 0.5 && abs(x + 0.002) < 0.019 && abs(z) > 0.125) c = shirt;
		else if (suit < 0.5 && y < hem + 0.022) c = trim;
	} else if (y > 0.455) {
		c = flesh; rough = 0.62;
	} else if (y > 0.094) {
		c = (abs(y - 0.434) < 0.012 || abs(y - 0.4) < 0.007) ? trim : socks;
		rough = 0.9;
	} else if (y > 0.02) {
		c = boot;
		if (abs(y - 0.05 - x * 0.12) < 0.009 && x > -0.04 && x < 0.11) c = dot(boot, vec3(0.33)) > 0.4 ? vec3(0.03, 0.35, 0.75) : vec3(0.85);
		if (y < 0.032) c *= 0.45; // نعل
		rough = 0.35;
	} else {
		c = vec3(0.03); rough = 0.5;
	}
	float natural = 0.0;
	if (abs(rough - 0.62) < 0.001) { // جلد
		vec3 q = vec3(z, y, x);
		float pore = fract(sin(dot(floor(q * 420.0), vec3(12.99, 78.23, 37.71))) * 43758.5);
		float tone = sin(q.x * 47.0 + sin(q.y * 31.0)) * sin(q.y * 53.0 + q.z * 41.0);
		c *= 0.985 + pore * 0.03;
		c = mix(c, c * vec3(1.06, 0.95, 0.92), clamp(tone, 0.0, 1.0) * 0.2);
		rough = 0.74;
		natural = 1.0;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = mix(0.35, 0.22, natural);
	RIM = (y < wrist_y + 0.03 && COLOR.r > 0.5) ? 0.0 : mix(0.4, 0.15, natural); // حرف منور بيفصل اللاعب عن النجيلة
	RIM_TINT = mix(0.35, 0.8, natural);
	EMISSION = c * mix(0.07, 0.065, natural); // نور تعبئة من الكشافات
}
"""
static var _kit: Shader
static var _skins := {}
var _skel: Skeleton3D
var _bones: Array[Node3D] = []
var _j := {}
const SKIN_AVG := [Vector3(0.894, 0.686, 0.561), Vector3(0.365, 0.231, 0.165), Vector3(0.816, 0.655, 0.553)]
const CUT := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec3 tone : source_color = vec3(1.0);
uniform float dye = 0.0; // الشعر والحواجب بيتصبغوا باللون المختار
void fragment() {
	vec4 t = texture(tex, UV);
	float lum = dot(t.rgb, vec3(0.3, 0.6, 0.1));
	ALBEDO = mix(t.rgb, tone * (0.45 + lum * 3.0), dye);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
}
"""
static var _cut: Shader
var _cloth: ShaderMaterial
var _flutter := 0.0
var hero := false # مجسم بشري كامل للقايمة والمقابلات واللقطات القريبة
var _skip := 0.0
var watch := Vector3.INF # مكان الكورة: اللاعب بيبص عليها
var _look := 0.0
var _trap := 0.0

## استلام: رجل بتمتص الكورة وجسمه بيميل ودراعينه بيتفتحوا
func trap() -> void:
	_trap = 0.32
var lite := false # نفس المجسم بس أخف، للاعيبة جوه الماتش

func _wear(part: String, variant: int, tex: String, tone := Color.WHITE, dye := 0.0) -> void:
	if _cut == null:
		_cut = Shader.new()
		_cut.code = CUT
	var m := ShaderMaterial.new()
	m.shader = _cut
	m.set_shader_parameter("tex", load("res://art/human/" + tex))
	m.set_shader_parameter("tone", tone)
	m.set_shader_parameter("dye", dye)
	var mi := MeshInstance3D.new()
	var light := lite and part != "brow" and not part.begins_with("hair")
	mi.mesh = load("res://models/%s_%d_%s.res" % ["lo" if light else "hero", variant, part])
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3(-2, -0.8, -2), Vector3(4, 4, 4))
	if part == "eyes" or part == "brow": # تفاصيل متتشافش من بعيد
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if lite:
			mi.visibility_range_end = 26.0
	_skel.add_child(mi)
	mi.skin = _skins[variant]

const PARENTS := [-1, 0, 13, 0, 0, 3, 4, 5, 6, 1, 1, 9, 10, 1, 11, 12, 7, 8]

static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

## detail: المدرب والمقابلات (بدلة كاملة)
func build(shirt: Color, shorts: Color, detail := false, second := Color.WHITE, pattern := 0) -> void:
	var rng := RandomNumberGenerator.new() # كل اسم له شكل ثابت
	rng.seed = str(data.name).hash() if data.has("name") else randi()
	var pick := rng.randi() % 6
	var skin: Color = [Color("#e8b48e"), Color("#dba179"), Color("#cc9166"), Color("#a9714a"), Color("#80502f"), Color("#5a3822")][pick]
	var hair: Color = [Color("#14100e"), Color("#3b2416"), Color("#8a6428"), Color("#1d1612"), Color("#c9a45c")][rng.randi() % 5]
	# الشكل اللي اللاعب اختاره لنفسه (لاعبي، ومدربي، وحكمي)
	var look: Dictionary = data.get("look", Game.settings.look if data.has("me") else {})
	if look:
		pick = clampi(int(look.skin), 0, 5)
		skin = Color(Appearance.SKIN[pick])
		hair = Color(Appearance.HAIR[clampi(int(look.hair), 0, 4)])
	var variant := 1 if pick >= 4 else (2 if rng.randf() < 0.2 and not look else 0)
	if pick >= 3 and not look:
		hair = Color("#14100e")
	var trim := Color("#ffffff") if shirt.get_luminance() < 0.6 else Color("#16213a")
	var mesh: ArrayMesh = load("res://models/body_%d.res" % variant)
	_j = mesh.get_meta("joints")
	var spine_at := Vector3(0, _j.spine, 0)
	var neck := _v(_j.neck)
	_body = _pivot(self, Vector3.ZERO)
	var spine := _pivot(_body, spine_at)
	_chest = _pivot(spine, -spine_at)
	_neck = _pivot(_chest, neck)
	_head = _pivot(_neck, _v(_j.head) - neck)
	var hips: Array[Node3D] = []
	var shoulders: Array[Node3D] = []
	for s in [-1.0, 1.0]:
		var m := Vector3(1, 1, s)
		var hip := _pivot(_body, _v(_j.hip) * m)
		var knee := _pivot(hip, (_v(_j.knee) - _v(_j.hip)) * m)
		var ankle := _pivot(knee, (_v(_j.ankle) - _v(_j.knee)) * m)
		var shoulder := _pivot(_chest, _v(_j.shoulder) * m)
		shoulder.rotation.x = -0.14 * s
		var elbow := _pivot(shoulder, (_v(_j.elbow) - _v(_j.shoulder)) * m)
		var hand := _pivot(elbow, (_v(_j.wrist) - _v(_j.elbow)) * m)
		var toe := _pivot(ankle, (_v(_j.toe) - _v(_j.ankle)) * m)
		_hands.append(hand)
		_toes.append(toe)
		_legs.append(hip)
		_knees.append(knee)
		_feet.append(ankle)
		_arms.append(shoulder)
		_elbows.append(elbow)
	_bones = [_body, spine, _head, _legs[0], _legs[1], _knees[0], _knees[1], _feet[0], _feet[1], _arms[0], _arms[1], _elbows[0], _elbows[1],
		_neck, _hands[0], _hands[1], _toes[0], _toes[1]]
	_skel = Skeleton3D.new()
	add_child(_skel)
	var keys := ["", "", "head", "hip", "hip", "knee", "knee", "ankle", "ankle", "shoulder", "shoulder", "elbow", "elbow", "neck", "wrist", "wrist", "toe", "toe"]
	var left := [3, 5, 7, 9, 11, 14, 16] # z بالسالب
	var at: Array[Vector3] = []
	for i in _bones.size():
		var global := spine_at if i == 1 else Vector3.ZERO
		if keys[i] != "":
			global = _v(_j[keys[i]]) * Vector3(1, 1, -1.0 if i in left else 1.0)
		at.append(global)
		_skel.add_bone("b%d" % i)
	for i in _bones.size():
		_skel.set_bone_parent(i, PARENTS[i])
		var rest := Transform3D(Basis(), at[i] - (at[PARENTS[i]] if i > 0 else Vector3.ZERO))
		_skel.set_bone_rest(i, rest)
		_skel.set_bone_pose_position(i, rest.origin)
	if _kit == null:
		_kit = Shader.new()
		_kit.code = KIT
	var kit := ShaderMaterial.new()
	kit.shader = _kit
	_cloth = kit
	var suit := detail
	var boot: Color = Color("#141414") if detail else [Color("#141414"), Color("#f4f4f4"), Color("#f4f4f4"), Color("#f4f4f4"), Color("#12d6e8"), Color("#ff5a1f")][randi() % 6]
	var values := {"shirt": shirt, "second": second, "shorts": shorts, "socks": shirt, "trim": trim, "boot": boot, "skin": skin, "hair": hair,
		"glove": Color("#f4f4f4"), "pattern": pattern, "sleeve": 0.52 if detail or keeper else 0.19, "hem": 0.094 if suit else 0.555,
		"gloves": 1.0 if keeper else 0.0, "suit": 1.0 if suit else 0.0, "beard": Appearance.BEARD[clampi(int(look.beard), 0, 2)] if look else [0.0, 0.0, 0.2, 0.35, 0.8][rng.randi() % 5],
		"eye_at": _v(_j.eye), "mouth_at": _v(_j.mouth), "shoulder_y": _j.shoulder[1], "neck_y": _j.neck[1], "wrist_y": _j.wrist[1], "shoulder_z": absf(_j.shoulder[2]) - 0.012}
	for k in values:
		kit.set_shader_parameter(k, values[k])
	var gain: Vector3 = Vector3(skin.r, skin.g, skin.b) / SKIN_AVG[variant]
	kit.set_shader_parameter("skin_map", load("res://art/human/skin_%d.jpg" % variant))
	kit.set_shader_parameter("skin_gain", Vector3(pow(gain.x, 2.2), pow(gain.y, 2.2), pow(gain.z, 2.2)))
	kit.set_shader_parameter("brows", 0.0 if hero else 1.0)
	var body := MeshInstance3D.new()
	body.mesh = load("res://models/%s_%d_%s.res" % ["lo" if lite else "hero", variant, "bare" if detail else "kit"]) if hero else mesh
	body.material_override = kit
	body.custom_aabb = AABB(Vector3(-2, -0.8, -2), Vector3(4, 4, 4))
	_skel.add_child(body)
	if not _skins.has(variant):
		_skins[variant] = _skel.create_skin_from_rest_transforms()
	body.skin = _skins[variant]
	if hero:
		if detail: # البدلة والجزمة بقماشهم الحقيقي
			_wear("suit", variant, "suit.png")
			_wear("shoes", variant, "shoes.png")
		_wear("eyes", variant, "eyes.png")
		_wear("brow", variant, "brow.png", hair, 1.0)
	var style := clampi(int(look.style), 0, 4) if look else rng.randi() % (5 if detail else 8) # 4 حليق، 5 خفيف، 6 كيرلي عالي، 7 توكة
	if style >= 5:
		_extra_hair(style, variant, hair, skin)
	if style < 4 and hero:
		_wear("hair%d" % style, variant, "hair%d.png" % style, hair, 1.0)
	if style < 4:
		var hm := StandardMaterial3D.new()
		hm.albedo_color = hair if style != 2 else hair.lerp(skin, 0.4)
		hm.roughness = 0.85
		hm.cull_mode = BaseMaterial3D.CULL_DISABLED
		var top := MeshInstance3D.new()
		top.mesh = load("res://models/hair_%d_%d.res" % [variant, style])
		top.material_override = hm
		_head.add_child(top)
	if not detail:
		var tall := randf_range(0.95, 1.07)
		var wide := tall * randf_range(0.95, 1.06)
		scale = Vector3(wide, tall, wide)
	if look:
		var h: float = Appearance.HEIGHT[clampi(int(look.height), 0, 4)]
		scale = Vector3.ONE * h
		if look.get("glasses", false):
			_glasses()

## قصات زيادة: خفيف (حلاقة ماكينة)، كيرلي عالي، توكة
func _extra_hair(style: int, variant: int, hair: Color, skin: Color) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = hair.lerp(skin, 0.45) if style == 5 else hair
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cap := MeshInstance3D.new()
	cap.mesh = load("res://models/hair_%d_0.res" % variant)
	cap.material_override = m
	_head.add_child(cap)
	if style == 5:
		return
	if style == 6: # كيرلي: خصل صغيرة كتير فوق الطبقة، كلها مجسم واحد
		var curls := MeshInstance3D.new()
		curls.mesh = _curls(variant, cap.mesh)
		curls.material_override = m
		_head.add_child(curls)
		return
	var box: AABB = cap.mesh.get_aabb()
	var bun := MeshInstance3D.new()
	bun.mesh = _sphere(0.036)
	bun.material_override = m
	bun.position = Vector3(box.position.x + 0.01, box.end.y - 0.03, 0)
	_head.add_child(bun)

static func _curls(variant: int, cap: Mesh) -> ArrayMesh:
	var key := "curls%d" % variant
	if _cache.has(key):
		return _cache[key]
	var box := cap.get_aabb()
	var tiny := SphereMesh.new()
	tiny.radius = 0.014
	tiny.height = 0.028
	tiny.radial_segments = 6
	tiny.rings = 3
	var st := SurfaceTool.new()
	var used: Array[Vector3] = []
	for v in (cap.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		if v.y < box.end.y - box.size.y * 0.42 or used.any(func(u): return u.distance_to(v) < 0.017):
			continue
		used.append(v)
		st.append_from(tiny, 0, Transform3D(Basis(), v + Vector3(0, 0.005, 0)))
	_cache[key] = st.commit()
	return _cache[key]

static var _crests := {}

## شعار النادي على الصدر والراعي الحالي تحته
func brand(club: String, colour: String, kit: Color) -> void:
	if not _crests.has(club) or not is_instance_valid(_crests[club]):
		var vp := SubViewport.new()
		vp.size = Vector2i(128, 128)
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		vp.add_child(Crest.make(club, colour, 128))
		Game.add_child(vp)
		_crests[club] = vp
	var q := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.062, 0.062)
	q.mesh = quad
	var m := StandardMaterial3D.new()
	m.albedo_texture = _crests[club].get_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material_override = m
	q.position = Vector3(_j.front + 0.03, 1.375, 0.068)
	q.rotation.y = PI / 2
	q.visibility_range_end = 30.0
	_chest.add_child(q)
	if _cloth:
		_cloth.set_shader_parameter("badge_on", 0.0)
	var names: Array = Sponsors.for_club(club)
	var owned: Dictionary = Sponsors.deal("main") if Sponsors._owned(club) else {}
	if owned or not names.is_empty():
		var l := Label3D.new()
		l.text = str(owned.name if owned else names[0])
		l.font = load("res://fonts/bold.tres")
		l.font_size = 48
		l.outline_size = 8
		l.pixel_size = minf(0.0011, 0.2 / maxf(1.0, l.text.length() * 27.0))
		l.modulate = Color("#14213d") if kit.get_luminance() > 0.55 else Color.WHITE
		l.outline_modulate = Color.WHITE if kit.get_luminance() > 0.55 else Color("#10131f")
		l.position = Vector3(_j.front + 0.036, 1.27, 0)
		l.rotation.y = PI / 2
		l.visibility_range_end = 30.0
		_chest.add_child(l)

func _glasses() -> void:
	var eye := _v(_j.eye)
	var at := eye - _v(_j.head) + Vector3(0.022, 0.0, 0)
	for s in [-1.0, 1.0]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.021
		ring.outer_radius = 0.027
		var mi := _part(_head, ring, Color("#111111"), Vector3(at.x, at.y, s * eye.z))
		mi.rotation.z = PI / 2
	_part(_head, _cube(Vector3(0.008, 0.008, eye.z * 2.0 - 0.042)), Color("#111111"), at)

## العضم بيمشي ورا المفاصل اللي الحركة بتلفها
func _process(delta: float) -> void:
	if _skel == null:
		return
	# اللاعيبة البعيدة عن الكاميرا عظمها يتحدّث نص المرات (تحديث العظم أتقل حاجة على الموبايل)
	if lite:
		_skip += delta
		var cam := get_viewport().get_camera_3d()
		var far := cam != null and cam.global_position.distance_squared_to(global_position) > (900.0 if Game.lite_level() < 2 else 144.0)
		if far and (Engine.get_process_frames() + get_index()) % 2 == 0:
			return
		delta = _skip
		_skip = 0.0
	if _cloth:
		var f := snappedf(smoothstep(1.5, 7.0, vel.length()), 0.1)
		if f != _flutter:
			_flutter = f
			_cloth.set_shader_parameter("flutter", f)
	var mix := 1.0 - exp(-delta * (48.0 if _mw > 0.5 or _kick > 0.0 else 30.0)) # بيلين الانتقال بين الحركات
	for i in _bones.size():
		_skel.set_bone_pose_rotation(i, _skel.get_bone_pose_rotation(i).slerp(_bones[i].quaternion, mix))
	_skel.set_bone_pose_position(0, _body.position)

## بندمج قطع كل مفصل في مجسم واحد عشان الموبايل يرسم أسرع
func _merge(node: Node3D) -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var index := PackedInt32Array()
	var shadowed := false
	for c in node.get_children():
		if not c is MeshInstance3D:
			_merge(c)
			continue
		var arr: Array = c.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var own = arr[Mesh.ARRAY_COLOR]
		var flat: Color = Color.WHITE if c.material_override == vmat() else c.material_override.albedo_color
		var tr: Transform3D = c.transform
		var nb := tr.basis.inverse().transposed()
		var base := verts.size()
		for i in v.size():
			verts.append(tr * v[i])
			norms.append((nb * nr[i]).normalized())
			cols.append(own[i] if c.material_override == vmat() and own != null else flat)
		var idx = arr[Mesh.ARRAY_INDEX]
		if idx == null or idx.size() == 0:
			for i in v.size():
				index.append(base + i)
		else:
			for i in idx:
				index.append(base + i)
		if c.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			shadowed = true
		node.remove_child(c)
		c.free()
	if verts.is_empty():
		return
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = norms
	out[Mesh.ARRAY_COLOR] = cols
	out[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	_lp(node, mesh, Vector3.ZERO, shadowed)

func number(n: int, col: Color) -> void:
	var l := Label3D.new()
	l.text = str(n)
	l.font_size = 64
	l.pixel_size = 0.0034
	l.modulate = col
	l.outline_size = 0
	l.visibility_range_end = 48.0
	l.position = Vector3(_j.back - 0.032, 1.29, 0)
	l.font = load("res://fonts/bold.tres")
	l.rotation.y = -PI / 2
	_chest.add_child(l)

## اسم اللاعب على ضهر الفانلة وشارة الكابتن
func shirt_name(n: String, col: Color) -> void:
	var l := Label3D.new()
	l.text = PreMatch.surname(n).to_upper()
	l.font = load("res://fonts/bold.tres")
	l.font_size = 40
	l.pixel_size = 0.0017 * minf(1.0, 10.0 / maxf(l.text.length(), 1.0))
	l.modulate = col
	l.outline_size = 0
	l.visibility_range_end = 30.0
	l.position = Vector3(_j.back_hi - 0.034, 1.41, 0)
	l.rotation.y = -PI / 2
	_chest.add_child(l)

func armband() -> void:
	_part(_arms[0], _capsule(0.074, 0.17), Color("#ffe14d"), Vector3(0, -0.11, 0), Vector3(1.0, 0.55, 1.0))

func act(kind: String, secs: float) -> void:
	pose = kind
	pose_t = secs

## ميدالية التتويج على الصدر
func medal(c := Color("#f2bd3a")) -> void:
	var x: float = _j.front + (0.004 if data.get("suit", false) else 0.03)
	for s in [-1.0, 1.0]:
		var band := _part(_chest, _cube(Vector3(0.008, 0.21, 0.028)), Color("#c8102e") if s < 0 else Color("#f4f4f4"), Vector3(x, 1.39, s * 0.035))
		band.rotation.x = s * 0.36
	var disc := CylinderMesh.new()
	disc.top_radius = 0.046
	disc.bottom_radius = 0.046
	disc.height = 0.014
	var m := _part(_chest, disc, c, Vector3(x + 0.008, 1.27, 0))
	m.rotation.z = PI / 2
	var gold := StandardMaterial3D.new()
	gold.albedo_color = c
	gold.metallic = 0.8
	gold.roughness = 0.25
	gold.emission_enabled = true
	gold.emission = c.darkened(0.55)
	m.material_override = gold

## المكان اللي ما بين إيديه (الكاس بيتحط فيه)
func grip() -> Vector3:
	return (_hands[0].global_position + _hands[1].global_position) * 0.5

func tie(c: Color) -> void:
	_part(_chest, _cube(Vector3(0.012, 0.26, 0.045)), c, Vector3(_j.front + 0.004, 1.34, 0))

func _pose(delta: float) -> void:
	pose_t -= delta
	var beat := sin(_t * 4.0)
	match pose:
		"point": # إيد بتشاور وإيد عند البق
			_arms[1].rotation = Vector3(-0.25 + beat * 0.25, 0, 1.55)
			_elbows[1].rotation.z = 0.1 + maxf(0.0, beat) * 0.6
			_arms[0].rotation = Vector3(0.35, 0, 1.15)
			_elbows[0].rotation.z = 2.1
			_head.rotation.z = beat * 0.08
		"fist":
			_t += delta * 3.0
			var up := maxf(0.0, sin(_t * 2.0))
			_arms[1].rotation = Vector3(-0.2, 0, 0.9 + up * 1.6)
			_elbows[1].rotation.z = 2.0 - up * 1.3
			_arms[0].rotation = Vector3(0.3, 0, 0.6)
			_elbows[0].rotation.z = 1.9
			_body.position.y = up * 0.14
			_body.rotation.z = -0.06
		"jump":
			_t += delta * 3.0
			for i in 2:
				_arms[i].rotation = Vector3(0.45 if i == 0 else -0.45, 0, 2.75)
				_elbows[i].rotation.z = 0.3 + absf(beat) * 0.3
			_body.position.y = absf(sin(_t * 2.0)) * 0.3
		"clap":
			_t += delta * 4.0
			for i in 2:
				var gap := 0.05 + absf(sin(_t * 2.5)) * 0.3
				_arms[i].rotation = Vector3(-gap if i == 0 else gap, 0, 1.5)
				_elbows[i].rotation.z = 0.7
		"shake": # الإيد اليمين قدام بتهز، والشمال بتطبطب
			_t += delta * 2.0
			var pump := sin(_t * 5.0) * 0.09
			_arms[1].rotation = Vector3(0.0, 0, 0.75 + pump)
			_elbows[1].rotation.z = 0.75 - pump
			_arms[0].rotation = Vector3(-0.12, 0, 0.9)
			_elbows[0].rotation.z = 0.9
			_head.rotation.z = -0.06 + pump * 0.4
			_body.position.y = 0.0
		"angry": # بيهز راسه ويرمي إيديه
			_t += delta * 3.0
			var throw := maxf(0.0, sin(_t * 1.7))
			for i in 2:
				_arms[i].rotation = Vector3((0.5 if i == 0 else -0.5) * throw, 0, 0.5 + throw * 1.5)
				_elbows[i].rotation.z = 2.3 - throw * 1.6
			_head.rotation = Vector3(0, sin(_t * 5.0) * 0.45, -0.15)
			_chest.get_parent().rotation.z = -0.18 * (1.0 - throw)
			_body.position.y = -0.03
		"despair": # إيديه على راسه بعد هدف في مرماه
			for i in 2:
				_arms[i].rotation = Vector3(0.75 if i == 0 else -0.75, 0, 2.0)
				_elbows[i].rotation.z = 2.4
				_hands[i].rotation.z = 0.5
			_head.rotation.z = -0.3
		"victory": # دراعين لفوق على شكل V وبيهزهم
			_t += delta * 2.0
			var pump := sin(_t * 3.0)
			for i in 2:
				_arms[i].rotation = Vector3((-0.42 if i == 0 else 0.42), 0, 2.55 + pump * 0.18)
				_elbows[i].rotation.z = 0.25 + maxf(0.0, -pump) * 0.5
			_head.rotation.z = 0.16
			_body.position.y = maxf(0.0, pump) * 0.09
		"kneel": # راكع على ركبة قدام في صورة التتويج وإيده بتشاور
			_t += delta * 2.0
			_legs[0].rotation = Vector3(0, 0, 1.5)
			_knees[0].rotation.z = -1.55
			_feet[0].rotation.z = 0.05
			_legs[1].rotation = Vector3(0, 0, 0.0)
			_knees[1].rotation.z = -1.62
			_feet[1].rotation.z = -0.55
			_body.position.y = -0.45
			var up := maxf(0.0, sin(_t * 2.2))
			_arms[1].rotation = Vector3(0.2, 0, 0.9 + up * 1.5)
			_elbows[1].rotation.z = 1.7 - up * 1.2
			_arms[0].rotation = Vector3(-0.1, 0, 0.75)
			_elbows[0].rotation.z = 0.7
			_head.rotation.z = 0.12
		"sad":
			_head.rotation.z = -0.35
			for i in 2:
				_arms[i].rotation = Vector3(0.45 if i == 0 else -0.45, 0, 0.3)
				_elbows[i].rotation.z = 1.9

func _celebration(spine: Node3D, speed: float) -> void:
	var style: int = absi(str(data.get("name", "")).hash()) % 4
	_head.rotation.z = 0.2
	match style:
		0: # نط وإيديه لفوق
			_arms[0].rotation = Vector3(2.5, 0, sin(_t * 2.0) * 0.2)
			_arms[1].rotation = Vector3(-2.5, 0, sin(_t * 2.0) * 0.2)
			_elbows[0].rotation.z = 0.25
			_elbows[1].rotation.z = 0.25
			_body.position.y = absf(sin(_t * 2.2)) * 0.28
		1 when speed > 0.6: # الطيارة (وهو بيجري بس، واقف بتبقى شكلها وحش)
			for i in 2:
				_arms[i].rotation = Vector3(1.5 if i == 0 else -1.5, 0, 0)
				_elbows[i].rotation.z = 0.05
				_hands[i].rotation.z = 0.0
			_body.rotation.x = sin(_t * 1.4) * 0.14
			spine.rotation.z = -0.15
		2: # يقعد على ركبه ويفتح إيديه
			if speed > 0.6:
				_arms[0].rotation = Vector3(1.0, 0, 0.3)
				_arms[1].rotation = Vector3(-1.0, 0, 0.3)
			else:
				for i in 2:
					_legs[i].rotation = Vector3(0, 0, 0.12)
					_knees[i].rotation.z = -1.65
					_feet[i].rotation.z = -0.6
					_toes[i].rotation.z = 0.5
					_arms[i].rotation = Vector3(1.9 if i == 0 else -1.9, 0, 0.2)
					_elbows[i].rotation.z = 0.5
				_body.position.y = -0.46
				spine.rotation.z = 0.2
				_head.rotation.z = 0.45
		_: # صباعين للسما
			for i in 2:
				_arms[i].rotation = Vector3(0.25 if i == 0 else -0.25, 0, 2.8)
				_elbows[i].rotation.z = 0.15
				_hands[i].rotation.z = -0.3
			_head.rotation.z = 0.5

func kick() -> void:
	_kick = KICK

func skill() -> void:
	_skill = 0.45

func sit() -> void:
	_body.position.y = -0.38
	for i in 2:
		_legs[i].rotation.z = 1.5
		_knees[i].rotation.z = -1.45
		_arms[i].rotation.z = 0.35
		_elbows[i].rotation.z = 1.0

func idle(time: float, talk: bool) -> void:
	_head.rotation.z = sin(time * (7.0 if talk else 1.1)) * (0.07 if talk else 0.025)
	_head.rotation.y = sin(time * 0.7) * 0.12
	_elbows[1].rotation.z = 1.0 + (maxf(0.0, sin(time * 3.0)) * 0.7 if talk else 0.0)
	_arms[1].rotation.z = 0.35 + (maxf(0.0, sin(time * 3.0)) * 0.35 if talk else 0.0)

func _joints() -> Array:
	return _legs + _knees + _feet + _arms + _elbows + _hands + _toes + [_chest.get_parent(), _neck, _head, _body]

## حركة بشرية: خطوة بكعب ومشط، وسط وكتف عكس بعض، وكل وضع بيدخل على اللي بعده بنعومة
func animate(delta: float) -> void:
	var joints := _joints()
	if _prev.size() != joints.size():
		_prev = joints.map(func(j): return j.rotation)
	var speed := vel.length()
	var prev_t := _t
	_t = prev_t + delta * (2.2 + speed * 1.45)
	var amp := clampf(speed / 6.5, 0.0, 1.0)
	var run := clampf((speed - 2.5) / 4.0, 0.0, 1.0) # مشي → جري
	var accel := (speed - _last_speed) / maxf(delta, 0.001)
	_last_speed = speed
	_lean = lerpf(_lean, clampf(accel * 0.012, -0.12, 0.16), minf(1.0, delta * 6.0))
	var breathe := sin(_t * 0.9) * (1.0 - amp)
	var spine: Node3D = _chest.get_parent()
	for i in 2:
		var ph := _t + PI * i
		var swing := sin(ph)
		var lift := maxf(0.0, cos(ph)) # الرجل وهي راجعة لقدام
		_legs[i].rotation = Vector3(0, 0, swing * lerpf(0.5, 0.95, run) * amp + 0.12 * run + 0.03 * (1.0 - amp))
		_knees[i].rotation = Vector3(0, 0, -(lift * lerpf(0.9, 1.9, run) + maxf(0.0, -sin(ph + 0.6)) * 0.25) * amp - 0.07)
		_feet[i].rotation = Vector3(0, 0, (swing * 0.28 - lift * 0.35) * amp + 0.04)
		_arms[i].rotation = Vector3((0.14 if i == 0 else -0.14), 0, -swing * lerpf(0.45, 0.95, run) * amp + 0.05 * breathe)
		_elbows[i].rotation = Vector3(0, 0, 0.22 + amp * lerpf(0.35, 1.25, run) + maxf(0.0, -swing) * 0.35 * amp)
		_hands[i].rotation = Vector3(0, 0, 0.12 - swing * 0.22 * amp + 0.06 * sin(_t * 0.7 + i) * (1.0 - amp))
		_toes[i].rotation = Vector3(0, 0, maxf(0.0, -swing) * maxf(0.0, -cos(ph) + 0.4) * 0.55 * amp) # دفعة المشط
	# لو بيرجع بضهره أو بيتحرك بالجنب: الخطوة بتتعكس أو الرجل بتفتح
	if speed > 0.4:
		var go := vel / speed
		var fwd := go.dot(facing)
		var lat := go.dot(Vector3(-facing.z, 0, facing.x))
		for i in 2:
			_legs[i].rotation.z *= clampf(fwd, -0.65, 1.0) if absf(fwd) > 0.25 else 0.25
			_legs[i].rotation.x = -lat * maxf(0.0, sin(_t + PI * i)) * 0.45 * amp + (-0.06 if i == 0 else 0.06) * absf(lat)
			if fwd < -0.25:
				_arms[i].rotation.x += (0.25 if i == 0 else -0.25) * amp
				_knees[i].rotation.z *= 0.75 # رجوع بالضهر: خطوة أقصر
			if absf(lat) > 0.5: # حركة بالجنب: ركب متنية وإيدين مفرودين للتوازن
				_knees[i].rotation.z -= 0.22 * absf(lat) * amp
				_arms[i].rotation.x += (0.28 if i == 0 else -0.28) * absf(lat) * amp
		if fwd < -0.25:
			_lean = minf(_lean, -0.04)
	spine.rotation = Vector3(0, sin(_t) * 0.16 * amp, -(0.05 + 0.13 * run) * amp - _lean + 0.012 * breathe)
	_head.rotation = Vector3(0, -sin(_t) * 0.12 * amp + sin(_t * 0.23) * 0.2 * (1.0 - amp), (0.05 + 0.08 * run) * amp)
	_body.rotation = Vector3(0, -sin(_t) * 0.07 * amp, -_lean * 0.5)
	_body.position = Vector3(0, (absf(cos(_t)) * lerpf(0.025, 0.075, run) - 0.02 * run) * amp + 0.004 * breathe, 0)
	var still := 1.0 - clampf(speed / 1.2, 0.0, 1.0)
	if still > 0.0: # واقف: وقفة استعداد وبينقل وزنه من رجل لرجل
		var sway := sin(_t * 0.6 + home.x)
		for i in 2:
			var flex := (0.12 + 0.06 * sway * (1 if i == 0 else -1)) * still
			_legs[i].rotation += Vector3((-0.05 if i == 0 else 0.05) * still, 0, flex * 0.6)
			_knees[i].rotation.z -= flex * 1.2
			_feet[i].rotation.z += flex * 0.6
			_elbows[i].rotation.z += 0.25 * still
		_body.position += Vector3(0, -0.018 * still, 0.018 * sway * still)
	var sprint := clampf((speed - 5.6) / 2.0, 0.0, 1.0)
	if sprint > 0.0: # سبرنت: ميل لقدام وركب عالية ودراعين أقوى
		spine.rotation.z -= 0.14 * sprint
		_head.rotation.z += 0.1 * sprint
		for i in 2:
			_arms[i].rotation.z *= 1.0 + 0.28 * sprint
			_elbows[i].rotation.z += 0.3 * sprint
			_knees[i].rotation.z *= 1.0 + 0.12 * sprint
	var quick := 18.0
	if _kick > 0.0: # مرجحة للخلف، ضربة، ومتابعة
		_kick -= delta
		var k := clampf(1.0 - _kick / KICK, 0.0, 1.0)
		var hip := lerpf(0.0, -0.75, k / 0.3) if k < 0.3 else (lerpf(-0.75, 1.35, (k - 0.3) / 0.35) if k < 0.65 else lerpf(1.35, 0.3, (k - 0.65) / 0.35))
		_legs[1].rotation.z = hip
		_knees[1].rotation.z = -1.5 * clampf(1.0 - absf(k - 0.3) / 0.3, 0.0, 1.0) - 0.1
		_feet[1].rotation.z = -0.5
		_legs[0].rotation.z = 0.12
		_knees[0].rotation.z = -0.28
		spine.rotation = Vector3(0, lerpf(-0.3, 0.45, k), 0.1 - 0.3 * k)
		_arms[0].rotation = Vector3(0.9, 0, 0.3)
		_arms[1].rotation = Vector3(-0.5, 0, -0.5)
		quick = 32.0
	if _trap > 0.0 and _kick <= 0.0:
		_trap -= delta
		var soft := sin(clampf(_trap / 0.32, 0.0, 1.0) * PI)
		_legs[1].rotation.z += 0.65 * soft
		_knees[1].rotation.z -= 0.5 * soft
		_feet[1].rotation.z += 0.35 * soft
		spine.rotation.z -= 0.18 * soft
		_arms[0].rotation.x += 0.45 * soft
		_arms[1].rotation.x -= 0.45 * soft
		_head.rotation.z -= 0.25 * soft
		quick = 28.0
	if still > 0.6 and energy < 45.0 and not keeper and pose_t <= 0.0 and cheer <= 0.0: # تعبان: إيديه على ركبه
		spine.rotation.z = -0.55 + 0.05 * sin(_t * 2.6)
		_head.rotation.z = 0.25
		for i in 2:
			_legs[i].rotation = Vector3((-0.08 if i == 0 else 0.08), 0, 0.3)
			_knees[i].rotation.z = -0.55
			_feet[i].rotation.z = 0.25
			_arms[i].rotation = Vector3(0, 0, 0.75)
			_elbows[i].rotation.z = 0.1
		_body.position.y = -0.07
	if keeper and still > 0.0 and _dive <= 0.0: # الحارس مستعد
		for i in 2:
			_legs[i].rotation += Vector3((-0.12 if i == 0 else 0.12) * still, 0, 0.3 * still)
			_knees[i].rotation.z -= 0.55 * still
			_feet[i].rotation.z += 0.25 * still
			_arms[i].rotation = Vector3((0.35 if i == 0 else -0.35) * still, 0, 0.45 * still)
			_elbows[i].rotation.z = lerpf(_elbows[i].rotation.z, 1.1, still)
			_hands[i].rotation.z = 0.5 * still
		_body.position.y -= 0.09 * still
		_body.position.y += absf(sin(_t * 2.4)) * 0.045 * still # نطة خفيفة على المشط وهو مستني التسديدة
		_body.position.z += sin(_t * 1.2) * 0.05 * still
		spine.rotation.z -= 0.18 * still
	if cheer > 0.0: # احتفال: كل لاعب له طريقته
		cheer -= delta
		_t += delta * 3.0
		_celebration(spine, speed)
	var yaw := atan2(-facing.z, facing.x)
	var turn := wrapf(yaw - rotation.y, -PI, PI)
	_turn = lerpf(_turn, turn, minf(1.0, delta * 9.0))
	var bank := 0.0
	if _dive <= 0.0 and _fall <= 0.0 and _slide <= 0.0 and pose_t <= 0.0:
		# الصدر والراس بيسبقوا ناحية الاتجاه الجديد، والجسم كله بيميل جوه اللفة
		spine.rotation.y += clampf(_turn * 0.55, -0.65, 0.65)
		_head.rotation.y += clampf(_turn * 0.45, -0.6, 0.6)
		bank = clampf(_turn * speed * 0.085, -0.3, 0.3)
		_body.rotation.x = -bank
		for i in 2:
			_arms[i].rotation.x += absf(bank) * (0.9 if i == 0 else -0.9) # الدراعين بيفتحوا للتوازن
			_legs[i].rotation.x += bank * 0.45
	var h := minf(delta, 0.05)
	var stiff := lerpf(170.0, 90.0, run) * (2.0 if _kick > 0.0 else 1.0)
	_spin += (wrapf(yaw - rotation.y, -PI, PI) * stiff - _spin * 2.0 * sqrt(stiff) * 0.92) * h
	_spin = clampf(_spin, -13.0, 13.0)
	rotation.y = wrapf(rotation.y + _spin * h, -PI, PI)
	if hold_up > 0.0:
		hold_up -= delta
		for i in 2:
			_arms[i].rotation.z = 2.9
			_elbows[i].rotation.z = 0.5
	if hold_one > 0.0:
		hold_one -= delta
		_arms[1].rotation.z = 3.0
		_elbows[1].rotation.z = 0.0
	if _jump > 0.0:
		_jump -= delta
		var up := sin(clampf(1.0 - _jump / 0.55, 0.0, 1.0) * PI)
		_body.position.y = up * 0.55
		var nod := sin(clampf((0.55 - _jump) / 0.55 * 1.6 - 0.4, 0.0, 1.0) * PI) # ضربة الراس
		_head.rotation.z = 0.25 * up - 0.7 * nod
		spine.rotation.z = 0.2 * up - 0.45 * nod
		for i in 2:
			_hands[i].rotation.z = 0.35 * up
			_toes[i].rotation.z = -0.3 * up
			_knees[i].rotation.z = -0.9 * up
			_feet[i].rotation.z = -0.6 * up
			_arms[i].rotation.z = 1.2 * up
	if _slide > 0.0:
		_slide -= delta
		_body.rotation.z = 1.15
		_body.position.y = -0.3
		_legs[0].rotation.z = 0.5
		_knees[0].rotation.z = -0.1
		_legs[1].rotation.z = 0.2
		_knees[1].rotation.z = -1.3
		_arms[0].rotation = Vector3(0.8, 0, -0.8)
		_arms[1].rotation = Vector3(-0.5, 0, -0.4)
		spine.rotation.z = -0.35
	if _fall > 0.0:
		_fall -= delta
		var k := clampf((1.6 - _fall) * 5.0, 0.0, 1.0) * clampf(_fall * 3.0, 0.0, 1.0)
		_body.rotation.z = -1.5 * k
		_body.position.y = 0.18 * k
		for i in 2:
			_arms[i].rotation.z = 1.6 * k
			_knees[i].rotation.z = -(0.4 + 0.7 * i) * k
	if _dive > 0.0:
		_dive -= delta
		_dive_pose(spine)
		quick = 26.0
	if pose_t > 0.0:
		_pose(delta)
	if cup_t > 0.0: # إيديه الاتنين على الكاس
		cup_t -= delta
		for i in 2:
			var s := 1.0 if i == 0 else -1.0
			_arms[i].rotation = Vector3(s * lerpf(-0.16, 0.15, cup_up), 0, lerpf(0.62, 2.66, cup_up))
			_elbows[i].rotation = Vector3(0, 0, lerpf(1.25, 0.32, cup_up))
			_hands[i].rotation = Vector3(0, 0, 0.25)
		_head.rotation = Vector3(0, 0, 0.16 * cup_up)
		spine.rotation = Vector3(0, 0, 0.06 * cup_up)
	_neck.rotation = _head.rotation * 0.4 # الرقبة بتشارك الراس في اللفة
	_head.rotation *= 0.6
	var mix := 1.0 - exp(-quick * delta)
	for i in joints.size():
		var j: Node3D = joints[i]
		var from: Vector3 = _prev[i]
		j.rotation = Vector3(lerp_angle(from.x, j.rotation.x, mix), lerp_angle(from.y, j.rotation.y, mix), lerp_angle(from.z, j.rotation.z, mix))
		_prev[i] = j.rotation
	_mocap(delta, joints, speed, bank)
	var to := 0.0
	if watch != Vector3.INF and _dive <= 0.0 and _fall <= 0.0 and _slide <= 0.0 and pose_t <= 0.0 and cheer <= 0.0 and cup_t <= 0.0:
		var d := watch - position
		var a := wrapf(atan2(-d.z, d.x) - rotation.y, -PI, PI)
		if absf(a) < 2.4 and d.length() > 1.2: # الكورة ورا ضهره: مايلفش رقبته
			to = clampf(a, -0.95, 0.95)
	_look = lerpf(_look, to, 1.0 - exp(-delta * 7.0))
	_neck.rotate_y(_look * 0.45)
	_head.rotate_y(_look * 0.55)
	if _skill > 0.0: # مراوغة: دوران كامل (برّه التنعيم)
		_skill -= delta
		_body.rotation.y = (0.45 - _skill) / 0.45 * TAU

static func _sample(clip: Array, u: float, joint: int, loop: bool) -> Quaternion:
	var n := clip.size() / 72
	var at := fposmod(u, 1.0) * n if loop else clampf(u, 0.0, 1.0) * (n - 1)
	var a := int(at) % n
	var b := (a + 1) % n if loop else mini(a + 1, n - 1)
	var i := a * 72 + joint * 4
	var k := b * 72 + joint * 4
	var qa := Quaternion(clip[i], clip[i + 1], clip[i + 2], clip[i + 3]).normalized()
	var qb := Quaternion(clip[k], clip[k + 1], clip[k + 2], clip[k + 3]).normalized()
	return qa.slerp(qb, at - int(at))

static func _height(ys: Array, u: float, loop: bool) -> float:
	var n := ys.size()
	var at := fposmod(u, 1.0) * n if loop else clampf(u, 0.0, 1.0) * (n - 1)
	var a := int(at) % n
	var b := (a + 1) % n if loop else mini(a + 1, n - 1)
	return lerpf(ys[a], ys[b], at - int(at))

## المشي والجري والشوط من تسجيلات لاعيبة حقيقيين (CMU Motion Capture)
func _mocap(delta: float, joints: Array, speed: float, bank: float) -> void:
	var fwd := vel.dot(facing) / speed if speed > 0.1 else 1.0
	var special := _dive > 0.0 or _fall > 0.0 or _slide > 0.0 or _jump > 0.0 or pose_t > 0.0 or cheer > 0.0 or hold_up > 0.0 or hold_one > 0.0 or cup_t > 0.0
	var want := 0.0 if special else smoothstep(0.5, 1.6, speed) * clampf(absf(fwd) * 1.5 - 0.25, 0.0, 1.0) # الجنب: الحركة المحسوبة
	_mw = 0.0 if special else lerpf(_mw, want, 1.0 - exp(-delta * 8.0)) # دخول وخروج أنعم من الجري
	var jog := smoothstep(1.8, 3.6, speed)
	var fast := smoothstep(5.0, 7.6, speed)
	var size := maxf(scale.y, 0.5)
	var stride := lerpf(lerpf(MoCap.WALK_STRIDE, MoCap.JOG_STRIDE, jog), MoCap.SPRINT_STRIDE * 1.12, fast) * size
	_gait = fposmod(_gait + signf(fwd + 0.25) * speed * delta / stride, 1.0)
	var kicking := 0.0
	var k := 0.0
	if _kick > 0.0 and _dive <= 0.0 and _fall <= 0.0 and _slide <= 0.0:
		k = clampf(1.0 - _kick / KICK, 0.0, 1.0)
		kicking = minf(1.0, k * 7.0 + 0.25) * minf(1.0, (1.0 - k) * 4.0)
	if _mw < 0.02 and kicking <= 0.0:
		return
	for i in joints.size():
		var j: Node3D = joints[i]
		var q: Quaternion = j.quaternion
		if _mw >= 0.02 and not (i >= 10 and i <= 13): # الكف والمشط زي ما هم
			var m := _sample(MoCap.WALK, _gait, i, true)
			if jog > 0.0:
				m = m.slerp(_sample(MoCap.JOG, _gait, i, true), jog)
			if fast > 0.0:
				m = m.slerp(_sample(MoCap.SPRINT, _gait, i, true), fast)
			if i == 14: # الصدر بيلف ناحية الاتجاه الجديد
				m = Quaternion(Vector3.UP, clampf(_turn * 0.55, -0.65, 0.65)) * m
			elif i == 17: # والجسم بيميل جوه اللفة
				m = Quaternion(Vector3.RIGHT, -bank) * m
			q = q.slerp(m, _mw)
		if kicking > 0.0 and not (i >= 10 and i <= 13):
			q = q.slerp(_sample(MoCap.KICK, k, i, false), kicking)
		j.quaternion = q
	var w := maxf(_mw, kicking)
	var bob := lerpf(lerpf(_height(MoCap.WALK_Y, _gait, true), _height(MoCap.JOG_Y, _gait, true), jog), _height(MoCap.SPRINT_Y, _gait, true), fast)
	if kicking > 0.0:
		bob = lerpf(bob, _height(MoCap.KICK_Y, k, false), kicking)
	var hip := Vector3(0, _j.hip[1], 0) # الوسط هو محور اللفة مش القدم
	_body.position = _body.position.lerp(hip - _body.quaternion * hip + Vector3(0, bob, 0), w)

## تجهيز، طيران ناحية الكرة، نزول على الأرض، وقيام
func _dive_pose(spine: Node3D) -> void:
	var u := clampf(1.0 - _dive / DIVE, 0.0, 1.0)
	var load := clampf(1.0 - absf(u - 0.05) / 0.09, 0.0, 1.0)
	var fly := smoothstep(0.06, 0.4, u)
	var up := 1.0 - smoothstep(0.78, 1.0, u) # بيقوم
	var a := fly * up
	var prog := clampf((u - 0.06) / 0.4, 0.0, 1.0)
	position.z += _dive_shift * (prog - _dive_prog)
	_dive_prog = prog
	spine.rotation = Vector3.ZERO
	_body.rotation = Vector3.ZERO
	_body.position = Vector3.ZERO
	for i in 2:
		_legs[i].rotation = Vector3(0, 0, 0.6 * load)
		_knees[i].rotation = Vector3(0, 0, -1.2 * load)
		_feet[i].rotation = Vector3(0, 0, 0.4 * load - 0.45 * a)
		_arms[i].rotation = Vector3((-0.18 if i == 0 else 0.18), 0, 0.5)
		_elbows[i].rotation = Vector3(0, 0, 0.8)
	_body.position.y = -0.18 * load
	if _dive_mid:
		if _dive_h == 2: # نطة لفوق وإيديه فوق راسه
			_body.position.y += 0.6 * sin(clampf((u - 0.08) / 0.55, 0.0, 1.0) * PI)
			for i in 2:
				_arms[i].rotation.z = 2.9 * a + 0.5 * (1.0 - a)
				_elbows[i].rotation.z = 0.2
				_knees[i].rotation.z -= (0.2 + 0.5 * i) * a
		elif _dive_h == 0: # ينزل على ركبه ويلم الكرة
			_body.position.y += -0.42 * a
			spine.rotation.z = -0.75 * a
			for i in 2:
				_legs[i].rotation.z += (1.1 - 0.7 * i) * a
				_knees[i].rotation.z -= (1.7 + 0.2 * i) * a
				_arms[i].rotation.z = 0.5 + 0.7 * a
				_elbows[i].rotation.z = 0.5
		else: # يحضنها
			spine.rotation.z = -0.25 * a
			for i in 2:
				_arms[i].rotation.z = 0.5 + 0.8 * a
				_elbows[i].rotation.z = 0.8 + 0.8 * a
				_knees[i].rotation.z -= 0.3 * a
		return
	var roll: float = [1.52, 1.22, 0.85][_dive_h]
	var peak: float = [0.22, 0.6, 0.78][_dive_h]
	var land := smoothstep(0.5, 0.68, u)
	_body.rotation.x = roll * lerpf(1.0, 1.5 / roll, land) * a * _dive_side
	_body.position.y += lerpf(peak, 0.2, land) * a
	for i in 2:
		var far := (i == 0) == (_dive_side > 0.0) # الرجل اللي من تحت
		_legs[i].rotation = Vector3((-0.25 if i == 0 else 0.25) * a, 0, (0.35 if not far else -0.05) * a + 0.6 * load)
		_knees[i].rotation.z = -(0.9 if not far else 0.15) * a - 1.2 * load
		_arms[i].rotation = Vector3((-0.12 if i == 0 else 0.12), 0, lerpf(0.5, 2.95, a))
		_elbows[i].rotation.z = 0.12
	_head.rotation = Vector3(-0.3 * a * _dive_side, 0, 0)
