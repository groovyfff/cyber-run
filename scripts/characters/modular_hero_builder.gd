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
		"body": Color(0.55, 0.62, 0.72),
		"accent": Color(0.3, 0.7, 1.0),
		"dark": Color(0.25, 0.3, 0.38),
		"visor": Color(0.2, 0.5, 1.0),
	},
	"pulse_warden": {
		"body": Color(0.12, 0.22, 0.14),
		"accent": Color(0.1, 0.8, 0.3),
		"dark": Color(0.05, 0.12, 0.08),
		"visor": Color(0.6, 1.0, 0.4),
	},
	"drift_echo": {
		"body": Color(0.14, 0.08, 0.22),
		"accent": Color(0.7, 0.3, 1.0),
		"dark": Color(0.08, 0.04, 0.14),
		"visor": Color(1.0, 0.5, 0.9),
	},
	"vector_crown": {
		"body": Color(0.22, 0.18, 0.08),
		"accent": Color(1.0, 0.85, 0.0),
		"dark": Color(0.12, 0.1, 0.04),
		"visor": Color(1.0, 1.0, 0.85),
	},
}


static func build(character_id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Hero_%s" % character_id

	var skel := HumanoidSkinMesh.create_skeleton()
	skel.name = "Skeleton3D"
	root.add_child(skel)

	var palette: Dictionary = PALETTES.get(character_id, PALETTES["kestrel_9"])
	var mesh := HumanoidSkinMesh.build_body_mesh(skel, palette)
	var body := MeshInstance3D.new()
	body.name = "SkinnedBody"
	body.mesh = mesh
	body.skin = _make_skin(skel)
	body.material_override = _hero_material(palette)
	root.add_child(body)
	body.skeleton = body.get_path_to(skel)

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


static func _make_skin(skel: Skeleton3D) -> Skin:
	var skin := Skin.new()
	for i in skel.get_bone_count():
		skin.add_bind(i, skel.get_bone_rest(i))
	return skin


static func _hero_material(palette: Dictionary) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = palette.get("body", Color.WHITE)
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
			_attach(skel, "shoulder_r", _box(Vector3(0.22, 0.14, 0.18)), accent, 0.8, Vector3(0, 0, 0))
			_attach(skel, "hand_l", _box(Vector3(0.08, 0.1, 0.08)), accent, 1.5, Vector3(0, -0.05, 0))
			_attach(skel, "hand_r", _box(Vector3(0.08, 0.1, 0.08)), accent, 1.5, Vector3(0, -0.05, 0))
		"ember_relay":
			_attach(skel, "chest", _cyl(0.12, 0.2), accent, 2.0, Vector3(-0.15, 0, 0.12))
			_attach(skel, "head", _box(Vector3(0.16, 0.06, 0.1)), palette.get("visor", accent), 3.0, Vector3(0, 0.05, 0.12))
		"halcyon":
			_attach(skel, "chest", _box(Vector3(0.28, 0.35, 0.06)), accent, 0.5, Vector3(0, -0.05, 0.14))
			_attach(skel, "shoulder_l", _box(Vector3(0.16, 0.12, 0.14)), palette.get("dark", accent), 0.2)
		"pulse_warden":
			_attach(skel, "shoulder_l", _box(Vector3(0.18, 0.1, 0.16)), accent, 1.0)
			_attach(skel, "shoulder_r", _box(Vector3(0.18, 0.1, 0.16)), accent, 1.0)
			_attach(skel, "head", _box(Vector3(0.18, 0.05, 0.12)), palette.get("visor", accent), 2.5, Vector3(0, 0.04, 0.12))
		"drift_echo":
			_attach(skel, "head", _box(Vector3(0.2, 0.12, 0.14)), accent.darkened(0.3), 0.4, Vector3(0, 0.08, 0))
			_attach(skel, "chest", _box(Vector3(0.1, 0.2, 0.08)), accent, 2.5, Vector3(0.2, 0, -0.08))
		"vector_crown":
			_attach(skel, "head", _cyl(0.14, 0.08), accent, 2.0, Vector3(0, 0.18, 0))
			_attach(skel, "shoulder_l", _box(Vector3(0.12, 0.08, 0.12)), accent, 1.2)
			_attach(skel, "shoulder_r", _box(Vector3(0.12, 0.08, 0.12)), accent, 1.2)


static func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func _cyl(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	return m
