## Modular hero builder — shared skinned skeleton + character-specific attachments.
extends RefCounted
class_name ModularHeroBuilder

const PALETTES: Dictionary = {
	"kestrel_9": {
		"body": Color(0.18, 0.2, 0.24),
		"accent": Color(0.0, 0.83, 1.0),
		"dark": Color(0.1, 0.11, 0.13),
		"visor": Color(0.0, 0.95, 1.0),
	},
	"ember_relay": {
		"body": Color(0.2, 0.08, 0.06),
		"accent": Color(1.0, 0.35, 0.1),
		"dark": Color(0.12, 0.04, 0.04),
		"visor": Color(1.0, 0.5, 0.0),
	},
	"halcyon": {
		"body": Color(0.82, 0.86, 0.9),
		"accent": Color(0.93, 0.7, 0.22),
		"dark": Color(0.05, 0.1, 0.22),
		"visor": Color(0.25, 0.7, 1.0),
	},
	"pulse_warden": {
		"body": Color(0.25, 0.2, 0.34),
		"accent": Color(0.62, 0.32, 0.95),
		"dark": Color(0.23, 0.28, 0.34),
		"visor": Color(0.78, 0.55, 1.0),
	},
	"drift_echo": {
		"body": Color(0.03, 0.12, 0.15),
		"accent": Color(0.18, 0.9, 0.86),
		"dark": Color(0.015, 0.025, 0.035),
		"visor": Color(0.45, 1.0, 0.94),
	},
	"vector_crown": {
		"body": Color(0.08, 0.24, 0.16),
		"accent": Color(0.58, 0.38, 0.16),
		"dark": Color(0.035, 0.08, 0.055),
		"visor": Color(0.55, 1.0, 0.52),
	},
}


