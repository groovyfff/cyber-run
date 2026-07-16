## Skinned humanoid mesh — single ArrayMesh with bone weights (not BoneAttachment primitives).
extends RefCounted
class_name HumanoidSkinMesh

const BONE_NAMES: Array[String] = [
	"root", "spine", "chest", "head",
	"shoulder_l", "arm_l_u", "arm_l_l", "hand_l",
	"shoulder_r", "arm_r_u", "arm_r_l", "hand_r",
	"hip_l", "leg_l_u", "leg_l_l", "foot_l",
	"hip_r", "leg_r_u", "leg_r_l", "foot_r",
	"scarf",
]


static func create_skeleton() -> Skeleton3D:
	var skel := Skeleton3D.new()
	var poses: Array[Dictionary] = [
		{"name": "root", "parent": -1, "pos": Vector3(0, 0.9, 0)},
		{"name": "spine", "parent": 0, "pos": Vector3(0, 0.15, 0)},
		{"name": "chest", "parent": 1, "pos": Vector3(0, 0.35, 0)},
		{"name": "head", "parent": 2, "pos": Vector3(0, 0.42, 0)},
		{"name": "shoulder_l", "parent": 2, "pos": Vector3(-0.28, 0.32, 0)},
		{"name": "arm_l_u", "parent": 4, "pos": Vector3(-0.12, -0.08, 0)},
		{"name": "arm_l_l", "parent": 5, "pos": Vector3(0, -0.28, 0)},
		{"name": "hand_l", "parent": 6, "pos": Vector3(0, -0.26, 0)},
		{"name": "shoulder_r", "parent": 2, "pos": Vector3(0.32, 0.34, 0)},
		{"name": "arm_r_u", "parent": 8, "pos": Vector3(0.14, -0.1, 0)},
		{"name": "arm_r_l", "parent": 9, "pos": Vector3(0, -0.3, 0)},
		{"name": "hand_r", "parent": 10, "pos": Vector3(0, -0.28, 0.04)},
		{"name": "hip_l", "parent": 0, "pos": Vector3(-0.14, -0.05, 0)},
		{"name": "leg_l_u", "parent": 12, "pos": Vector3(0, -0.22, 0)},
		{"name": "leg_l_l", "parent": 13, "pos": Vector3(0, -0.28, 0)},
		{"name": "foot_l", "parent": 14, "pos": Vector3(0, -0.26, 0.04)},
		{"name": "hip_r", "parent": 0, "pos": Vector3(0.14, -0.05, 0)},
		{"name": "leg_r_u", "parent": 16, "pos": Vector3(0, -0.22, 0)},
		{"name": "leg_r_l", "parent": 17, "pos": Vector3(0, -0.28, 0)},
		{"name": "foot_r", "parent": 18, "pos": Vector3(0, -0.26, 0.04)},
		{"name": "scarf", "parent": 2, "pos": Vector3(0.06, 0.2, -0.12)},
	]
	for p in poses:
		var idx := skel.get_bone_count()
		skel.add_bone(p["name"])
		skel.set_bone_parent(idx, p["parent"])
		skel.set_bone_rest(idx, Transform3D(Basis.IDENTITY, p["pos"]))
	return skel


