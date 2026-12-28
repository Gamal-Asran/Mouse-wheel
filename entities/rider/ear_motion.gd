extends RefCounted


# The imported Mixamo skin has a rigid head. Build two local morphs once
# from the ear lobes in its bind pose, leaving the GLB and skin weights intact.
static func prepare(body: MeshInstance3D) -> void:
	var arrays: Array = body.mesh.surface_get_arrays(0)
	for channel: int in range(Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_BONES):
		arrays[channel] = null
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
	var shapes: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		mesh.add_blend_shape("FoldLeft" if side < 0 else "FoldRight")
		var morph: Array = []
		morph.resize(Mesh.ARRAY_MAX)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX].duplicate()
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL].duplicate()
		var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT].duplicate()
		tangents.fill(0.0)
		var pivot: Vector3 = Vector3(side * 22, 98, 0)
		for i: int in vertices.size():
			var v: Vector3 = vertices[i]
			var weight: float = smoothstep(18, 33, side * v.x) * smoothstep(79, 102, v.y)
			if weight <= 0:
				vertices[i] = Vector3.ZERO
				normals[i] = Vector3.ZERO
				continue
			var fold: Basis = Basis(Vector3.BACK, -side * weight * 1.26)
			vertices[i] = pivot + fold * (v - pivot) - v
			normals[i] = fold * normals[i] - normals[i]
		morph[Mesh.ARRAY_VERTEX] = vertices
		morph[Mesh.ARRAY_NORMAL] = normals
		morph[Mesh.ARRAY_TANGENT] = tangents
		shapes.append(morph)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes)
	body.mesh = mesh
