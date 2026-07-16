## Production boss rigs — distinct silhouettes for Coil Warden, Glass Mantis, Null Architect.
extends RefCounted
class_name BossRigBuilder

static func build(boss_id: String) -> Node3D:
	var root := Node3D.new()
	root.name = boss_id + "_Rig"
	var skel := Skeleton3D.new()
	skel.name = "Skeleton3D"
	root.add_child(skel)
	match boss_id:
		"coil_warden":
			_build_coil_warden(skel)
		"glass_mantis":
			_build_glass_mantis(skel)
		"null_architect":
			_build_null_architect(skel)
		_:
			_build_coil_warden(skel)
	var anim := BossAnimator.new()
	anim.name = "BossAnimator"
	anim.skeleton = skel
	anim.boss_id = boss_id
	root.add_child(anim)
	return root


static func _bone(skel: Skeleton3D, name: String, parent: int, pos: Vector3) -> int:
	var i := skel.get_bone_count()
	skel.add_bone(name)
	skel.set_bone_parent(i, parent)
	skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, pos))
	return i


static func _attach(
	skel: Skeleton3D,
	bone: String,
	mesh: Mesh,
	color: Color,
	em: float = 0.0,
	offset: Vector3 = Vector3.ZERO,
	rot: Vector3 = Vector3.ZERO
) -> void:
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skel.add_child(att)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = offset
	mi.rotation_degrees = rot
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.45
	m.roughness = 0.35
	if em > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = em
	mi.material_override = m
	att.add_child(mi)


static func _build_coil_warden(skel: Skeleton3D) -> void:
	_bone(skel, "root", -1, Vector3(0, 0.5, 0))
	_bone(skel, "pelvis", 0, Vector3(0, 0.8, 0))
	_bone(skel, "torso", 1, Vector3(0, 1.2, 0))
	_bone(skel, "head", 2, Vector3(0, 1.4, 0))
	_bone(skel, "coil_l", 2, Vector3(-1.4, 0.5, 0))
	_bone(skel, "coil_r", 2, Vector3(1.4, 0.5, 0))
	_bone(skel, "arm_l", 2, Vector3(-1.1, 0.2, 0))
	_bone(skel, "arm_r", 2, Vector3(1.1, 0.2, 0))
	_bone(skel, "leg_l", 1, Vector3(-0.6, -0.4, 0))
	_bone(skel, "leg_r", 1, Vector3(0.6, -0.4, 0))
	var steel := Color(0.35, 0.38, 0.42)
	var cyan := Color(0.2, 0.6, 1.0)
	_attach(skel, "torso", _box(Vector3(2.8, 2.4, 1.6)), steel)
	_attach(skel, "head", _box(Vector3(1.4, 1.0, 1.2)), Color(0.3, 0.35, 0.4))
	_attach(skel, "head", _box(Vector3(1.1, 0.12, 0.08)), cyan, 3.0, Vector3(0, 0.15, 0.62))
	_attach(skel, "coil_l", _cyl(0.45, 1.4), Color(0.2, 0.4, 0.6), 2.0)
	_attach(skel, "coil_r", _cyl(0.45, 1.4), Color(0.2, 0.4, 0.6), 2.0)
	_attach(skel, "arm_l", _box(Vector3(0.55, 2.2, 0.55)), steel, 0.0, Vector3(0, -0.8, 0))
	_attach(skel, "arm_r", _box(Vector3(0.55, 2.2, 0.55)), steel, 0.0, Vector3(0, -0.8, 0))
	_attach(skel, "leg_l", _box(Vector3(0.7, 1.8, 0.7)), steel, 0.0, Vector3(0, -0.7, 0))
	_attach(skel, "leg_r", _box(Vector3(0.7, 1.8, 0.7)), steel, 0.0, Vector3(0, -0.7, 0))


