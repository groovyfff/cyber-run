## Gameplay scene coordinator — wires player, level, combat, HUD, missions.
extends Node3D

@onready var player: CharacterBody3D = $Player
@onready var camera: Camera3D = $Camera3D
@onready var level_root: Node3D = $LevelRoot
@onready var hud_layer: CanvasLayer = $HUD
@onready var level_gen: LevelGenerator = $Systems/LevelGenerator
@onready var enemy_dir: EnemyDirector = $Systems/EnemyDirector
@onready var flow_sys: FlowSystem = $Systems/FlowSystem
@onready var combat: CombatSystem = $Systems/CombatSystem

var _hud: Control
var _pause_menu: Control
var _touch_controls: Control
var _boss: Node3D
var _run_active := false
var _best_combo := 0
var _enemies_defeated := 0
var _mission_distance := 500.0
var _is_boss_mission := false
var _boss_defeated := false
var _segment_index := 0

const ENEMY_TYPES: Array[String] = [
	"lane_blocker", "aerial_drone", "shield_unit", "charging_unit",
	"turret", "pursuer", "heavy_elite", "fracture_construct",
]


func _ready() -> void:
	add_to_group("gameplay_controller")
	PlatformBridge.loading_start()
	_setup_player()
	_setup_systems()
	_setup_hud()
	_setup_touch()
	_start_run()
	PlatformBridge.loading_stop()
	PlatformBridge.gameplay_start()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if GameState.current_state == GameState.State.GAMEPLAY:
			# Defer creation so the PauseMenu cannot receive the same Escape event
			# that opened it and immediately resume in a re-entrant input dispatch.
			call_deferred("_on_pause_requested")
		get_viewport().set_input_as_handled()


func _setup_player() -> void:
	var char_id := str(SaveManager.get_value("selected_character", GameState.current_character))
	var unlocked: Array = SaveManager.get_value("characters_unlocked", ["kestrel_9"])
	if char_id not in unlocked:
		char_id = "kestrel_9"
	GameState.current_character = char_id
	var mesh_root := player.get_node("PlayerMesh") as Node3D
	for c in mesh_root.get_children():
		c.queue_free()

	var rig: Node3D = ModularHeroBuilder.build(char_id)
	var animator := rig.get_node_or_null("CharacterAnimator") as CharacterAnimator
	if animator:
		player.set_animator(animator)
	rig.name = "CharacterModel"
	mesh_root.add_child(rig)

	var col := player.get_node("CollisionShape3D") as CollisionShape3D
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.6
	col.shape = shape
	col.position = Vector3(0, 0.9, 0)

	player.add_to_group("player")
	player.player_hit.connect(_on_player_hit)
	player.health_changed.connect(_hud_health_changed)
	player.player_defeated.connect(_on_player_defeated)
	player.lane_changed.connect(_on_lane_changed)
	player.state_changed.connect(_on_player_state_changed)
	player.ability_activated.connect(_on_ability_activated)

	var registry := CharacterRegistry.new()
	var cd := registry.get_character(char_id)
	if cd:
		var levels: Dictionary = SaveManager.get_value("character_levels", {})
		var speed_level := int(levels.get("%s_speed" % char_id, 0))
		var jump_level := int(levels.get("%s_jump" % char_id, 0))
		player.speed_multiplier = cd.base_speed_modifier * (1.0 + speed_level * 0.02)
		player.move_speed = GameState.base_speed * player.speed_multiplier
		player.jump_force *= cd.jump_modifier * (1.0 + jump_level * 0.03)


func _setup_systems() -> void:
	level_gen.level_root = level_root
	level_gen.player = player
	level_gen.segment_factory_mode = true
	level_gen.current_district = _get_district()

	enemy_dir.player = player
	enemy_dir.level_root = level_root
	enemy_dir.procedural_mode = true
	enemy_dir.enemy_types = ENEMY_TYPES

	combat.player = player
	combat.flow_system = flow_sys
	combat.enemy_director = enemy_dir

	camera.follow_target = player.get_path()
	if camera.has_method("set_flow_system"):
		camera.set_flow_system(flow_sys)

	GameState.run_reset.connect(_on_run_reset)
	GameState.state_changed.connect(_on_game_state_changed)


