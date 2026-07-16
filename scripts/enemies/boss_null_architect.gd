## Null Architect - Boss 3
## Controls Fractures, rebuilds routes, rotates environment, creates gravity shifts
extends BossBase

var rotating_section: bool = false
var gravity_shift_active: bool = false
var gravity_direction: Vector3 = Vector3.DOWN
var fracture_zones: Array = []
var collapsing_platforms: Array[int] = []

func _ready() -> void:
	super._ready()
	boss_name = "Null Architect"
	max_health = 350.0
	current_health = 350.0
	attack_cooldown = 2.5
	_build_model()

func _build_model() -> void:
	var rig := BossRigBuilder.build("null_architect")
	add_child(rig)
	_boss_animator = rig.get_node("BossAnimator") as BossAnimator

	# Collision
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 1.5
	col.shape = shape
	col.position = Vector3(0, 3.0, 0)
	add_child(col)

func _physics_process(delta: float) -> void:
	super._physics_process(delta)

func _execute_attack() -> void:
	match current_phase:
		BossPhase.PHASE_1:
			_phase1_attack()
		BossPhase.PHASE_2:
			_phase2_attack()
		BossPhase.PHASE_3:
			_phase3_attack()

func _phase1_attack() -> void:
	# Create fracture zones on lanes
	var attack_type := randi_range(0, 1)
	if attack_type == 0:
		_fracture_zone_attack()
	else:
		_rebuild_route_attack()

func _phase2_attack() -> void:
	# Add route rotation
	var attack_type := randi_range(0, 2)
	match attack_type:
		0: _fracture_zone_attack()
		1: _rebuild_route_attack()
		2: _rotate_section_attack()

func _phase3_attack() -> void:
	# Everything + gravity shifts + collapsing platforms
	var attack_type := randi_range(0, 3)
	match attack_type:
		0: _fracture_zone_attack()
		1: _gravity_shift_attack()
		2: _collapse_platform_attack()
		3:
			_rotate_section_attack()
			await get_tree().create_timer(0.5).timeout
			_fracture_zone_attack()

func _fracture_zone_attack() -> void:
	fracture_zones.clear()
	var count := randi_range(1, 2)
	var available := [-1, 0, 1]
	available.shuffle()
	
	for i in range(count):
		fracture_zones.append(available[i])
	
	# Show fracture telegraph
	for lane in fracture_zones:
		var indicator := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(2.5, 0.1, 8.0)
		indicator.mesh = box
		indicator.position = Vector3(float(lane) * 3.0, 0.1, -8.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.5, 0.0, 1.0, 0.3)
		mat.emission_enabled = true
		mat.emission = Color(0.5, 0.0, 1.0)
		mat.emission_energy_multiplier = 1.5
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		indicator.material_override = mat
		indicator.name = "FractureTelegraph"
		add_child(indicator)
	
	await get_tree().create_timer(get_telegraph_duration()).timeout
	
	# Activate fracture
	for child in get_children():
		if child.name == "FractureTelegraph":
			var mat: StandardMaterial3D = child.material_override
			if mat:
				mat.emission_energy_multiplier = 4.0
	if player_ref and int(player_ref.target_lane) in fracture_zones and player_ref.has_method("apply_hit"):
		player_ref.apply_hit(1)
	
	await get_tree().create_timer(2.0).timeout
	
	# Clear
	for child in get_children():
		if child.name == "FractureTelegraph":
			child.queue_free()
	fracture_zones.clear()

func _rebuild_route_attack() -> void:
	# Temporarily shift obstacles - handled by level generator
	rotating_section = true
	await get_tree().create_timer(3.0).timeout
	rotating_section = false

func _rotate_section_attack() -> void:
	rotating_section = true
	# Visual indicator
	var indicator := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(10.0, 0.1, 15.0)
	indicator.mesh = box
	indicator.position = Vector3(0, 0.1, -10.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.0, 1.0, 0.15)
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.0, 0.6)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	indicator.material_override = mat
	indicator.name = "RotationIndicator"
	add_child(indicator)
	
	await get_tree().create_timer(3.0).timeout
	
	for child in get_children():
		if child.name == "RotationIndicator":
			child.queue_free()
	rotating_section = false

func _gravity_shift_attack() -> void:
	gravity_shift_active = true
	# Brief gravity anomaly
	await get_tree().create_timer(2.0).timeout
	gravity_shift_active = false

func _collapse_platform_attack() -> void:
	# Mark platforms for collapse
	collapsing_platforms.clear()
	var count := randi_range(1, 2)
	var available := [-1, 0, 1]
	available.shuffle()
	for i in range(count):
		collapsing_platforms.append(available[i])
	
	# Telegraph
	for lane in collapsing_platforms:
		var indicator := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(2.5, 0.3, 10.0)
		indicator.mesh = box
		indicator.position = Vector3(float(lane) * 3.0, -0.1, -8.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.3, 0.0, 0.4)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.3, 0.0)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		indicator.material_override = mat
		indicator.name = "CollapseTelegraph"
		add_child(indicator)
	
	await get_tree().create_timer(1.5).timeout
	
	for child in get_children():
		if child.name == "CollapseTelegraph":
			child.queue_free()
	if player_ref and int(player_ref.target_lane) in collapsing_platforms and player_ref.has_method("apply_hit"):
		player_ref.apply_hit(1)
	
	await get_tree().create_timer(2.0).timeout
	collapsing_platforms.clear()

func get_safe_lanes() -> Array[int]:
	var safe: Array[int] = []
	for lane in [-1, 0, 1]:
		if lane not in fracture_zones and lane not in collapsing_platforms:
			safe.append(lane)
	if safe.is_empty():
		safe.append(0)
	return safe
