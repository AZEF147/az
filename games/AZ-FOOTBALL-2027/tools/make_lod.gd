extends SceneTree
## نسخ خفيفة من المجسم البشري للاعيبة الماتش (22 لاعب على الموبايل):
## godot --headless --path . -s tools/make_lod.gd

const TARGET := {"kit": 5200, "eyes": 300, "hair0": 600, "hair1": 600, "hair2": 500, "hair3": 600, "bare": 5000, "suit": 6000, "shoes": 1400}

func _init() -> void:
	for v in 3:
		for part in TARGET:
			_lod("res://models/hero_%d_%s.res" % [v, part], "res://models/lo_%d_%s.res" % [v, part], TARGET[part])
	quit()

func _lod(from: String, to: String, target: int) -> void:
	var mesh: ArrayMesh = load(from)
	var arr: Array = mesh.surface_get_arrays(0)
	var fmt: int = mesh.surface_get_format(0)
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, null, "", fmt)
	im.generate_lods(60.0, 60.0, [])
	var index: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for i in im.get_surface_lod_count(0):
		var next := im.get_surface_lod_indices(0, i)
		if next.size() / 3 < target * 0.7:
			break
		index = next
		if index.size() / 3 <= target:
			break
	# نشيل النقط اللي مش مستخدمة
	var total: int = arr[Mesh.ARRAY_VERTEX].size()
	var remap := {}
	var order := PackedInt32Array()
	var fresh := PackedInt32Array()
	for i in index:
		if not remap.has(i):
			remap[i] = order.size()
			order.append(i)
		fresh.append(remap[i])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for a in Mesh.ARRAY_INDEX:
		if arr[a] == null or arr[a].size() == 0:
			continue
		var src = arr[a]
		var step: int = src.size() / total
		var dst = src.duplicate()
		dst.resize(order.size() * step)
		for n in order.size():
			for k in step:
				dst[n * step + k] = src[order[n] * step + k]
		out[a] = dst
	out[Mesh.ARRAY_INDEX] = fresh
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, fmt)
	ResourceSaver.save(made, to, ResourceSaver.FLAG_COMPRESS)
	print(to.get_file(), " tris ", arr[Mesh.ARRAY_INDEX].size() / 3, " -> ", fresh.size() / 3, "  verts ", total, " -> ", order.size())
