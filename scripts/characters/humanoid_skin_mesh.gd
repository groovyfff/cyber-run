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

	# A continuous armored silhouette: pelvis-to-rib torso, inset chest plate,
	# helmet, two-piece limbs, articulated hands and forward boots.
	_add_box_part(st, skel, Vector3(0, 1.14, 0), Vector3(0.5, 0.62, 0.26), ["spine", "chest"], body)
	_add_box_part(st, skel, Vector3(0, 1.34, 0.145), Vector3(0.34, 0.28, 0.035), ["chest"], accent.darkened(0.35))
	_add_box_part(st, skel, Vector3(0, 1.67, 0.01), Vector3(0.25, 0.3, 0.22), ["head"], body.darkened(0.08))
	_add_box_part(st, skel, Vector3(0, 1.7, 0.135), Vector3(0.19, 0.055, 0.025), ["head"], accent)
	_add_box_part(st, skel, Vector3(-0.33, 1.48, 0), Vector3(0.17, 0.2, 0.19), ["shoulder_l", "chest"], body.darkened(0.1))
	_add_box_part(st, skel, Vector3(0.35, 1.5, 0), Vector3(0.2, 0.22, 0.2), ["shoulder_r", "chest"], accent.darkened(0.35))
	_add_capsule_part(st, skel, Vector3(-0.4, 1.3, 0), 0.105, 0.3, ["arm_l_u"], body)
	_add_capsule_part(st, skel, Vector3(-0.42, 1.02, 0.015), 0.09, 0.28, ["arm_l_l"], dark.lightened(0.08))
	_add_capsule_part(st, skel, Vector3(0.43, 1.31, 0.02), 0.115, 0.31, ["arm_r_u"], body)
	_add_capsule_part(st, skel, Vector3(0.45, 1.02, 0.035), 0.1, 0.29, ["arm_r_l"], dark.lightened(0.08))
	_add_box_part(st, skel, Vector3(-0.42, 0.82, 0.055), Vector3(0.11, 0.15, 0.12), ["hand_l"], accent.darkened(0.2))
	_add_box_part(st, skel, Vector3(0.45, 0.81, 0.07), Vector3(0.12, 0.16, 0.13), ["hand_r"], accent.darkened(0.15))
	_add_capsule_part(st, skel, Vector3(-0.14, 0.67, 0), 0.125, 0.43, ["leg_l_u"], body.darkened(0.05))
	_add_capsule_part(st, skel, Vector3(0.14, 0.67, 0), 0.125, 0.43, ["leg_r_u"], body.darkened(0.05))
	_add_capsule_part(st, skel, Vector3(-0.14, 0.27, 0.025), 0.105, 0.36, ["leg_l_l"], dark)
	_add_capsule_part(st, skel, Vector3(0.14, 0.27, 0.025), 0.105, 0.36, ["leg_r_l"], dark)
	_add_box_part(st, skel, Vector3(-0.14, 0.08, 0.09), Vector3(0.18, 0.12, 0.3), ["foot_l"], dark.lightened(0.05))
	_add_box_part(st, skel, Vector3(0.14, 0.08, 0.09), Vector3(0.18, 0.12, 0.3), ["foot_r"], dark.lightened(0.05))
	_add_box_part(st, skel, Vector3(0.1, 1.35, -0.16), Vector3(0.08, 0.28, 0.04), ["scarf", "chest"], accent.darkened(0.25))
	_add_box_part(st, skel, Vector3(-0.02, 1.28, -0.2), Vector3(0.06, 0.22, 0.03), ["scarf"], accent)

	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	return mesh


static func _add_capsule_part(
	st: SurfaceTool,
	skel: Skeleton3D,
	center: Vector3,
	radius: float,
	height: float,
	bones: Array,
	color: Color
) -> void:
	var segments := 8
	var half_h := height * 0.5
	var bone_indices: PackedInt32Array = PackedInt32Array()
	var bone_weights: PackedFloat32Array = PackedFloat32Array()
	for i in range(4):
		if i < bones.size():
			bone_indices.append(skel.find_bone(str(bones[i])))
			bone_weights.append(1.0 / bones.size())
		else:
			bone_indices.append(0)
			bone_weights.append(0.0)
	for ring in range(segments):
		var angle0 := float(ring) / float(segments) * TAU
		var angle1 := float(ring + 1) / float(segments) * TAU
		for y_sign in [-1.0, 1.0]:
			var p0 := center + Vector3(cos(angle0) * radius, y_sign * half_h, sin(angle0) * radius)
			var p1 := center + Vector3(cos(angle1) * radius, y_sign * half_h, sin(angle1) * radius)
			var p2 := center + Vector3(cos(angle1) * radius, -y_sign * half_h, sin(angle1) * radius)
			var p3 := center + Vector3(cos(angle0) * radius, -y_sign * half_h, sin(angle0) * radius)
			for tri in [[p0, p1, p2], [p0, p2, p3]]:
				var a: Vector3 = tri[0]
				var b: Vector3 = tri[1]
				var c: Vector3 = tri[2]
				var n: Vector3 = (b - a).cross(c - a).normalized()
				for v in tri:
					st.set_color(color)
					st.set_normal(n)
					st.set_bones(bone_indices)
					st.set_weights(bone_weights)
					st.add_vertex(v)


static func _add_box_part(
	st: SurfaceTool,
	skel: Skeleton3D,
	center: Vector3,
	size: Vector3,
	bones: Array,
	color: Color
) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var corners: Array[Vector3] = [
		center + Vector3(-hx, -hy, -hz), center + Vector3(hx, -hy, -hz),
		center + Vector3(hx, hy, -hz), center + Vector3(-hx, hy, -hz),
		center + Vector3(-hx, -hy, hz), center + Vector3(hx, -hy, hz),
		center + Vector3(hx, hy, hz), center + Vector3(-hx, hy, hz),
	]
	var faces: Array[PackedInt32Array] = [
		PackedInt32Array([0, 1, 2, 3]), PackedInt32Array([4, 5, 6, 7]),
		PackedInt32Array([0, 1, 5, 4]), PackedInt32Array([2, 3, 7, 6]),
		PackedInt32Array([1, 2, 6, 5]), PackedInt32Array([3, 0, 4, 7]),
	]
	var bone_indices: PackedInt32Array = PackedInt32Array()
	var bone_weights: PackedFloat32Array = PackedFloat32Array()
	for i in range(4):
		if i < bones.size():
			bone_indices.append(skel.find_bone(str(bones[i])))
			bone_weights.append(1.0 / bones.size())
		else:
			bone_indices.append(0)
			bone_weights.append(0.0)
	for face in faces:
		var n := _face_normal(corners, face)
		for tri in [[0, 1, 2], [0, 2, 3]]:
			for ti in tri:
				var v: Vector3 = corners[face[ti]]
				st.set_color(color)
				st.set_normal(n)
				st.set_bones(bone_indices)
				st.set_weights(bone_weights)
				st.add_vertex(v)


static func _face_normal(corners: Array[Vector3], face: PackedInt32Array) -> Vector3:
	var a: Vector3 = corners[face[0]]
	var b: Vector3 = corners[face[1]]
	var c: Vector3 = corners[face[2]]
	return (b - a).cross(c - a).normalized()
