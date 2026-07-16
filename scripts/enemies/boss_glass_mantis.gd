## Glass Mantis - Boss 2
## Fast synthetic hunter that leaps between buildings
extends BossBase

var leap_target_lane: int = 0
var blade_wave_lanes: Array[int] = []
var is_leaping: bool = false
var fake_telegraph_chance: float = 0.0
var pursuit_speed: float = 20.0

func _ready() -> void:
	super._ready()
	boss_name = "Glass Mantis"
	max_health = 280.0
	current_health = 280.0
	attack_cooldown = 1.8
	_build_model()

func _build_model() -> void:
	var rig := BossRigBuilder.build("glass_mantis")
	add_child(rig)
	_boss_animator = rig.get_node("BossAnimator") as BossAnimator

	# Collision
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.5, 2.5, 1.0)
	col.shape = shape
	col.position = Vector3(0, 1.5, 0)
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
	# Leap to player lane and send blade wave
	var attack_type := randi_range(0, 1)
	if attack_type == 0:
		_blade_wave_attack()
	else:
		_leap_attack()

func _phase2_attack() -> void:
	# Blade waves + fake telegraphs
	fake_telegraph_chance = 0.3
	var attack_type := randi_range(0, 2)
	match attack_type:
		0: _blade_wave_attack()
		1: _leap_attack()
		2: _double_blade_wave()

func _phase3_attack() -> void:
	# High-speed pursuit - faster attacks, combos
	fake_telegraph_chance = 0.4
	pursuit_speed = 25.0
	var attack_type := randi_range(0, 2)
	match attack_type:
		0: _rapid_blade_combo()
		1: _leap_attack()
		2: _double_blade_wave()

func _blade_wave_attack() -> void:
	blade_wave_lanes.clear()
	# Choose 1-2 lanes
	var count := randi_range(1, 2)
	var available := [-1, 0, 1]
	available.shuffle()
	for i in range(count):
		blade_wave_lanes.append(available[i])
	
	# Show telegraph (with possible fake)
	var show_fake := randf() < fake_telegraph_chance
	if show_fake:
		var fake_lane: int = available[count] if count < 3 else available[0]
		_show_blade_telegraph(blade_wave_lanes + [fake_lane], [fake_lane])
	else:
		_show_blade_telegraph(blade_wave_lanes, [])
	
	await get_tree().create_timer(get_telegraph_duration()).timeout
	_launch_blade_waves(blade_wave_lanes)

func _leap_attack() -> void:
	is_leaping = true
	leap_target_lane = [-1, 0, 1].pick_random()
	
	# Telegraph - show landing zone
	var indicator := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.0, 0.05, 3.0)
	indicator.mesh = box
	indicator.position = Vector3(float(leap_target_lane) * 3.0, 0.05, -5.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.0, 1.0, 0.5, 0.4)
	mat.emission_enabled = true
	mat.emission = Color(0.0, 1.0, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	indicator.material_override = mat
	indicator.name = "LeapTelegraph"
	add_child(indicator)
	
	await get_tree().create_timer(1.0).timeout
	
	# Execute leap
	if player_ref and int(player_ref.target_lane) == leap_target_lane and player_ref.has_method("apply_hit"):
		player_ref.apply_hit(1)
	for child in get_children():
		if child.name == "LeapTelegraph":
			child.queue_free()
	
	is_leaping = false

func _double_blade_wave() -> void:
	_blade_wave_attack()
	await get_tree().create_timer(0.5).timeout
	_blade_wave_attack()

func _rapid_blade_combo() -> void:
	for i in range(3):
		blade_wave_lanes = [[-1, 0, 1].pick_random()]
		_show_blade_telegraph(blade_wave_lanes, [])
		await get_tree().create_timer(0.4).timeout
		_launch_blade_waves(blade_wave_lanes)

func _show_blade_telegraph(lanes: Array, fake_lanes: Array) -> void:
	for lane in lanes:
		var indicator := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(2.5, 2.0, 0.1)
		indicator.mesh = box
		indicator.position = Vector3(float(lane) * 3.0, 1.0, -8.0)
		var mat := StandardMaterial3D.new()
		var is_fake: bool = lane in fake_lanes
		mat.albedo_color = Color(0.0, 1.0, 0.5, 0.2 if is_fake else 0.4)
		mat.emission_enabled = true
		mat.emission = Color(0.0, 1.0, 0.5)
		mat.emission_energy_multiplier = 0.5 if is_fake else 1.5
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		indicator.material_override = mat
		indicator.name = "BladeTelegraph"
		add_child(indicator)

func _launch_blade_waves(lanes: Array[int]) -> void:
	if player_ref and int(player_ref.target_lane) in lanes and player_ref.has_method("apply_hit"):
		player_ref.apply_hit(1)
	for child in get_children():
		if child.name == "BladeTelegraph":
			child.queue_free()

func get_safe_lanes() -> Array[int]:
	var safe: Array[int] = []
	for lane in [-1, 0, 1]:
		if lane not in blade_wave_lanes and lane != leap_target_lane:
			safe.append(lane)
	if safe.is_empty():
		safe.append(0)
	return safe
