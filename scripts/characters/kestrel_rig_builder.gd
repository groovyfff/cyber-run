## Kestrel-9 production rig — Skeleton3D with bone-attached stylized meshes.
## Original IP: angular aerodynamic silhouette, charcoal/cyan, asymmetric shoulders.
extends RefCounted
class_name KestrelRigBuilder

const SCALE := 1.0

enum Bone {
	ROOT, SPINE, CHEST, HEAD,
	SHOULDER_L, ARM_L_U, ARM_L_L, HAND_L,
	SHOULDER_R, ARM_R_U, ARM_R_L, HAND_R,
	HIP_L, LEG_L_U, LEG_L_L, FOOT_L,
	HIP_R, LEG_R_U, LEG_R_L, FOOT_R,
	SCARF,
}

static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "KestrelRig"

	var skel := Skeleton3D.new()
	skel.name = "Skeleton3D"
	root.add_child(skel)

	_add_bones(skel)
	_attach_meshes(skel)

	var animator := CharacterAnimator.new()
	animator.name = "CharacterAnimator"
	animator.skeleton = skel
	root.add_child(animator)

	var scarf_motion := ScarfSecondaryMotion.new()
	scarf_motion.name = "ScarfMotion"
	scarf_motion.scarf_bone = skel.find_bone("scarf")
	scarf_motion.skeleton = skel
	root.add_child(scarf_motion)

	return root


static func _add_bones(skel: Skeleton3D) -> void:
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
		var rest := Transform3D(Basis.IDENTITY, p["pos"])
		skel.set_bone_rest(idx, rest)


static func _attach_meshes(skel: Skeleton3D) -> void:
	var charcoal := _mat(Color(0.18, 0.2, 0.24), Color(0.05, 0.06, 0.08))
	var dark := _mat(Color(0.1, 0.11, 0.13))
	var cyan := _mat(Color(0.0, 0.83, 1.0), Color(0.0, 0.83, 1.0), 1.2)
	var cyan_bright := _mat(Color(0.2, 0.95, 1.0), Color(0.0, 0.9, 1.0), 3.0)
	var gauntlet := _mat(Color(0.28, 0.3, 0.34), Color(0.0, 0.83, 1.0), 2.0)

	_attach(skel, "chest", _box(Vector3(0.52, 0.55, 0.28)), charcoal, Vector3.ZERO)
	_attach(skel, "chest", _box(Vector3(0.08, 0.5, 0.02)), cyan, Vector3(0.12, 0, 0.15))
	_attach(skel, "spine", _box(Vector3(0.38, 0.22, 0.22)), dark, Vector3.ZERO)
	_attach(skel, "head", _box(Vector3(0.34, 0.38, 0.32)), charcoal, Vector3(0, 0.05, 0))
	_attach(skel, "head", _box(Vector3(0.36, 0.06, 0.04)), cyan_bright, Vector3(0, 0.08, 0.17))
	# Asymmetric shoulders
	_attach(skel, "shoulder_l", _box(Vector3(0.14, 0.08, 0.16)), charcoal, Vector3.ZERO)
	_attach(skel, "shoulder_r", _box(Vector3(0.22, 0.12, 0.2)), charcoal, Vector3(0.02, 0, 0))
	_attach(skel, "shoulder_r", _box(Vector3(0.08, 0.04, 0.12)), cyan, Vector3(0.08, 0.04, 0))
	_attach(skel, "arm_l_u", _capsule(0.07, 0.24), charcoal, Vector3(0, -0.12, 0))
	_attach(skel, "arm_l_l", _capsule(0.06, 0.22), dark, Vector3(0, -0.11, 0))
	_attach(skel, "arm_r_u", _capsule(0.08, 0.26), charcoal, Vector3(0, -0.13, 0))
	_attach(skel, "arm_r_l", _capsule(0.07, 0.24), dark, Vector3(0, -0.12, 0))
	_attach(skel, "hand_l", _box(Vector3(0.12, 0.1, 0.14)), gauntlet, Vector3(0, -0.05, 0.02))
	_attach(skel, "hand_r", _box(Vector3(0.14, 0.11, 0.16)), gauntlet, Vector3(0, -0.05, 0.02))
	_attach(skel, "leg_l_u", _capsule(0.09, 0.26), charcoal, Vector3(0, -0.13, 0))
	_attach(skel, "leg_l_l", _capsule(0.08, 0.24), dark, Vector3(0, -0.12, 0))
	_attach(skel, "foot_l", _box(Vector3(0.14, 0.08, 0.28)), charcoal, Vector3(0, -0.04, 0.06))
	_attach(skel, "leg_r_u", _capsule(0.09, 0.26), charcoal, Vector3(0, -0.13, 0))
	_attach(skel, "leg_r_l", _capsule(0.08, 0.24), dark, Vector3(0, -0.12, 0))
	_attach(skel, "foot_r", _box(Vector3(0.14, 0.08, 0.28)), charcoal, Vector3(0, -0.04, 0.06))
	# Split scarf / coat-tail
	_attach(skel, "scarf", _box(Vector3(0.1, 0.42, 0.04)), cyan, Vector3(0, -0.18, -0.04))
	_attach(skel, "scarf", _box(Vector3(0.08, 0.32, 0.03)), cyan, Vector3(0.04, -0.42, -0.08))


static func _attach(skel: Skeleton3D, bone: String, mesh: Mesh, mat: StandardMaterial3D, offset: Vector3) -> void:
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skel.add_child(att)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = offset
	mi.material_override = mat
	att.add_child(mi)


static func _mat(color: Color, emission: Color = Color.BLACK, emission_power: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.55
	m.metallic = 0.15
	if emission_power > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_power
	return m


static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func _capsule(radius: float, height: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = height
	return c