func _setup_hud() -> void:
	var HudScript := load("res://scripts/ui/hud.gd")
	_hud = HudScript.new()
	hud_layer.add_child(_hud)
	_hud.pause_requested.connect(_on_pause_requested)

	GameState.score_changed.connect(func(s): _hud.update_score(s))
	GameState.shards_changed.connect(func(s): _hud.update_shards(s))
	GameState.shards_changed.connect(_on_shards_changed)
	GameState.flow_changed.connect(func(v, t): _hud.update_flow(v / 100.0, int(t)))
	GameState.flow_changed.connect(_on_flow_changed)
	GameState.speed_changed.connect(func(s): _hud.update_speed(s * 2.4))
	combat.combo_updated.connect(_on_combo_changed)

	_update_hud_objective()
	_hud.update_health(player.current_health, player.max_health)


func _setup_touch() -> void:
	if DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or OS.has_feature("web"):
		var TouchScript := load("res://scripts/ui/touch_controls.gd")
		_touch_controls = TouchScript.new()
		hud_layer.add_child(_touch_controls)


func _start_run() -> void:
	PerformanceManager.start_session()
	_run_active = true
	_segment_index = 0
	_enemies_defeated = 0
	_boss_defeated = false
	_best_combo = 0

	var mission := MissionManager.get_current_mission()
	if mission.is_empty() and MissionManager.is_endless_mode:
		_mission_distance = 99999.0
		AudioManager.play_music("endless_run")
	elif not mission.is_empty():
		_mission_distance = mission.get("target_distance", 500.0)
		_is_boss_mission = mission.get("is_boss", false)
		var district: int = mission.get("district", 0)
		level_gen.current_district = district
		GameState.is_tutorial = mission.get("is_tutorial", false)
		AudioManager.play_music("district_%d" % (district + 1))
	else:
		_mission_distance = 300.0
		GameState.is_tutorial = true
		AudioManager.play_music("district_1")

	_apply_district_atmosphere(level_gen.current_district)

	GameState.change_state(GameState.State.GAMEPLAY)
	_hud.update_score(0)
	_hud.update_shards(0)
	_hud.update_flow(0.0, 0)
	_hud.update_speed(GameState.current_speed * 2.4)


func _apply_district_atmosphere(district: int) -> void:
	var world := $WorldEnvironment as WorldEnvironment
	var light := $DirectionalLight3D as DirectionalLight3D
	if world == null or world.environment == null:
		return
	var env := world.environment
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial if env.sky else null
	match district:
		0:
			if sky_mat:
				sky_mat.sky_top_color = Color("#2e6ead")
				sky_mat.sky_horizon_color = Color("#a7d9e8")
				sky_mat.ground_horizon_color = Color("#567b91")
			env.ambient_light_color = Color("#9ac8e0")
			env.ambient_light_energy = 0.82
			env.fog_light_color = Color("#7aa9be")
			env.fog_density = 0.0015
			light.light_color = Color("#fff1c9")
			light.light_energy = 1.15
		1:
			if sky_mat:
				sky_mat.sky_top_color = Color("#291d42")
				sky_mat.sky_horizon_color = Color("#d36a3c")
				sky_mat.ground_horizon_color = Color("#472c32")
			env.ambient_light_color = Color("#d17758")
			env.ambient_light_energy = 0.6
			env.fog_light_color = Color("#8b4b42")
			env.fog_density = 0.003
			light.light_color = Color("#ffb36b")
			light.light_energy = 0.95
		2:
			if sky_mat:
				sky_mat.sky_top_color = Color("#050817")
				sky_mat.sky_horizon_color = Color("#241757")
				sky_mat.ground_horizon_color = Color("#100b2a")
			env.ambient_light_color = Color("#46358f")
			env.ambient_light_energy = 0.48
			env.fog_light_color = Color("#25164d")
			env.fog_density = 0.005
			light.light_color = Color("#9ea8ff")
			light.light_energy = 0.72