static func _build_glass_mantis(skel: Skeleton3D) -> void:
	_bone(skel, "root", -1, Vector3(0, 0.3, 0))
	_bone(skel, "thorax", 0, Vector3(0, 1.2, 0))
	_bone(skel, "head", 1, Vector3(0, 0.6, 0.15))
	_bone(skel, "blade_l", 1, Vector3(-0.75, 0.2, 0))
	_bone(skel, "blade_r", 1, Vector3(0.75, 0.2, 0))
	for i in range(4):
		_bone(skel, "leg_l_%d" % i, 0, Vector3(-0.45, 0.1 + float(i) * 0.15, -0.1 + float(i) * 0.08))
		_bone(skel, "leg_r_%d" % i, 0, Vector3(0.45, 0.1 + float(i) * 0.15, -0.1 + float(i) * 0.08))
	var glass := Color(0.6, 0.85, 0.7, 0.88)
	var blade := Color(0.7, 0.95, 0.8)
	_attach(skel, "thorax", _wedge(Vector3(1.0, 1.6, 0.7)), glass)
	_attach(skel, "head", _prism(Vector3(0.9, 0.55, 0.85)), Color(0.5, 0.75, 0.6, 0.9), 0.5, Vector3.ZERO, Vector3(180, 0, 0))
	_attach(skel, "head", _sphere(0.1), Color(0.0, 1.0, 0.5), 3.5, Vector3(-0.22, 0.05, 0.32))
	_attach(skel, "head", _sphere(0.1), Color(0.0, 1.0, 0.5), 3.5, Vector3(0.22, 0.05, 0.32))
	_attach(skel, "blade_l", _box(Vector3(0.1, 1.4, 0.18)), blade, 1.5, Vector3(0, -0.5, 0.15), Vector3(-25, 0, -15))
	_attach(skel, "blade_r", _box(Vector3(0.1, 1.4, 0.18)), blade, 1.5, Vector3(0, -0.5, 0.15), Vector3(25, 0, 15))
	for i in range(4):
		for side in ["l", "r"]:
			var sx: float = -1.0 if side == "l" else 1.0
			_attach(skel, "leg_%s_%d" % [side, i], _cyl(0.05, 0.9), glass, 0.2, Vector3.ZERO, Vector3(0, 0, sx * -35))


static func _build_null_architect(skel: Skeleton3D) -> void:
	_bone(skel, "root", -1, Vector3(0, 2.5, 0))
	_bone(skel, "core", 0, Vector3.ZERO)
	_bone(skel, "inner", 1, Vector3.ZERO)
	_bone(skel, "halo", 1, Vector3(0, 1.2, 0))
	for i in range(6):
		_bone(skel, "frag_%d" % i, 1, Vector3.ZERO)
	for i in range(4):
		_bone(skel, "tendril_%d" % i, 1, Vector3.ZERO)
	var void_c := Color(0.2, 0.0, 0.4, 0.75)
	var neon := Color(0.5, 0.0, 1.0)
	_attach(skel, "core", _sphere(0.95), void_c, 2.0)
	_attach(skel, "inner", _sphere(0.35), Color(1.0, 0.9, 1.0), 5.0)
	_attach(skel, "halo", _torus(1.15, 1.35), neon, 1.8)
	for i in range(6):
		var angle := float(i) * TAU / 6.0
		var mesh: Mesh = [_box(Vector3(0.5, 0.8, 0.3)), _prism(Vector3(0.4, 0.6, 0.4)), _cyl(0.15, 0.7)][i % 3]
		_attach(
			skel, "frag_%d" % i, mesh, Color(0.3, 0.1, 0.5), 1.2,
			Vector3(cos(angle) * 1.7, sin(angle * 2.0) * 0.4, sin(angle) * 1.7),
			Vector3(randf_range(-20, 20), randf_range(0, 360), randf_range(-20, 20))
		)
	for i in range(4):
		var angle2 := float(i) * TAU / 4.0
		_attach(
			skel, "tendril_%d" % i, _box(Vector3(0.05, 2.8, 0.05)),
			Color(0.5, 0.0, 1.0, 0.6), 2.5,
			Vector3(cos(angle2) * 0.45, -1.2, sin(angle2) * 0.45)
		)


static func _box(size: Vector3) -> ArrayMesh:
	return ModularHeroBuilder._module(size, 0.7)


static func _sphere(r: float) -> ArrayMesh:
	return EnemyRigBuilder._sphere(r)


static func _cyl(r: float, h: float) -> ArrayMesh:
	return EnemyRigBuilder._cyl(r, h)


static func _prism(size: Vector3) -> ArrayMesh:
	return ModularHeroBuilder._module(size, 0.25)


static func _wedge(size: Vector3) -> ArrayMesh:
	return ModularHeroBuilder._fin(size)


static func _torus(inner: float, outer: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var major := (inner + outer) * 0.5
	var minor := (outer - inner) * 0.5
	for i in 12:
		for j in 4:
			var u0 := TAU * float(i) / 12.0
			var u1 := TAU * float(i + 1) / 12.0
			var v0 := TAU * float(j) / 4.0
			var v1 := TAU * float(j + 1) / 4.0
			var p00 := Vector3((major + minor * cos(v0)) * cos(u0), minor * sin(v0), (major + minor * cos(v0)) * sin(u0))
			var p10 := Vector3((major + minor * cos(v0)) * cos(u1), minor * sin(v0), (major + minor * cos(v0)) * sin(u1))
			var p11 := Vector3((major + minor * cos(v1)) * cos(u1), minor * sin(v1), (major + minor * cos(v1)) * sin(u1))
			var p01 := Vector3((major + minor * cos(v1)) * cos(u0), minor * sin(v1), (major + minor * cos(v1)) * sin(u0))
			EnemyRigBuilder._add_face(st, [p00, p10, p11])
			EnemyRigBuilder._add_face(st, [p00, p11, p01])
	return st.commit()
