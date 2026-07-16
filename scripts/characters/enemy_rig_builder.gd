## Rigged enemy builder — distinct silhouettes per archetype with idle animation.
extends RefCounted
class_name EnemyRigBuilder

static func build(enemy_type: String) -> Node3D:
	var root := Node3D.new()
	root.name = enemy_type
	var skel := Skeleton3D.new()
	skel.name = "Skeleton3D"
	root.add_child(skel)
	match enemy_type:
		"lane_blocker": _build_blocker(skel)
		"aerial_drone": _build_drone(skel)
		"shield_unit": _build_shield(skel)
		"charging_unit": _build_charger(skel)
		"turret": _build_turret(skel)
		"pursuer": _build_pursuer(skel)
		"heavy_elite": _build_heavy(skel)
		"fracture_construct": _build_construct(skel)
		_: _build_blocker(skel)
	var anim := EnemyAnimator.new()
	anim.skeleton = skel
	anim.enemy_type = enemy_type
	root.add_child(anim)
	return root


static func _bone(skel: Skeleton3D, name: String, parent: int, pos: Vector3) -> int:
	var i := skel.get_bone_count()
	skel.add_bone(name)
	skel.set_bone_parent(i, parent)
	skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, pos))
	return i


static func _attach(skel: Skeleton3D, bone: String, mesh: Mesh, color: Color, em: float = 0.0, offset: Vector3 = Vector3.ZERO) -> void:
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skel.add_child(att)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = offset
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.5
	if em > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = em
	mi.material_override = m
	att.add_child(mi)


static func _build_blocker(skel: Skeleton3D) -> void:
	_bone(skel, "root", -1, Vector3(0, 0.8, 0))
	_bone(skel, "body", 0, Vector3(0, 0.2, 0))
	_bone(skel, "head", 1, Vector3(0, 0.5, 0))
	_attach(skel, "body", _box(Vector3(1.0, 1.2, 0.7)), Color(0.55, 0.18, 0.15), 0.4)
	_attach(skel, "head", _sphere(0.25), Color(1.0, 0.35, 0.1), 2.5, Vector3(0, 0.15, 0.35))


static func _build_drone(skel: Skeleton3D) -> void:
	_bone(skel, "root", -1, Vector3(0, 2.2, 0))
	_bone(skel, "core", 0, Vector3.ZERO)
	_bone(skel, "arm_fl", 1, Vector3(-0.5, 0, 0))
	_bone(skel, "arm_fr", 1, Vector3(0.5, 0, 0))
	_attach(skel, "core", _sphere(0.35), Color(0.35, 0.38, 0.45), 0.3)
	_attach(skel, "core", _sphere(0.12), Color(1.0, 0.0, 0.35), 3.0, Vector3(0, 0, 0.32))
	for b in ["arm_fl", "arm_fr"]:
		_attach(skel, b, _box(Vector3(0.7, 0.04, 0.05)), Color(0.3, 0.32, 0.38))


static func _build_shield(skel: Skeleton3D) -> void:
	_bone(skel, "root", -1, Vector3(0, 0.9, 0))
	_bone(skel, "body", 0, Vector3.ZERO)
	_bone(skel, "shield", 1, Vector3(-0.55, 0.1, 0.15))
	_attach(skel, "body", _box(Vector3(0.9, 1.3, 0.6)), Color(0.4, 0.42, 0.5), 0.2)
	_attach(skel, "shield", _box(Vector3(0.08, 1.0, 0.7)), Color(0.2, 0.5, 1.0), 1.5)


static func _build_charger(skel: Skeleton3D) -> void:
	_bone(skel, "root", -1, Vector3(0, 0.7, 0))
	_bone(skel, "body", 0, Vector3.ZERO)
	_bone(skel, "spike", 1, Vector3(0, 0.2, 0.45))
	_attach(skel, "body", _wedge(), Color(0.9, 0.45, 0.1), 0.8)
	_attach(skel, "spike", _box(Vector3(0.2, 0.2, 0.5)), Color(1.0, 0.6, 0.0), 2.0)