func _physics_process(delta: float) -> void:
	if not _run_active or GameState.current_state != GameState.State.GAMEPLAY:
		return

	_check_mission_progress()
	_check_boss_spawn()
	if _boss and is_instance_valid(_boss) and not _boss_defeated:
		# Boss encounters remain staged a readable distance ahead while the route
		# continues moving beneath the player.
		_boss.global_position = Vector3(0.0, 0.0, player.global_position.z - 9.0)


func _check_mission_progress() -> void:
	var dist := GameState.distance_traveled
	MissionManager.update_objective("distance", dist)
	if dist >= _mission_distance and player.current_health == player.max_health:
		MissionManager.update_objective("no_hit", 1)

	if _is_boss_mission and _boss and _boss_defeated:
		_complete_run(true)
		return

	if not _is_boss_mission and dist >= _mission_distance:
		if MissionManager.is_daily_mode:
			if MissionManager.check_objectives():
				_complete_run(true)
		elif not GameState.is_tutorial or MissionManager.check_objectives():
			_complete_run(true)


func _check_boss_spawn() -> void:
	if not _is_boss_mission or _boss != null:
		return
	if GameState.distance_traveled < _mission_distance * 0.7:
		return
	_spawn_boss()


func _spawn_boss() -> void:
	var mission := MissionManager.get_current_mission()
	var boss_id: String = mission.get("boss_id", "")
	if boss_id.is_empty():
		return

	var BossScript: Script
	match boss_id:
		"coil_warden":
			BossScript = load("res://scripts/enemies/boss_coil_warden.gd")
		"glass_mantis":
			BossScript = load("res://scripts/enemies/boss_glass_mantis.gd")
		"null_architect":
			BossScript = load("res://scripts/enemies/boss_null_architect.gd")
		_:
			return

	_boss = CharacterBody3D.new()
	_boss.set_script(BossScript)
	_boss.name = "Boss"
	_boss.position = Vector3(0, 0, player.position.z - 40.0)
	level_root.add_child(_boss)
	if _boss.has_signal("boss_defeated"):
		_boss.boss_defeated.connect(_on_boss_defeated)
	if _boss.has_signal("health_changed"):
		_boss.health_changed.connect(_hud.update_boss_health)
	if _boss.has_signal("phase_changed"):
		_boss.phase_changed.connect(_on_boss_phase_changed)
	_hud.show_boss(str(_boss.boss_name), float(_boss.max_health))
	if _boss.has_method("activate"):
		_boss.activate(player)


func _on_boss_defeated() -> void:
	_boss_defeated = true
	MissionManager.update_objective("boss_defeat", 1)
	GameState.add_score(5000)
	AudioManager.play_sfx("boss_defeat")
	_hud.hide_boss()


func _on_boss_phase_changed(phase: int) -> void:
	if phase >= 1 and phase <= 3:
		_hud.update_boss_phase(phase)
		AudioManager.play_sfx("boss_phase")


func _complete_run(success: bool) -> void:
	if not _run_active:
		return
	_run_active = false
	PlatformBridge.gameplay_stop()
	print("RUN_PERFORMANCE ", JSON.stringify(PerformanceManager.capture_snapshot()))

	if success:
		player.enter_state(player.PlayerState.VICTORY)
		MissionManager.complete_mission()
	else:
		player.enter_state(player.PlayerState.DEFEAT)
		MissionManager.fail_mission()

	await get_tree().create_timer(1.5).timeout
	_show_results(success)


