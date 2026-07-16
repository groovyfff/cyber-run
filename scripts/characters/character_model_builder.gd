## Procedural character model builder
## Creates stylized humanoid characters from geometric primitives
## Each character has a unique silhouette and color scheme
extends Node
class_name CharacterModelBuilder

const BODY_SCALE := 0.8

static func build_character(character_id: String) -> Node3D:
	match character_id:
		"kestrel_9":
			return _build_kestrel()
		"ember_relay":
			return _build_ember()
		"halcyon":
			return _build_halcyon()
		"pulse_warden":
			return _build_pulse_warden()
		"drift_echo":
			return _build_drift_echo()
		"vector_crown":
			return _build_vector_crown()
		_:
			return _build_kestrel()


static func _create_material(color: Color, emission: Color = Color.BLACK, emission_strength: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.7
	mat.metallic = 0.1
	if emission_strength > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_strength
	return mat


static func _add_mesh(parent: Node3D, mesh: Mesh, pos: Vector3, rot: Vector3, scale_v: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.position = pos * BODY_SCALE
	inst.rotation_degrees = rot
	inst.scale = scale_v * BODY_SCALE
	inst.material_override = mat
	parent.add_child(inst)
	return inst


static func _build_body_base(root: Node3D, primary: Color, secondary: Color, accent: Color) -> void:
	# Torso
	var torso_mesh := BoxMesh.new()
	torso_mesh.size = Vector3(0.7, 0.8, 0.35)
	_add_mesh(root, torso_mesh, Vector3(0, 1.2, 0), Vector3.ZERO, Vector3.ONE,
		_create_material(primary))
	
	# Hips
	var hip_mesh := BoxMesh.new()
	hip_mesh.size = Vector3(0.55, 0.3, 0.3)
	_add_mesh(root, hip_mesh, Vector3(0, 0.75, 0), Vector3.ZERO, Vector3.ONE,
		_create_material(secondary))
	
	# Head
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.4, 0.45, 0.35)
	_add_mesh(root, head_mesh, Vector3(0, 1.85, 0), Vector3.ZERO, Vector3.ONE,
		_create_material(primary))
	
	# Neck
	var neck_mesh := CylinderMesh.new()
	neck_mesh.top_radius = 0.08
	neck_mesh.bottom_radius = 0.1
	neck_mesh.height = 0.15
	_add_mesh(root, neck_mesh, Vector3(0, 1.6, 0), Vector3.ZERO, Vector3.ONE,
		_create_material(secondary))
	
	# Upper arms
	for side in [-1, 1]:
		var arm_mesh := BoxMesh.new()
		arm_mesh.size = Vector3(0.18, 0.45, 0.18)
		_add_mesh(root, arm_mesh, Vector3(side * 0.45, 1.2, 0), Vector3(0, 0, side * -5),
			Vector3.ONE, _create_material(primary))
		
		# Forearms
		var fore_mesh := BoxMesh.new()
		fore_mesh.size = Vector3(0.15, 0.4, 0.15)
		_add_mesh(root, fore_mesh, Vector3(side * 0.48, 0.8, 0.05), Vector3(15, 0, side * -3),
			Vector3.ONE, _create_material(secondary))
		
		# Hands/gauntlets
		var hand_mesh := BoxMesh.new()
		hand_mesh.size = Vector3(0.17, 0.15, 0.2)
		_add_mesh(root, hand_mesh, Vector3(side * 0.48, 0.55, 0.08), Vector3.ZERO,
			Vector3.ONE, _create_material(accent, accent, 1.5))
	
	# Upper legs
	for side in [-1, 1]:
		var leg_mesh := BoxMesh.new()
		leg_mesh.size = Vector3(0.2, 0.5, 0.2)
		_add_mesh(root, leg_mesh, Vector3(side * 0.18, 0.45, 0), Vector3.ZERO,
			Vector3.ONE, _create_material(primary))
		
		# Lower legs
		var shin_mesh := BoxMesh.new()
		shin_mesh.size = Vector3(0.18, 0.45, 0.18)
		_add_mesh(root, shin_mesh, Vector3(side * 0.18, 0.0, 0), Vector3.ZERO,
			Vector3.ONE, _create_material(secondary))
		
		# Feet
		var foot_mesh := BoxMesh.new()
		foot_mesh.size = Vector3(0.2, 0.1, 0.3)
		_add_mesh(root, foot_mesh, Vector3(side * 0.18, -0.2, 0.05), Vector3.ZERO,
			Vector3.ONE, _create_material(primary))


static func _build_kestrel() -> Node3D:
	var root := Node3D.new()
	root.name = "Kestrel9_Model"
	
	var charcoal := Color(0.2, 0.22, 0.25)
	var cyan := Color(0.0, 0.83, 1.0)
	var dark := Color(0.12, 0.13, 0.15)
	
	_build_body_base(root, charcoal, dark, cyan)
	
	# Narrow horizontal visor
	var visor_mesh := BoxMesh.new()
	visor_mesh.size = Vector3(0.42, 0.08, 0.05)
	_add_mesh(root, visor_mesh, Vector3(0, 1.88, 0.18), Vector3.ZERO, Vector3.ONE,
		_create_material(cyan, cyan, 3.0))
	
	# Asymmetrical shoulder armor (right side larger)
	var r_shoulder := BoxMesh.new()
	r_shoulder.size = Vector3(0.25, 0.12, 0.25)
	_add_mesh(root, r_shoulder, Vector3(0.42, 1.48, 0), Vector3(0, 0, -15),
		Vector3.ONE, _create_material(charcoal, cyan, 0.3))
	
	var l_shoulder := BoxMesh.new()
	l_shoulder.size = Vector3(0.18, 0.08, 0.18)
	_add_mesh(root, l_shoulder, Vector3(-0.42, 1.46, 0), Vector3(0, 0, 15),
		Vector3.ONE, _create_material(charcoal))
	
	# Short aerodynamic scarf element
	var scarf_mesh := BoxMesh.new()
	scarf_mesh.size = Vector3(0.15, 0.5, 0.05)
	_add_mesh(root, scarf_mesh, Vector3(0.1, 1.35, -0.2), Vector3(20, 0, 5),
		Vector3.ONE, _create_material(cyan, cyan, 0.5))
	
	var scarf_tail := BoxMesh.new()
	scarf_tail.size = Vector3(0.12, 0.35, 0.04)
	_add_mesh(root, scarf_tail, Vector3(0.12, 0.95, -0.25), Vector3(30, 0, 5),
		Vector3.ONE, _create_material(cyan, cyan, 0.3))
	
	# Filament gauntlet details
	for side in [-1, 1]:
		var gauntlet := CylinderMesh.new()
		gauntlet.top_radius = 0.1
		gauntlet.bottom_radius = 0.12
		gauntlet.height = 0.15
		_add_mesh(root, gauntlet, Vector3(side * 0.48, 0.65, 0.05), Vector3(90, 0, 0),
			Vector3.ONE, _create_material(Color(0.3, 0.32, 0.35), cyan, 1.0))
	
	# Chest accent line
	var chest_line := BoxMesh.new()
	chest_line.size = Vector3(0.05, 0.6, 0.01)
	_add_mesh(root, chest_line, Vector3(0.15, 1.2, 0.18), Vector3.ZERO,
		Vector3.ONE, _create_material(cyan, cyan, 1.5))
	
	return root


static func _build_ember() -> Node3D:
	var root := Node3D.new()
	root.name = "EmberRelay_Model"
	
	var orange := Color(0.95, 0.45, 0.1)
	var graphite := Color(0.25, 0.22, 0.2)
	var dark_grey := Color(0.15, 0.13, 0.12)
	
	_build_body_base(root, graphite, dark_grey, orange)
	
	# Angular visor (wider, aggressive)
	var visor := BoxMesh.new()
	visor.size = Vector3(0.45, 0.1, 0.05)
	_add_mesh(root, visor, Vector3(0, 1.86, 0.18), Vector3(0, 0, 0),
		Vector3.ONE, _create_material(orange, orange, 3.0))
	
	# Heavy shoulder pads (both sides)
	for side in [-1, 1]:
		var pad := BoxMesh.new()
		pad.size = Vector3(0.28, 0.15, 0.28)
		_add_mesh(root, pad, Vector3(side * 0.45, 1.5, 0), Vector3(0, 0, side * -10),
			Vector3.ONE, _create_material(graphite, orange, 0.5))
	
	# Heat vents on back
	for i in range(3):
		var vent := BoxMesh.new()
		vent.size = Vector3(0.3, 0.08, 0.05)
		_add_mesh(root, vent, Vector3(0, 1.35 - float(i) * 0.12, -0.2), Vector3.ZERO,
			Vector3.ONE, _create_material(orange, orange, 2.0))
	
	return root


static func _build_halcyon() -> Node3D:
	var root := Node3D.new()
	root.name = "Halcyon_Model"
	
	var white := Color(0.9, 0.92, 0.95)
	var navy := Color(0.1, 0.12, 0.25)
	var gold := Color(0.85, 0.7, 0.2)
	
	_build_body_base(root, white, navy, gold)
	
	# Rounded visor
	var visor := CylinderMesh.new()
	visor.top_radius = 0.2
	visor.bottom_radius = 0.2
	visor.height = 0.05
	_add_mesh(root, visor, Vector3(0, 1.87, 0.15), Vector3(90, 0, 0),
		Vector3.ONE, _create_material(gold, gold, 2.0))
	
	# Flowing cape-like back element
	var cape := BoxMesh.new()
	cape.size = Vector3(0.5, 0.8, 0.05)
	_add_mesh(root, cape, Vector3(0, 1.0, -0.22), Vector3(10, 0, 0),
		Vector3.ONE, _create_material(navy))
	
	# Wing-like shoulder details
	for side in [-1, 1]:
		var wing := BoxMesh.new()
		wing.size = Vector3(0.3, 0.08, 0.2)
		_add_mesh(root, wing, Vector3(side * 0.5, 1.5, -0.1), Vector3(0, side * -20, side * -20),
			Vector3.ONE, _create_material(white, gold, 0.3))
	
	# Gold accents
	var belt := BoxMesh.new()
	belt.size = Vector3(0.6, 0.06, 0.36)
	_add_mesh(root, belt, Vector3(0, 0.88, 0), Vector3.ZERO,
		Vector3.ONE, _create_material(gold, gold, 1.0))
	
	return root


static func _build_pulse_warden() -> Node3D:
	var root := Node3D.new()
	root.name = "PulseWarden_Model"
	
	var violet := Color(0.4, 0.15, 0.6)
	var steel := Color(0.45, 0.48, 0.52)
	var bright_violet := Color(0.6, 0.2, 0.9)
	
	_build_body_base(root, steel, violet, bright_violet)
	
	# Heavy visor (wider, protective)
	var visor := BoxMesh.new()
	visor.size = Vector3(0.44, 0.12, 0.06)
	_add_mesh(root, visor, Vector3(0, 1.85, 0.18), Vector3.ZERO,
		Vector3.ONE, _create_material(bright_violet, bright_violet, 2.5))
	
	# Shield generator on left arm
	var shield_gen := CylinderMesh.new()
	shield_gen.top_radius = 0.18
	shield_gen.bottom_radius = 0.15
	shield_gen.height = 0.1
	_add_mesh(root, shield_gen, Vector3(-0.55, 0.9, 0.1), Vector3(90, 0, 0),
		Vector3.ONE, _create_material(steel, bright_violet, 1.5))
	
	# Heavy chest plate
	var plate := BoxMesh.new()
	plate.size = Vector3(0.65, 0.5, 0.08)
	_add_mesh(root, plate, Vector3(0, 1.25, 0.2), Vector3.ZERO,
		Vector3.ONE, _create_material(steel, bright_violet, 0.3))
	
	# Bulkier build - extra armor plating
	for side in [-1, 1]:
		var thigh_armor := BoxMesh.new()
		thigh_armor.size = Vector3(0.24, 0.3, 0.06)
		_add_mesh(root, thigh_armor, Vector3(side * 0.2, 0.4, 0.12), Vector3.ZERO,
			Vector3.ONE, _create_material(steel))
	
	return root


static func _build_drift_echo() -> Node3D:
	var root := Node3D.new()
	root.name = "DriftEcho_Model"
	
	var aqua := Color(0.0, 0.8, 0.7)
	var black := Color(0.08, 0.08, 0.1)
	var bright_aqua := Color(0.0, 1.0, 0.85)
	
	_build_body_base(root, black, black, aqua)
	
	# Slim visor with split design
	var visor_l := BoxMesh.new()
	visor_l.size = Vector3(0.18, 0.06, 0.05)
	_add_mesh(root, visor_l, Vector3(-0.08, 1.88, 0.18), Vector3.ZERO,
		Vector3.ONE, _create_material(bright_aqua, bright_aqua, 3.0))
	
	var visor_r := BoxMesh.new()
	visor_r.size = Vector3(0.18, 0.06, 0.05)
	_add_mesh(root, visor_r, Vector3(0.08, 1.88, 0.18), Vector3.ZERO,
		Vector3.ONE, _create_material(bright_aqua, bright_aqua, 3.0))
	
	# Sleek profile - thinner build
	# Phase dash indicators along limbs
	for side in [-1, 1]:
		for i in range(3):
			var indicator := BoxMesh.new()
			indicator.size = Vector3(0.04, 0.08, 0.04)
			_add_mesh(root, indicator, Vector3(side * 0.2, 0.1 + float(i) * 0.15, 0.12),
				Vector3.ZERO, Vector3.ONE,
				_create_material(bright_aqua, bright_aqua, 2.0))
	
	# Speed lines on back
	for i in range(2):
		var line := BoxMesh.new()
		line.size = Vector3(0.03, 0.5, 0.03)
		_add_mesh(root, line, Vector3(-0.1 + float(i) * 0.2, 1.2, -0.2),
			Vector3(15, 0, 0), Vector3.ONE,
			_create_material(aqua, bright_aqua, 1.5))
	
	return root


static func _build_vector_crown() -> Node3D:
	var root := Node3D.new()
	root.name = "VectorCrown_Model"
	
	var green := Color(0.15, 0.65, 0.3)
	var bronze := Color(0.6, 0.45, 0.2)
	var bright_green := Color(0.2, 0.9, 0.4)
	
	_build_body_base(root, green, bronze, bright_green)
	
	# Crown-like head piece
	var crown_base := BoxMesh.new()
	crown_base.size = Vector3(0.44, 0.06, 0.38)
	_add_mesh(root, crown_base, Vector3(0, 2.1, 0), Vector3.ZERO,
		Vector3.ONE, _create_material(bronze, bright_green, 1.0))
	
	# Crown points
	for i in range(3):
		var point := BoxMesh.new()
		point.size = Vector3(0.06, 0.12, 0.06)
		var x_pos := -0.12 + float(i) * 0.12
		_add_mesh(root, point, Vector3(x_pos, 2.18, 0), Vector3.ZERO,
			Vector3.ONE, _create_material(bronze, bright_green, 1.5))
	
	# Visor
	var visor := BoxMesh.new()
	visor.size = Vector3(0.42, 0.07, 0.05)
	_add_mesh(root, visor, Vector3(0, 1.87, 0.18), Vector3.ZERO,
		Vector3.ONE, _create_material(bright_green, bright_green, 2.5))
	
	# Score chain indicators on chest
	var chain_mesh := BoxMesh.new()
	chain_mesh.size = Vector3(0.4, 0.04, 0.01)
	for i in range(4):
		_add_mesh(root, chain_mesh, Vector3(0, 1.35 - float(i) * 0.08, 0.19),
			Vector3.ZERO, Vector3.ONE,
			_create_material(bright_green, bright_green, 1.0 + float(i) * 0.3))
	
	return root
