## Procedural enemy model builder
## Creates distinct enemy types from geometric primitives
extends Node
class_name EnemyModelBuilder

static func build_enemy(enemy_type: String) -> Node3D:
	match enemy_type:
		"lane_blocker":
			return _build_lane_blocker()
		"aerial_drone":
			return _build_aerial_drone()
		"shield_unit":
			return _build_shield_unit()
		"charging_unit":
			return _build_charging_unit()
		"turret":
			return _build_turret()
		"pursuer":
			return _build_pursuer()
		"heavy_elite":
			return _build_heavy_elite()
		"fracture_construct":
			return _build_fracture_construct()
		_:
			return _build_lane_blocker()

static func _mat(color: Color, emissive: Color = Color.BLACK, strength: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.6
	if strength > 0.0:
		m.emission_enabled = true
		m.emission = emissive
		m.emission_energy_multiplier = strength
	return m

static func _build_lane_blocker() -> Node3D:
	var root := Node3D.new()
	root.name = "LaneBlocker"
	# Squat hovering robot
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.2, 1.5, 0.8)
	body.mesh = box
	body.position = Vector3(0, 0.75, 0)
	body.material_override = _mat(Color(0.5, 0.15, 0.15), Color(0.8, 0.2, 0.1), 0.5)
	root.add_child(body)
	# Eye
	var eye := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.15
	sp.height = 0.3
	eye.mesh = sp
	eye.position = Vector3(0, 1.1, 0.42)
	eye.material_override = _mat(Color(1.0, 0.3, 0.1), Color(1.0, 0.3, 0.1), 3.0)
	root.add_child(eye)
	# Leg struts
	for side in [-1, 1]:
		var leg := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.06
		cyl.bottom_radius = 0.08
		cyl.height = 0.4
		leg.mesh = cyl
		leg.position = Vector3(side * 0.4, 0.2, 0)
		leg.material_override = _mat(Color(0.3, 0.1, 0.1))
		root.add_child(leg)
	return root

static func _build_aerial_drone() -> Node3D:
	var root := Node3D.new()
	root.name = "AerialDrone"
	# Central sphere body
	var body := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.4
	sp.height = 0.8
	body.mesh = sp
	body.position = Vector3(0, 2.5, 0)
	body.material_override = _mat(Color(0.35, 0.35, 0.4), Color(0.5, 0.0, 1.0), 0.3)
	root.add_child(body)
	# Rotor arms
	for i in range(4):
		var arm := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.8, 0.04, 0.06)
		arm.mesh = box
		arm.position = Vector3(0, 2.5, 0)
		arm.rotation_degrees.y = float(i) * 90.0
		arm.material_override = _mat(Color(0.3, 0.3, 0.35))
		root.add_child(arm)
	# Eye lens
	var lens := MeshInstance3D.new()
	var lens_sp := SphereMesh.new()
	lens_sp.radius = 0.12
	lens_sp.height = 0.24
	lens.mesh = lens_sp
	lens.position = Vector3(0, 2.5, 0.35)
	lens.material_override = _mat(Color(1.0, 0.0, 0.3), Color(1.0, 0.0, 0.3), 2.0)
	root.add_child(lens)
	return root

static func _build_shield_unit() -> Node3D:
	var root := Node3D.new()
	root.name = "ShieldUnit"
	# Tall body
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.9, 2.0, 0.6)
	body.mesh = box
	body.position = Vector3(0, 1.0, 0)
	body.material_override = _mat(Color(0.2, 0.3, 0.5), Color(0.0, 0.5, 1.0), 0.3)
	root.add_child(body)
	# Shield (front plate)
	var shield := MeshInstance3D.new()
	var s_box := BoxMesh.new()
	s_box.size = Vector3(1.2, 1.8, 0.08)
	shield.mesh = s_box
	shield.position = Vector3(0, 1.1, 0.35)
	shield.material_override = _mat(Color(0.1, 0.4, 0.8, 0.7), Color(0.0, 0.5, 1.0), 1.5)
	shield.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	root.add_child(shield)
	# Visor
	var visor := MeshInstance3D.new()
	var v_box := BoxMesh.new()
	v_box.size = Vector3(0.6, 0.1, 0.05)
	visor.mesh = v_box
	visor.position = Vector3(0, 1.7, 0.32)
	visor.material_override = _mat(Color(0.0, 0.8, 1.0), Color(0.0, 0.8, 1.0), 2.0)
	root.add_child(visor)
	return root

static func _build_charging_unit() -> Node3D:
	var root := Node3D.new()
	root.name = "ChargingUnit"
	# Low wedge body
	var body := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(1.0, 1.0, 1.2)
	body.mesh = prism
	body.position = Vector3(0, 0.5, 0)
	body.rotation_degrees.x = -90
	body.material_override = _mat(Color(0.6, 0.3, 0.1), Color(1.0, 0.5, 0.0), 0.8)
	root.add_child(body)
	# Ram horns
	for side in [-1, 1]:
		var horn := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.03
		cyl.bottom_radius = 0.08
		cyl.height = 0.5
		horn.mesh = cyl
		horn.position = Vector3(side * 0.3, 0.8, 0.4)
		horn.rotation_degrees = Vector3(-45, 0, side * 20)
		horn.material_override = _mat(Color(0.8, 0.4, 0.1), Color(1.0, 0.5, 0.0), 1.0)
		root.add_child(horn)
	return root

