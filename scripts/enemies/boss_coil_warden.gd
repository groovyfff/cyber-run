## Coil Warden - Boss 1
## Massive security automaton that electrifies lanes and launches drones
extends BossBase

var electrified_lanes: Array[int] = []
var drone_count: int = 0
var max_drones: int = 3
var magnetic_pull_active: bool = false
var magnetic_pull_lane: int = 0

func _ready() -> void:
	super._ready()
	boss_name = "Coil Warden"
	max_health = 250.0
	current_health = 250.0
	_build_model()

func _build_model() -> void:
	var rig := BossRigBuilder.build("coil_warden")
	add_child(rig)
	_boss_animator = rig.get_node("BossAnimator") as BossAnimator

	# Collision
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.0, 5.0, 2.0)
	col.shape = shape
	col.position = Vector3(0, 2.5, 0)
	add_child(col)

func _execute_attack() -> void:
	match current_phase:
		BossPhase.PHASE_1:
			_phase1_attack()
		BossPhase.PHASE_2:
			_phase2_attack()
		BossPhase.PHASE_3:
			_phase3_attack()

func _phase1_attack() -> void:
	# Electrify random lanes (always leave one safe)
	electrified_lanes.clear()
	var num_electrified := randi_range(1, 2)
	var available := [-1, 0, 1]
	available.shuffle()
	for i in range(num_electrified):
		electrified_lanes.append(available[i])
	
	# Visual telegraph - create electric hazard indicators
	_show_lane_telegraph(electrified_lanes)
	
	await get_tree().create_timer(get_telegraph_duration()).timeout
	_activate_lane_hazard(electrified_lanes)
	
	await get_tree().create_timer(1.5).timeout
	_clear_lane_hazard()

func _phase2_attack() -> void:
	# Electrify lanes + launch drone
	_phase1_attack()
	if drone_count < max_drones:
		_launch_drone()

func _phase3_attack() -> void:
	# Magnetic pull + electrify + drones + filament anchors appear
	magnetic_pull_active = true
	magnetic_pull_lane = [-1, 0, 1].pick_random()
	
	_phase2_attack()
	
	await get_tree().create_timer(2.0).timeout
	magnetic_pull_active = false

func _show_lane_telegraph(lanes: Array[int]) -> void:
	if _boss_animator:
		_boss_animator.set_telegraph(true)
	for lane in lanes:
		var indicator := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(2.5, 0.1, 20.0)
		indicator.mesh = box
		indicator.position = Vector3(float(lane) * 3.0, 0.05, -10.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.2, 0.6, 1.0, 0.3)
		mat.emission_enabled = true
		mat.emission = Color(0.2, 0.6, 1.0)
		mat.emission_energy_multiplier = 1.0
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		indicator.material_override = mat
		indicator.name = "LaneTelegraph"
		add_child(indicator)

func _activate_lane_hazard(lanes: Array[int]) -> void:
	if _boss_animator:
		_boss_animator.set_attacking(true)
	# Remove telegraphs, add actual hazards
	for child in get_children():
		if child.name == "LaneTelegraph":
			var mat: StandardMaterial3D = child.material_override
			if mat:
				mat.albedo_color = Color(0.0, 0.5, 1.0, 0.6)
				mat.emission_energy_multiplier = 3.0
	if player_ref and int(player_ref.target_lane) in lanes and player_ref.has_method("apply_hit"):
		player_ref.apply_hit(1)

func _clear_lane_hazard() -> void:
	electrified_lanes.clear()
	if _boss_animator:
		_boss_animator.set_telegraph(false)
		_boss_animator.set_attacking(false)
	for child in get_children():
		if child.name == "LaneTelegraph":
			child.queue_free()

func _launch_drone() -> void:
	drone_count += 1
	# Drone would be spawned via EnemyDirector in actual gameplay
	# Here we just track the count

func get_safe_lanes() -> Array[int]:
	var safe: Array[int] = []
	for lane in [-1, 0, 1]:
		if lane not in electrified_lanes:
			safe.append(lane)
	if safe.is_empty():
		safe.append(0)  # Safety fallback
	return safe