static func build_body_mesh(skel: Skeleton3D, palette: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body: Color = palette.get("body", Color(0.18, 0.2, 0.24))
	var accent: Color = palette.get("accent", Color(0.0, 0.83, 1.0))
	var dark: Color = palette.get("dark", Color(0.1, 0.11, 0.13))

	# Faceted, tapered armor volumes overlap at joints to form a continuous hero
	# silhouette without using runtime PrimitiveMesh body parts.
	_add_frustum(st, skel, Vector3(0, 0.94, 0), Vector2(0.22, 0.15), Vector2(0.28, 0.17), 0.24, ["root", "spine"], dark, 8)
	_add_frustum(st, skel, Vector3(0, 1.22, 0), Vector2(0.35, 0.17), Vector2(0.25, 0.14), 0.56, ["spine", "chest"], body, 8)
	_add_frustum(st, skel, Vector3(0, 1.34, 0.165), Vector2(0.25, 0.035), Vector2(0.19, 0.03), 0.27, ["chest"], accent.darkened(0.3), 6)
	_add_frustum(st, skel, Vector3(0, 1.68, 0.0), Vector2(0.18, 0.15), Vector2(0.155, 0.14), 0.34, ["head"], body.darkened(0.1), 8)
	_add_frustum(st, skel, Vector3(0, 1.715, 0.155), Vector2(0.145, 0.02), Vector2(0.115, 0.018), 0.065, ["head"], accent, 6)
	# Arms: armored upper shell, dark elbow bridge, luminous gauntlet.
	_add_frustum(st, skel, Vector3(-0.37, 1.35, 0), Vector2(0.115, 0.105), Vector2(0.09, 0.085), 0.36, ["arm_l_u"], body, 7)
	_add_frustum(st, skel, Vector3(0.39, 1.36, 0), Vector2(0.12, 0.11), Vector2(0.09, 0.085), 0.37, ["arm_r_u"], body, 7)
	_add_frustum(st, skel, Vector3(-0.40, 1.06, 0.015), Vector2(0.09, 0.08), Vector2(0.07, 0.065), 0.31, ["arm_l_l"], dark.lightened(0.04), 7)
	_add_frustum(st, skel, Vector3(0.42, 1.06, 0.025), Vector2(0.095, 0.085), Vector2(0.072, 0.067), 0.32, ["arm_r_l"], dark.lightened(0.04), 7)
	_add_frustum(st, skel, Vector3(-0.41, 0.86, 0.045), Vector2(0.09, 0.085), Vector2(0.075, 0.072), 0.17, ["hand_l"], accent.darkened(0.15), 6)
	_add_frustum(st, skel, Vector3(0.43, 0.85, 0.055), Vector2(0.095, 0.09), Vector2(0.078, 0.075), 0.18, ["hand_r"], accent.darkened(0.1), 6)
	# Legs use broad thigh armor and tapered shin guards with overlapping knees.
	_add_frustum(st, skel, Vector3(-0.145, 0.70, 0), Vector2(0.15, 0.13), Vector2(0.115, 0.1), 0.48, ["leg_l_u"], body.darkened(0.03), 8)
	_add_frustum(st, skel, Vector3(0.145, 0.70, 0), Vector2(0.15, 0.13), Vector2(0.115, 0.1), 0.48, ["leg_r_u"], body.darkened(0.03), 8)
	_add_frustum(st, skel, Vector3(-0.145, 0.31, 0.02), Vector2(0.115, 0.1), Vector2(0.085, 0.075), 0.39, ["leg_l_l"], dark, 8)
	_add_frustum(st, skel, Vector3(0.145, 0.31, 0.02), Vector2(0.115, 0.1), Vector2(0.085, 0.075), 0.39, ["leg_r_l"], dark, 8)
	_add_wedge(st, skel, Vector3(-0.145, 0.105, 0.09), Vector3(0.21, 0.16, 0.34), ["foot_l"], dark.lightened(0.06))
	_add_wedge(st, skel, Vector3(0.145, 0.105, 0.09), Vector3(0.21, 0.16, 0.34), ["foot_r"], dark.lightened(0.06))
	# Split tensile scarf plates, weighted to the secondary-motion bone.
	_add_wedge(st, skel, Vector3(0.08, 1.33, -0.18), Vector3(0.085, 0.34, 0.055), ["scarf", "chest"], accent.darkened(0.25))
	_add_wedge(st, skel, Vector3(-0.035, 1.27, -0.21), Vector3(0.065, 0.28, 0.045), ["scarf"], accent)

	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	return mesh


static func _add_frustum(
	st: SurfaceTool,
	skel: Skeleton3D,
	center: Vector3,
	top_radius: Vector2,
	bottom_radius: Vector2,
	height: float,
	bones: Array,
	color: Color,
	sides: int = 8
) -> void:
	var skin := _skin_arrays(skel, bones)
	var half := height * 0.5
	for side in sides:
		var a0 := TAU * float(side) / float(sides)
		var a1 := TAU * float(side + 1) / float(sides)
		var b0 := center + Vector3(cos(a0) * bottom_radius.x, -half, sin(a0) * bottom_radius.y)
		var b1 := center + Vector3(cos(a1) * bottom_radius.x, -half, sin(a1) * bottom_radius.y)
		var t0 := center + Vector3(cos(a0) * top_radius.x, half, sin(a0) * top_radius.y)
		var t1 := center + Vector3(cos(a1) * top_radius.x, half, sin(a1) * top_radius.y)
		_add_tri(st, [b0, b1, t1], color, skin)
		_add_tri(st, [b0, t1, t0], color, skin)
		_add_tri(st, [center + Vector3(0, -half, 0), b1, b0], color.darkened(0.05), skin)
		_add_tri(st, [center + Vector3(0, half, 0), t0, t1], color.lightened(0.04), skin)


static func _add_wedge(
	st: SurfaceTool,
	skel: Skeleton3D,
	center: Vector3,
	size: Vector3,
	bones: Array,
	color: Color
) -> void:
	var h := size * 0.5
	var corners: Array[Vector3] = [
		center + Vector3(-h.x, -h.y, -h.z), center + Vector3(h.x, -h.y, -h.z),
		center + Vector3(h.x * 0.72, h.y, -h.z * 0.72), center + Vector3(-h.x * 0.72, h.y, -h.z * 0.72),
		center + Vector3(-h.x, -h.y, h.z), center + Vector3(h.x, -h.y, h.z),
		center + Vector3(h.x * 0.48, h.y, h.z * 1.12), center + Vector3(-h.x * 0.48, h.y, h.z * 1.12),
	]
	var faces: Array[PackedInt32Array] = [
		PackedInt32Array([0, 1, 2, 3]), PackedInt32Array([4, 5, 6, 7]),
		PackedInt32Array([0, 1, 5, 4]), PackedInt32Array([2, 3, 7, 6]),
		PackedInt32Array([1, 2, 6, 5]), PackedInt32Array([3, 0, 4, 7]),
	]
	var skin := _skin_arrays(skel, bones)
	for face in faces:
		for tri in [[0, 1, 2], [0, 2, 3]]:
			_add_tri(st, [corners[face[tri[0]]], corners[face[tri[1]]], corners[face[tri[2]]]], color, skin)


static func _skin_arrays(skel: Skeleton3D, bones: Array) -> Array:
	var indices := PackedInt32Array()
	var weights := PackedFloat32Array()
	for i in 4:
		if i < bones.size():
			indices.append(skel.find_bone(str(bones[i])))
			weights.append(1.0 / float(bones.size()))
		else:
			indices.append(0)
			weights.append(0.0)
	return [indices, weights]


static func _add_tri(st: SurfaceTool, tri: Array, color: Color, skin: Array) -> void:
	var a: Vector3 = tri[0]
	var b: Vector3 = tri[1]
	var c: Vector3 = tri[2]
	var n := (b - a).cross(c - a).normalized()
	for v in tri:
		st.set_color(color)
		st.set_normal(n)
		st.set_bones(skin[0])
		st.set_weights(skin[1])
		st.add_vertex(v)