static func _build_turret() -> Node3D:
	var root := Node3D.new()
	root.name = "Turret"
	# Base
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.5
	cyl.bottom_radius = 0.6
	cyl.height = 0.4
	base.mesh = cyl
	base.position = Vector3(0, 0.2, 0)
	base.material_override = _mat(Color(0.3, 0.3, 0.35))
	root.add_child(base)
	# Barrel
	var barrel := MeshInstance3D.new()
	var b_cyl := CylinderMesh.new()
	b_cyl.top_radius = 0.08
	b_cyl.bottom_radius = 0.1
	b_cyl.height = 0.8
	barrel.mesh = b_cyl
	barrel.position = Vector3(0, 0.5, 0.3)
	barrel.rotation_degrees.x = -80
	barrel.material_override = _mat(Color(0.4, 0.2, 0.2), Color(1.0, 0.2, 0.1), 0.5)
	root.add_child(barrel)
	# Sensor
	var sensor := MeshInstance3D.new()
	var s_sp := SphereMesh.new()
	s_sp.radius = 0.15
	s_sp.height = 0.3
	sensor.mesh = s_sp
	sensor.position = Vector3(0, 0.6, 0)
	sensor.material_override = _mat(Color(1.0, 0.1, 0.1), Color(1.0, 0.1, 0.1), 2.5)
	root.add_child(sensor)
	return root

static func _build_pursuer() -> Node3D:
	var root := Node3D.new()
	root.name = "Pursuer"
	# Sleek runner body
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.6, 1.6, 0.4)
	body.mesh = box
	body.position = Vector3(0, 0.8, 0)
	body.material_override = _mat(Color(0.15, 0.15, 0.2), Color(0.8, 0.0, 0.3), 0.4)
	root.add_child(body)
	# Head
	var head := MeshInstance3D.new()
	var h_box := BoxMesh.new()
	h_box.size = Vector3(0.35, 0.3, 0.3)
	head.mesh = h_box
	head.position = Vector3(0, 1.75, 0)
	head.material_override = _mat(Color(0.12, 0.12, 0.18))
	root.add_child(head)
	# Visor
	var visor := MeshInstance3D.new()
	var v_box := BoxMesh.new()
	v_box.size = Vector3(0.36, 0.06, 0.04)
	visor.mesh = v_box
	visor.position = Vector3(0, 1.78, 0.16)
	visor.material_override = _mat(Color(1.0, 0.0, 0.3), Color(1.0, 0.0, 0.3), 3.0)
	root.add_child(visor)
	# Speed blades
	for side in [-1, 1]:
		var blade := MeshInstance3D.new()
		var b_box := BoxMesh.new()
		b_box.size = Vector3(0.04, 0.3, 0.5)
		blade.mesh = b_box
		blade.position = Vector3(side * 0.35, 1.2, -0.2)
		blade.material_override = _mat(Color(0.8, 0.0, 0.3), Color(0.8, 0.0, 0.3), 1.0)
		root.add_child(blade)
	return root

static func _build_heavy_elite() -> Node3D:
	var root := Node3D.new()
	root.name = "HeavyElite"
	# Massive body
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.5, 2.2, 1.0)
	body.mesh = box
	body.position = Vector3(0, 1.1, 0)
	body.material_override = _mat(Color(0.35, 0.2, 0.1), Color(1.0, 0.4, 0.0), 0.3)
	root.add_child(body)
	# Head
	var head := MeshInstance3D.new()
	var h_box := BoxMesh.new()
	h_box.size = Vector3(0.6, 0.5, 0.5)
	head.mesh = h_box
	head.position = Vector3(0, 2.45, 0)
	head.material_override = _mat(Color(0.4, 0.25, 0.15))
	root.add_child(head)
	# Visor
	var visor := MeshInstance3D.new()
	var v_box := BoxMesh.new()
	v_box.size = Vector3(0.5, 0.12, 0.05)
	visor.mesh = v_box
	visor.position = Vector3(0, 2.5, 0.26)
	visor.material_override = _mat(Color(1.0, 0.5, 0.0), Color(1.0, 0.5, 0.0), 2.0)
	root.add_child(visor)
	# Arm cannons
	for side in [-1, 1]:
		var cannon := MeshInstance3D.new()
		var c_cyl := CylinderMesh.new()
		c_cyl.top_radius = 0.15
		c_cyl.bottom_radius = 0.2
		c_cyl.height = 0.6
		cannon.mesh = c_cyl
		cannon.position = Vector3(side * 0.9, 1.2, 0.3)
		cannon.rotation_degrees.x = -80
		cannon.material_override = _mat(Color(0.3, 0.15, 0.08), Color(1.0, 0.4, 0.0), 0.8)
		root.add_child(cannon)
	return root

static func _build_fracture_construct() -> Node3D:
	var root := Node3D.new()
	root.name = "FractureConstruct"
	# Crystalline floating body
	var core := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.8, 1.2, 0.8)
	core.mesh = prism
	core.position = Vector3(0, 1.5, 0)
	core.material_override = _mat(Color(0.3, 0.0, 0.6, 0.8), Color(0.5, 0.0, 1.0), 2.0)
	core.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	root.add_child(core)
	# Orbiting fragments
	for i in range(4):
		var frag := MeshInstance3D.new()
		var f_box := BoxMesh.new()
		f_box.size = Vector3(0.2, 0.3, 0.2)
		frag.mesh = f_box
		var angle := float(i) * PI * 0.5
		frag.position = Vector3(cos(angle) * 0.8, 1.5 + sin(angle * 2.0) * 0.3, sin(angle) * 0.8)
		frag.rotation_degrees = Vector3(randf() * 45, randf() * 45, randf() * 45)
		frag.material_override = _mat(Color(0.4, 0.1, 0.7), Color(0.6, 0.0, 1.0), 1.5)
		root.add_child(frag)
	return root
