extends SceneTree
## تعديل شكل المجسم لرياضي: صدر مفرود، كتاف أعرض ووسط أرفع، رقبة أقوى، وجزمة من غير صوابع.
## بيتشغل مرة واحدة بعد make_body/make_lod: godot --headless --path . -s tools/shape_body.gd

func _init() -> void:
	for v in 3:
		for name in ["hero_%d_kit" % v, "lo_%d_kit" % v, "body_%d" % v]:
			_shape("res://models/%s.res" % name)
	quit()

static func band(y: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, y) * (1.0 - smoothstep(c, d, y))

## أبعد نقطة لقدام عند ارتفاع معين، لكل شريحة عرض 3 سم
func _front(p: Array[Vector3], m: Array[Color], y: float) -> Array[float]:
	var out: Array[float] = []
	out.resize(8)
	out.fill(-1.0)
	for i in p.size():
		if absf(p[i].y - y) < 0.03 and m[i].r + m[i].g + m[i].b < 0.5 and p[i].x > 0.0:
			var j := mini(7, int(absf(p[i].z) / 0.03 + 0.5))
			out[j] = maxf(out[j], p[i].x)
	for j in 8:
		if out[j] < 0.0:
			out[j] = out[j - 1] if j > 0 else 0.08
	return out

## كل قدم بتتلف على قالب جزمة ناعم (فمفيش صوابع)
func _boots(p: Array[Vector3]) -> void:
	for side in [-1.0, 1.0]:
		var foot: Array[int] = []
		for i in p.size():
			if p[i].y < 0.105 and p[i].z * side > 0.0:
				foot.append(i)
		if foot.is_empty():
			continue
		var x0 := 9.0
		var x1 := -9.0
		var sx := 0.0
		var sz := 0.0
		for i in foot:
			x0 = minf(x0, p[i].x)
			x1 = maxf(x1, p[i].x)
			sx += p[i].x
			sz += p[i].z
		var mx := sx / foot.size()
		var mz := sz / foot.size()
		var top := 0.0
		var bottom := 0.0
		for i in foot: # ميل القدم للبرة
			top += (p[i].x - mx) * (p[i].z - mz)
			bottom += (p[i].x - mx) * (p[i].x - mx)
		var slope := top / maxf(bottom, 0.0001)
		for i in foot:
			var v := p[i]
			var u := clampf((v.x - x0) / (x1 - x0), 0.0, 1.0)
			var round_end := sqrt(maxf(0.08, 1.0 - pow(maxf(0.0, u - 0.72) / 0.29, 2.0) - pow(maxf(0.0, 0.18 - u) / 0.2, 2.0)))
			var w := 0.052 * round_end
			var h := lerpf(0.105, 0.052, smoothstep(0.3, 0.85, u)) * lerpf(1.0, round_end, 0.6)
			var zc := mz + slope * (v.x - mx)
			var d := Vector2(v.z - zc, v.y - h * 0.5)
			if d.length() < 0.001:
				continue
			var t := pow(pow(absf(d.x) / w, 3.0) + pow(absf(d.y) / (h * 0.5), 3.0), -1.0 / 3.0)
			var on := Vector3(v.x, maxf(0.0, h * 0.5 + d.y * t), zc + d.x * t)
			p[i] = v.lerp(on, 1.0 - smoothstep(0.075, 0.105, v.y))