func _show_results(success: bool) -> void:
	var ResultsScript := load("res://scripts/ui/results_screen.gd")
	var results: Control = ResultsScript.new()
	get_tree().root.add_child(results)

	var mission := MissionManager.get_current_mission()
	results.show_results({
		"success": success,
		"mission_name": mission.get("name", "Run"),
		"score": GameState.score,
		"shards": GameState.aether_shards + mission.get("reward_shards", 0) if success else GameState.aether_shards,
		"best_combo": _best_combo,
		"flow_tier": GameState.FlowTier.keys()[GameState.flow_tier],
		"objectives": _format_objectives(),
	})

	results.menu_pressed.connect(func():
		results.queue_free()
		get_tree().change_scene_to_file("res://scenes/menus/menu_root.tscn")
	)
	results.retry_pressed.connect(func():
		results.queue_free()
		GameState.reset_run()
		get_tree().reload_current_scene()
	)
	results.next_mission_pressed.connect(func():
		results.queue_free()
		var next_idx := MissionManager.current_mission_index + 1
		if next_idx < MissionManager.missions.size():
			MissionManager.start_mission(next_idx)
		get_tree().reload_current_scene()
	)
	results.double_rewards_pressed.connect(func():
		AdService.request_rewarded_ad("double_shards")
		AdService.reward_granted.connect(func(rt):
			if rt == "double_shards":
				results.apply_double_rewards()
		, CONNECT_ONE_SHOT)
	)


func _on_player_hit(_damage: int) -> void:
	_hud.update_health(player.current_health, player.max_health)
	flow_sys.reduce_flow(15.0)
	AudioManager.play_sfx("hit")
	if player.combo_count > _best_combo:
		_best_combo = player.combo_count


func _hud_health_changed(current: int, maximum: int) -> void:
	if _hud:
		_hud.update_health(current, maximum)


func _on_ability_activated(character_id: String) -> void:
	match character_id:
		"kestrel_9":
			_hud.show_ability("RIFT DASH")
			_temporary_invulnerability(1.5)
		"ember_relay":
			_hud.show_ability("IGNITION PULSE")
			enemy_dir.damage_all(30)
		"halcyon":
			_hud.show_ability("BARRIER CASCADE")
			_temporary_invulnerability(3.0)
		"pulse_warden":
			_hud.show_ability("EMP STRIKE")
			enemy_dir.stun_all(2.0)
		"drift_echo":
			_hud.show_ability("ECHO SPLIT")
			_temporary_invulnerability(4.0)
		"vector_crown":
			_hud.show_ability("GEOMETRY WARP")
			_clear_nearby_obstacles(level_root)
	GameState.add_score(250)
	flow_sys.add_flow(12.0, "ability")


func _temporary_invulnerability(duration: float) -> void:
	player.is_invincible = true
	await get_tree().create_timer(duration).timeout
	if is_instance_valid(player) and player.current_state != player.PlayerState.PERFECT_DODGE:
		player.is_invincible = false


func _clear_nearby_obstacles(node: Node) -> void:
	for child in node.get_children():
		if child is Area3D and child.get_meta("obstacle_type", "") != "":
			var area := child as Area3D
			var dz := area.global_position.z - player.global_position.z
			if dz < 0.0 and dz > -40.0:
				area.queue_free()
		else:
			_clear_nearby_obstacles(child)


func _on_player_defeated() -> void:
	_complete_run(false)


func _on_lane_changed(_lane: int) -> void:
	MissionManager.update_objective("lane_change", 1)
	flow_sys.add_flow(2.0, "lane")
	_update_hud_objective()


func _on_player_state_changed(_old, new_state) -> void:
	match new_state:
		player.PlayerState.JUMP_RISE:
			MissionManager.update_objective("jump", 1)
			flow_sys.add_flow(3.0, "jump")
		player.PlayerState.SLIDE:
			MissionManager.update_objective("slide", 1)
		player.PlayerState.WALL_RUN_LEFT, player.PlayerState.WALL_RUN_RIGHT:
			MissionManager.update_objective("wall_run", 1)
		player.PlayerState.PERFECT_DODGE:
			MissionManager.update_objective("dodge", 1)
			flow_sys.add_flow(10.0, "dodge")
			AudioManager.play_sfx("perfect_dodge")
		player.PlayerState.FILAMENT_PULL:
			MissionManager.update_objective("filament", 1)
			_damage_active_boss(16.0)
		player.PlayerState.ATTACK:
			if not _damage_active_boss(10.0):
				combat.perform_attack()
		player.PlayerState.FINISHER:
			if combat.perform_finisher():
				MissionManager.update_objective("finisher", 1)
	_update_hud_objective()


