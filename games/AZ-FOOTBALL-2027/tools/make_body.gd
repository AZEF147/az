extends SceneTree
## يحول body.json إلى مجسمات Godot: godot --headless --path . -s make_body.gd -- body.json
func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var tris := PackedInt32Array()
	for i in range(0, d.tris.size(), 3): # اتجاه الوجوه في Godot عكس OBJ
		tris.append_array([int(d.tris[i]), int(d.tris[i + 2]), int(d.tris[i + 1])])
	for k in d.variants.size():
		var v: Dictionary = d.variants[k]
		var pos := PackedVector3Array()
		var nrm := PackedVector3Array()
		var col := PackedColorArray()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		for i in v.pos.size() / 3:
			var p := Vector3(v.pos[i * 3], v.pos[i * 3 + 1], v.pos[i * 3 + 2])
			pos.append(p)
			nrm.append(Vector3(v.nrm[i * 3], v.nrm[i * 3 + 1], v.nrm[i * 3 + 2]))
			col.append(Color(d.mask[i * 4], d.mask[i * 4 + 1], d.mask[i * 4 + 2], d.mask[i * 4 + 3]))
			uv.append(Vector2(p.z, p.y))
			uv2.append(Vector2(p.x, 0))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pos
		arr[Mesh.ARRAY_NORMAL] = nrm
		arr[Mesh.ARRAY_COLOR] = col
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_BONES] = PackedInt32Array(d.bones)
		arr[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(d.weights)
		arr[Mesh.ARRAY_INDEX] = tris
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.set_meta("joints", v.joints)
		ResourceSaver.save(mesh, "res://models/body_%d.res" % k, ResourceSaver.FLAG_COMPRESS)
		var neck := Vector3(v.joints.neck[0], v.joints.neck[1], v.joints.neck[2])
		for s in v.hair.styles.size():
			var h: Array = v.hair.styles[s]
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_smooth_group(0)
			for i in h.size() / 3:
				st.add_vertex(Vector3(h[i * 3], h[i * 3 + 1], h[i * 3 + 2]) - neck)
			for i in range(0, v.hair.tris.size(), 3):
				for q in [0, 2, 1]:
					st.add_index(int(v.hair.tris[i + q]))
			st.generate_normals()
			ResourceSaver.save(st.commit(), "res://models/hair_%d_%d.res" % [k, s], ResourceSaver.FLAG_COMPRESS)
	quit()