static func _build_turret(skel: Skeleton3D) -> void:
	_bone(skel, "root", -1, Vector3(0, 0.5, 0))
	_bone(skel, "base", 0, Vector3.ZERO)
	_bone(skel, "barrel", 1, Vector3(0, 0.35, 0.2))
	_attach(skel, "base", _cyl(0.45, 0.5), Color(0.32, 0.34, 0.38))
	_attach(skel, "barrel", _cyl(0.12, 0.6), Color(0.8, 0.2, 0.15), 1.2, Vector3(0, 0, 0.35))


static func _build_pursuer(skel: Skeleton3D) -> void:
	_bone(skel, "root", -1, Vector3(0, 0.85, 0))
	_bone(skel, "body", 0, Vector3.ZERO)
	_bone(skel, "blade_l", 1, Vector3(-0.4, 0.3, 0))
	_bone(skel, "blade_r", 1, Vector3(0.4, 0.3, 0))
	_attach(skel, "body", _box(Vector3(0.6, 1.0, 0.4)), Color(0.25, 0.1, 0.35), 0.5)
	_attach(skel, "blade_l", _box(Vector3(0.05, 0.5, 0.2)), Color(0.6, 0.0, 0.9), 2.0)
	_attach(skel, "blade_r", _box(Vector3(0.05, 0.5, 0.2)), Color(0.6, 0.0, 0.9), 2.0)


static func _build_heavy(skel: Skeleton3D) -> void:
	_bone(skel, "root", -1, Vector3(0, 1.1, 0))
	_bone(skel, "body", 0, Vector3.ZERO)
	_bone(skel, "cannon", 1, Vector3(0, 0.4, 0.35))
	_attach(skel, "body", _box(Vector3(1.4, 1.6, 1.0)), Color(0.38, 0.4, 0.44), 0.2)
	_attach(skel, "cannon", _cyl(0.2, 0.8), Color(0.9, 0.3, 0.1), 1.0, Vector3(0, 0, 0.45))


static func _build_construct(skel: Skeleton3D) -> void:
	_bone(skel, "root", -1, Vector3(0, 1.0, 0))
	_bone(skel, "core", 0, Vector3.ZERO)
	_bone(skel, "shard_a", 1, Vector3(-0.35, 0.2, 0))
	_bone(skel, "shard_b", 1, Vector3(0.35, -0.1, 0.1))
	_attach(skel, "core", _sphere(0.3), Color(0.5, 0.0, 1.0), 2.0)
	for b in ["shard_a", "shard_b"]:
		_attach(skel, b, _box(Vector3(0.25, 0.6, 0.15)), Color(0.3, 0.0, 0.6), 1.5)


static func _box(s: Vector3) -> ArrayMesh:
	return ModularHeroBuilder._module(s, 0.62)


static func _sphere(r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0, r, 0)
	var bottom := Vector3(0, -r, 0)
	for i in 8:
		var a0 := TAU * float(i) / 8.0
		var a1 := TAU * float(i + 1) / 8.0
		var p0 := Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, 0, sin(a1) * r)
		_add_face(st, [top, p0, p1])
		_add_face(st, [bottom, p1, p0])
	return st.commit()


static func _cyl(r: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a0 := TAU * float(i) / 8.0
		var a1 := TAU * float(i + 1) / 8.0
		var b0 := Vector3(cos(a0) * r, -h * 0.5, sin(a0) * r)
		var b1 := Vector3(cos(a1) * r, -h * 0.5, sin(a1) * r)
		var t0 := Vector3(cos(a0) * r * 0.86, h * 0.5, sin(a0) * r * 0.86)
		var t1 := Vector3(cos(a1) * r * 0.86, h * 0.5, sin(a1) * r * 0.86)
		_add_face(st, [b0, b1, t1])
		_add_face(st, [b0, t1, t0])
		_add_face(st, [Vector3(0, -h * 0.5, 0), b1, b0])
		_add_face(st, [Vector3(0, h * 0.5, 0), t0, t1])
	return st.commit()


static func _wedge() -> ArrayMesh:
	return ModularHeroBuilder._fin(Vector3(0.9, 0.8, 0.7))


static func _add_face(st: SurfaceTool, points: Array) -> void:
	var a: Vector3 = points[0]
	var b: Vector3 = points[1]
	var c: Vector3 = points[2]
	var n := (b - a).cross(c - a).normalized()
	for v in points:
		st.set_normal(n)
		st.add_vertex(v)