func _on_shards_changed(total: int) -> void:
	for obj in MissionManager.mission_objectives:
		if obj.get("type", "") == "shards":
			obj["current"] = minf(float(total), float(obj.get("target", 1)))
			obj["completed"] = obj["current"] >= float(obj.get("target", 1))
	_update_hud_objective()


func _on_combo_changed(value: int) -> void:
	_set_absolute_objective("combo", value)


func _on_flow_changed(_value: float, tier: GameState.FlowTier) -> void:
	_set_absolute_objective("flow_tier", int(tier))


func _set_absolute_objective(type: String, value: float) -> void:
	for obj in MissionManager.mission_objectives:
		if obj.get("type", "") == type:
			obj["current"] = minf(value, float(obj.get("target", 1)))
			obj["completed"] = obj["current"] >= float(obj.get("target", 1))
	_update_hud_objective()


func _damage_active_boss(amount: float) -> bool:
	if _boss == null or not is_instance_valid(_boss) or _boss_defeated:
		return false
	if not _boss.get("is_active"):
		return true
	if _boss.has_method("take_damage"):
		_boss.take_damage(amount)
		AudioManager.play_sfx("enemy_hit")
		GameState.add_score(int(amount * 5.0))
		return true
	return false


func _on_pause_requested() -> void:
	if GameState.current_state == GameState.State.PAUSED:
		return
	GameState.change_state(GameState.State.PAUSED)
	PlatformBridge.gameplay_stop()
	var PauseScript := load("res://scripts/ui/pause_menu.gd")
	_pause_menu = PauseScript.new()
	add_child(_pause_menu)
	_pause_menu.resumed.connect(_on_resume)
	_pause_menu.restart_requested.connect(_on_restart)
	_pause_menu.quit_to_menu_requested.connect(_on_quit_to_menu)
	_pause_menu.show_menu()


func _on_resume() -> void:
	if _pause_menu:
		_pause_menu.queue_free()
		_pause_menu = null
	GameState.change_state(GameState.State.GAMEPLAY)
	PlatformBridge.gameplay_start()


func _on_quit_to_menu() -> void:
	PlatformBridge.gameplay_stop()
	get_tree().change_scene_to_file("res://scenes/menus/menu_root.tscn")


func _on_restart() -> void:
	PlatformBridge.gameplay_stop()
	get_tree().paused = false
	GameState.reset_run()
	get_tree().reload_current_scene()


func _on_run_reset() -> void:
	_enemies_defeated = 0
	_boss_defeated = false


func _on_game_state_changed(_old, new_state) -> void:
	if new_state == GameState.State.GAMEPLAY:
		_run_active = true


func _get_district() -> int:
	var mission := MissionManager.get_current_mission()
	return mission.get("district", 0)


func _format_objectives() -> Array:
	var lines: Array = []
	for obj in MissionManager.mission_objectives:
		var mark := "DONE" if obj.get("completed", false) else "MISS"
		lines.append("%s  %s" % [mark, obj.get("description", "")])
	return lines


func _update_hud_objective() -> void:
	var objs := MissionManager.mission_objectives
	if objs.is_empty():
		_hud.update_objective("")
		return
	for obj in objs:
		if not obj.get("completed", false):
			_hud.update_objective(obj.get("description", ""))
			return
	_hud.update_objective("Objective complete!")


func on_enemy_defeated() -> void:
	_enemies_defeated += 1
	MissionManager.update_objective("enemies", 1)
	GameState.add_score(100)
	flow_sys.add_flow(5.0, "kill")
	_update_hud_objective()
