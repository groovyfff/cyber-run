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


func _setup_player() -> void:
	var char_id: String = GameState.current_character
	var mesh_root := player.get_node("PlayerMesh") as Node3D
	for c in mesh_root.get_children():
		c.queue_free()

	var rig: Node3D
	if char_id == "kestrel_9" or not _use_debug_primitives():
		rig = ModularHeroBuilder.build(char_id)
		var animator := rig.get_node_or_null("CharacterAnimator") as CharacterAnimator
		if animator:
			player.set_animator(animator)
	else:
		rig = CharacterModelBuilder.build_character(char_id)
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
	player.player_defeated.connect(_on_player_defeated)
	player.lane_changed.connect(_on_lane_changed)
	player.state_changed.connect(_on_player_state_changed)

	var registry := CharacterRegistry.new()
	var cd := registry.get_character(char_id)
	if cd:
		player.move_speed = GameState.base_speed * cd.base_speed_modifier
		player.jump_force *= cd.jump_modifier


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
	GameState.flow_changed.connect(func(v, t): _hud.update_flow(v / 100.0, int(t)))
	GameState.speed_changed.connect(func(s): _hud.update_speed(s * 2.4))

	_update_hud_objective()


func _setup_touch() -> void:
	if DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or OS.has_feature("web"):
		var TouchScript := load("res://scripts/ui/touch_controls.gd")
		_touch_controls = TouchScript.new()
		hud_layer.add_child(_touch_controls)


func _start_run() -> void:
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

	GameState.change_state(GameState.State.GAMEPLAY)
	_hud.update_score(0)
	_hud.update_shards(0)
	_hud.update_flow(0.0, 0)


func _physics_process(delta: float) -> void:
	if not _run_active or GameState.current_state != GameState.State.GAMEPLAY:
		return

	_check_mission_progress()
	_check_boss_spawn()


func _publish_web_state() -> void:
	var boss_id := ""
	var boss_phase := -1
	if _boss:
		boss_id = _boss.boss_name if _boss.get("boss_name") else "boss"
		if _boss.get("current_phase") != null:
			boss_phase = int(_boss.current_phase)
	var payload := {
		"scene": "Gameplay",
		"game_mode": "endless" if MissionManager.is_endless_mode else "mission",
		"mission_id": MissionManager.get_current_mission().get("id", ""),
		"game_state": GameState.State.keys()[GameState.current_state],
		"player_state": player.PlayerState.keys()[player.current_state] if player else "",
		"player_spawned": true,
		"paused": GameState.current_state == GameState.State.PAUSED or get_tree().paused,
		"boss_id": boss_id,
		"boss_phase": boss_phase,
		"results_visible": GameState.current_state == GameState.State.RESULTS,
		"distance": GameState.distance_traveled,
		"qa_enabled": true,
	}
	JavaScriptBridge.eval("window.__aetherlineState = %s;" % JSON.stringify(payload))


func _check_mission_progress() -> void:
	var dist := GameState.distance_traveled
	MissionManager.update_objective("distance", dist)

	if _is_boss_mission and _boss and _boss_defeated:
		_complete_run(true)
		return

	if not _is_boss_mission and dist >= _mission_distance:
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
	if _boss.has_method("activate"):
		_boss.activate(player)


func _on_boss_defeated() -> void:
	_boss_defeated = true
	MissionManager.update_objective("boss_defeat", 1)
	GameState.add_score(5000)
	AudioManager.play_sfx("boss_defeat")


func _complete_run(success: bool) -> void:
	if not _run_active:
		return
	_run_active = false
	PlatformBridge.gameplay_stop()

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
	flow_sys.reduce_flow(15.0)
	AudioManager.play_sfx("hit")
	if player.combo_count > _best_combo:
		_best_combo = player.combo_count


func _on_player_defeated() -> void:
	_complete_run(false)


func _on_lane_changed(_lane: int) -> void:
	MissionManager.update_objective("lane_change", 1)
	flow_sys.add_flow(2.0, "lane")


func _on_player_state_changed(_old, new_state) -> void:
	match new_state:
		player.PlayerState.JUMP_RISE:
			MissionManager.update_objective("jump", 1)
			flow_sys.add_flow(3.0, "jump")
		player.PlayerState.SLIDE:
			MissionManager.update_objective("slide", 1)
		player.PlayerState.PERFECT_DODGE:
			MissionManager.update_objective("dodge", 1)
			flow_sys.add_flow(10.0, "dodge")
			AudioManager.play_sfx("perfect_dodge")
		player.PlayerState.FILAMENT_PULL:
			MissionManager.update_objective("filament", 1)
		player.PlayerState.ATTACK:
			combat.perform_attack()
		player.PlayerState.FINISHER:
			MissionManager.update_objective("finisher", 1)


func _on_pause_requested() -> void:
	if GameState.current_state == GameState.State.PAUSED:
		return
	GameState.change_state(GameState.State.PAUSED)
	PlatformBridge.gameplay_stop()
	var PauseScript := load("res://scripts/ui/pause_menu.gd")
	_pause_menu = PauseScript.new()
	add_child(_pause_menu)
	_pause_menu.resumed.connect(_on_resume)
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
		var mark := "✓" if obj.get("completed", false) else "○"
		lines.append("%s %s" % [mark, obj.get("description", "")])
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


func _use_debug_primitives() -> bool:
	return OS.is_debug_build() and SaveManager.get_value("debug_primitive_models", false)


func qa_force_complete(success: bool) -> void:
	if not QABridge.enabled:
		return
	if success:
		var mission := MissionManager.get_current_mission()
		if not mission.is_empty():
			GameState.distance_traveled = mission.get("target_distance", 300.0) + 10.0
		if _is_boss_mission and _boss and not _boss_defeated:
			qa_defeat_boss()
		_complete_run(true)
	else:
		_complete_run(false)


func qa_defeat_boss() -> bool:
	if _boss == null:
		return false
	if _boss.has_method("take_damage"):
		_boss.take_damage(99999.0)
	_boss_defeated = true
	return true


func qa_advance_boss_phase() -> bool:
	if _boss == null or not _boss.has_method("take_damage"):
		return false
	var max_hp: float = _boss.max_health if _boss.get("max_health") else 300.0
	_boss.take_damage(max_hp * 0.34)
	return true


func qa_spawn_boss_now() -> void:
	if _boss == null:
		_spawn_boss()


func qa_force_pause() -> void:
	if GameState.current_state == GameState.State.PAUSED:
		return
	_on_pause_requested()


func qa_force_resume() -> void:
	if GameState.current_state != GameState.State.PAUSED:
		return
	_on_resume()


func qa_enable_touch_hud() -> void:
	if _touch_controls and _touch_controls.has_method("qa_force_visible"):
		_touch_controls.qa_force_visible()