func _shape(path: String) -> void:
	var mesh: ArrayMesh = load(path)
	var arr: Array = mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var index: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var joints: Dictionary = mesh.get_meta("joints", {})
	# لحام النقط المتكررة على فواصل الخريطة عشان مفيش شقوق
	var ids := {}
	var weld := PackedInt32Array()
	var p: Array[Vector3] = []
	var m: Array[Color] = []
	for i in pos.size():
		var key := Vector3i((pos[i] * 2000.0).round())
		if not ids.has(key):
			ids[key] = p.size()
			p.append(pos[i])
			m.append(col[i])
		weld.append(ids[key])
	var near: Array = []
	near.resize(p.size())
	for i in near.size():
		near[i] = {}
	for t in range(0, index.size(), 3):
		for k in 3:
			var a := weld[index[t + k]]
			var b := weld[index[t + (k + 1) % 3]]
			if a != b:
				near[a][b] = true
				near[b][a] = true
	var smooth := func(weight: Callable, times: int) -> void:
		var who := {}
		for i in p.size():
			var w: float = weight.call(p[i], m[i])
			if w > 0.01 and not near[i].is_empty():
				who[i] = w
		for it in times:
			var next := {}
			for i in who:
				var sum := Vector3.ZERO
				for j in near[i]:
					sum += p[j]
				next[i] = p[i].lerp(sum / near[i].size(), 0.6 * who[i])
			for i in next:
				p[i] = next[i]
	var torso := func(c: Color) -> float: return clampf(1.0 - c.r - c.g - c.b, 0.0, 1.0)
	# الصدر: قماش مفرود فوق عضلة مسطحة (بنقص أي بروز عن خط من الوسط لأعلى الصدر)
	var low := _front(p, m, 1.11)
	var high := _front(p, m, 1.44)
	for i in p.size():
		var v := p[i]
		var w: float = torso.call(m[i])
		if w < 0.3 or v.x <= 0.0 or v.y < 1.11 or v.y > 1.44:
			continue
		var t := (v.y - 1.11) / 0.33
		var k := clampf(absf(v.z) / 0.03, 0.0, 6.999)
		var j := int(k)
		var cap := lerpf(lerpf(low[j], low[j + 1], k - j), lerpf(high[j], high[j + 1], k - j), t) + 0.016 * sin(PI * t)
		if v.x > cap:
			p[i].x = lerpf(v.x, cap, clampf(w, 0.0, 1.0))
	smooth.call(func(v, c): return band(v.y, 1.08, 1.16, 1.42, 1.50) * smoothstep(0.0, 0.04, v.x) * torso.call(c), 14)
	_boots(p)
	for i in p.size():
		var v := p[i]
		var c := m[i]
		var body: float = torso.call(c) + c.g
		var side := signf(v.z)
		# وسط وحوض أرفع (راجل رياضي)
		v.z *= 1.0 - (0.07 * band(v.y, 0.62, 0.86, 1.02, 1.16) + 0.06 * band(v.y, 0.98, 1.08, 1.14, 1.26)) * clampf(body, 0.0, 1.0)
		# كتاف وضهر أعرض على شكل V، والدراع بيتحرك معاهم
		var wide := band(v.y, 1.20, 1.38, 1.52, 1.60)
		v.z *= 1.0 + 0.065 * wide * torso.call(c)
		v.z += side * 0.012 * c.r * smoothstep(0.95, 1.30, v.y)
		v.x *= 1.0 - 0.04 * band(v.y, 1.0, 1.1, 1.2, 1.3) * torso.call(c) # بطن مشدودة
		# رقبة أقوى
		var neck := band(v.y, 1.49, 1.53, 1.55, 1.59) * (1.0 - smoothstep(0.07, 0.1, absf(v.z)))
		v.z *= 1.0 + 0.12 * neck
		p[i] = v
	var n: Array[Vector3] = []
	n.resize(p.size())
	n.fill(Vector3.ZERO)
	for t in range(0, index.size(), 3):
		var a := weld[index[t]]
		var b := weld[index[t + 1]]
		var c := weld[index[t + 2]]
		var face := (p[c] - p[a]).cross(p[b] - p[a])
		n[a] += face
		n[b] += face
		n[c] += face
	var out_p := PackedVector3Array()
	var out_n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for i in pos.size():
		var w := weld[i]
		out_p.append(p[w])
		out_n.append(n[w].normalized())
		uv.append(Vector2(p[w].z, p[w].y))
		uv2.append(Vector2(p[w].x, 0))
	arr[Mesh.ARRAY_VERTEX] = out_p
	arr[Mesh.ARRAY_NORMAL] = out_n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_TANGENT] = null
	var made := ArrayMesh.new()
	var flags := 0
	if arr[Mesh.ARRAY_CUSTOM0] != null:
		flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
	if not joints.is_empty():
		made.set_meta("joints", joints)
	ResourceSaver.save(made, path, ResourceSaver.FLAG_COMPRESS)
	print(path.get_file(), " ", out_p.size())