static func build(character_id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Hero_%s" % character_id
	match character_id:
		"ember_relay": root.scale = Vector3(1.10, 1.0, 1.08)
		"halcyon": root.scale = Vector3(0.92, 1.04, 0.94)
		"pulse_warden": root.scale = Vector3(1.14, 1.0, 1.12)
		"drift_echo": root.scale = Vector3(0.86, 1.02, 0.9)
		"vector_crown": root.scale = Vector3(0.96, 1.08, 0.98)

	var skel := HumanoidSkinMesh.create_skeleton()
	skel.name = "Skeleton3D"
	root.add_child(skel)

	var palette: Dictionary = PALETTES.get(character_id, PALETTES["kestrel_9"])
	var mesh := HumanoidSkinMesh.build_body_mesh(skel, palette)
	var body := MeshInstance3D.new()
	body.name = "SkinnedBody"
	body.mesh = mesh
	# body.skin is assigned after the node enters the assembled rig tree below.
	body.material_override = _hero_material(palette)
	root.add_child(body)
	body.skeleton = body.get_path_to(skel)
	body.skin = skel.create_skin_from_rest_transforms()

	_add_character_attachments(skel, character_id, palette)

	var animator := CharacterAnimator.new()
	animator.name = "CharacterAnimator"
	animator.skeleton = skel
	root.add_child(animator)

	if character_id == "kestrel_9":
		var scarf_motion := ScarfSecondaryMotion.new()
		scarf_motion.name = "ScarfMotion"
		scarf_motion.scarf_bone = skel.find_bone("scarf")
		scarf_motion.skeleton = skel
		root.add_child(scarf_motion)

	return root


static func _hero_material(palette: Dictionary) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.WHITE
	m.vertex_color_use_as_albedo = true
	m.metallic = 0.35
	m.roughness = 0.42
	m.rim_enabled = true
	m.rim = palette.get("accent", Color.CYAN)
	m.rim_tint = 0.35
	return m


static func _attach(
	skel: Skeleton3D,
	bone: String,
	mesh: Mesh,
	color: Color,
	em: float = 0.0,
	offset: Vector3 = Vector3.ZERO
) -> void:
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skel.add_child(att)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = offset
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.4
	m.roughness = 0.35
	if em > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = em
	mi.material_override = m
	att.add_child(mi)


static func _add_character_attachments(skel: Skeleton3D, char_id: String, palette: Dictionary) -> void:
	var accent: Color = palette.get("accent", Color.CYAN)
	match char_id:
		"kestrel_9":
			_attach(skel, "shoulder_r", _module(Vector3(0.3, 0.14, 0.24), 0.2), accent, 0.8, Vector3(0.05, 0.02, 0))
			_attach(skel, "hand_l", _module(Vector3(0.14, 0.18, 0.14), 0.65), accent, 1.5, Vector3(0, -0.07, 0.02))
			_attach(skel, "hand_r", _module(Vector3(0.14, 0.18, 0.14), 0.65), accent, 1.5, Vector3(0, -0.07, 0.02))
		"ember_relay":
			_attach(skel, "arm_l_l", _module(Vector3(0.23, 0.34, 0.24), 0.78), accent.darkened(0.2), 1.0, Vector3(0, -0.12, 0))
			_attach(skel, "arm_r_l", _module(Vector3(0.23, 0.34, 0.24), 0.78), accent.darkened(0.2), 1.0, Vector3(0, -0.12, 0))
			_attach(skel, "shoulder_l", _fin(Vector3(0.09, 0.28, 0.25)), accent, 1.5, Vector3(-0.06, 0.02, -0.02))
			_attach(skel, "shoulder_r", _fin(Vector3(0.09, 0.28, 0.25)), accent, 1.5, Vector3(0.06, 0.02, -0.02))
			_attach(skel, "head", _module(Vector3(0.22, 0.07, 0.13), 0.4), palette.get("visor", accent), 3.0, Vector3(0, 0.05, 0.13))
		"halcyon":
			_attach(skel, "chest", _fin(Vector3(0.42, 0.46, 0.08)), palette.get("dark", accent), 0.2, Vector3(0, 0, -0.17))
			_attach(skel, "shoulder_l", _fin(Vector3(0.4, 0.12, 0.28)), accent, 1.0, Vector3(-0.12, 0.03, -0.06))
			_attach(skel, "shoulder_r", _fin(Vector3(0.4, 0.12, 0.28)), accent, 1.0, Vector3(0.12, 0.03, -0.06))
		"pulse_warden":
			_attach(skel, "shoulder_l", _module(Vector3(0.34, 0.23, 0.3), 0.3), accent.darkened(0.25), 1.0, Vector3(-0.05, 0, 0))
			_attach(skel, "shoulder_r", _module(Vector3(0.34, 0.23, 0.3), 0.3), accent.darkened(0.25), 1.0, Vector3(0.05, 0, 0))
			_attach(skel, "arm_l_l", _shield_mesh(0.34), accent, 2.0, Vector3(-0.19, -0.08, 0))
			_attach(skel, "head", _module(Vector3(0.23, 0.07, 0.14), 0.45), palette.get("visor", accent), 2.5, Vector3(0, 0.04, 0.13))
		"drift_echo":
			_attach(skel, "head", _fin(Vector3(0.25, 0.2, 0.16)), accent.darkened(0.3), 0.7, Vector3(0.1, 0.08, -0.02))
			_attach(skel, "chest", _module(Vector3(0.13, 0.32, 0.14), 0.85), accent, 2.5, Vector3(0.22, -0.03, -0.09))
			_attach(skel, "hip_l", _fin(Vector3(0.18, 0.38, 0.1)), accent, 1.5, Vector3(-0.12, -0.12, -0.06))
		"vector_crown":
			_attach(skel, "head", _fin(Vector3(0.08, 0.34, 0.12)), accent, 2.0, Vector3(0, 0.2, -0.02))
			_attach(skel, "head", _fin(Vector3(0.08, 0.27, 0.1)), accent, 1.8, Vector3(-0.12, 0.15, -0.01))
			_attach(skel, "head", _fin(Vector3(0.08, 0.27, 0.1)), accent, 1.8, Vector3(0.12, 0.15, -0.01))
			_attach(skel, "shoulder_l", _fin(Vector3(0.26, 0.09, 0.18)), accent, 1.2, Vector3(-0.06, 0, -0.02))
			_attach(skel, "shoulder_r", _fin(Vector3(0.26, 0.09, 0.18)), accent, 1.2, Vector3(0.06, 0, -0.02))


static func _module(size: Vector3, taper: float = 0.5) -> ArrayMesh:
	var h := size * 0.5
	var t := clampf(taper, 0.15, 0.95)
	var points: Array[Vector3] = [
		Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z),
		Vector3(h.x * t, h.y, -h.z * t), Vector3(-h.x * t, h.y, -h.z * t),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z),
		Vector3(h.x * t, h.y, h.z * t), Vector3(-h.x * t, h.y, h.z * t),
	]
	return _mesh_from_points(points)


static func _fin(size: Vector3) -> ArrayMesh:
	var h := size * 0.5
	var points: Array[Vector3] = [
		Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z),
		Vector3(h.x * 0.25, h.y, -h.z * 0.3), Vector3(-h.x * 0.25, h.y, -h.z * 0.3),
		Vector3(-h.x * 0.55, -h.y, h.z), Vector3(h.x * 0.55, -h.y, h.z),
		Vector3(0, h.y, h.z * 0.55), Vector3(0, h.y, h.z * 0.55),
	]
	return _mesh_from_points(points)


static func _shield_mesh(radius: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a0 := TAU * float(i) / 8.0
		var a1 := TAU * float(i + 1) / 8.0
		var c := Vector3.ZERO
		var p0 := Vector3(0, cos(a0) * radius, sin(a0) * radius)
		var p1 := Vector3(0, cos(a1) * radius, sin(a1) * radius)
		var n := Vector3(1, 0, 0)
		for v in [c, p0, p1]:
			st.set_normal(n)
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


static func _mesh_from_points(points: Array[Vector3]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := [[0, 1, 2, 3], [4, 7, 6, 5], [0, 4, 5, 1], [3, 2, 6, 7], [1, 5, 6, 2], [0, 3, 7, 4]]
	for face in faces:
		for ids in [[face[0], face[1], face[2]], [face[0], face[2], face[3]]]:
			var a := points[ids[0]]
			var b := points[ids[1]]
			var c := points[ids[2]]
			var n := (b - a).cross(c - a).normalized()
			for v in [a, b, c]:
				st.set_normal(n)
				st.add_vertex(v)
	return st.commit()
