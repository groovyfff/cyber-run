## QA bridge — development-only polling hooks for browser automation.
## Active on localhost or ?qa=1. Disabled on production CrazyGames host.
extends Node

signal qa_command_executed(command: String, ok: bool)

var enabled: bool = false
var last_error: String = ""
var last_cmd: String = ""
var _state: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web") or OS.has_feature("editor"):
		enabled = true


func _process(_delta: float) -> void:
	if not enabled or not OS.has_feature("web"):
		return
	_state = _collect_state()
	_publish_state()
	_poll_command()


func _qa_commands_allowed() -> bool:
	var result: Variant = JavaScriptBridge.eval(
		"""(function() {
			try {
				if (window.__AETHERLINE_QA_MODE__ === true) return true;
				var h = window.location.hostname;
				return h === 'localhost' || h === '127.0.0.1';
			} catch (e) { return false; }
		})();"""
	)
	return result == true


func is_enabled() -> bool:
	return enabled


func _publish_state() -> void:
	var payload := _state.duplicate(true)
	payload["qa_enabled"] = _qa_commands_allowed()
	var json := JSON.stringify(payload)
	JavaScriptBridge.eval("window.__aetherlineState = %s;" % json)


func _poll_command() -> void:
	var raw: Variant = JavaScriptBridge.eval(
		"""(function() {
			var c = window.__aetherlinePendingCmd;
			window.__aetherlinePendingCmd = null;
			return c ? JSON.stringify(c) : '';
		})();"""
	)
	if raw == null or str(raw).is_empty():
		return
	var parsed: Variant = JSON.parse_string(str(raw))
	if parsed == null or not (parsed is Array) or parsed.is_empty():
		return
	var cmd: String = str(parsed[0])
	var params: Array = parsed[1] if parsed.size() > 1 and parsed[1] is Array else []
	var ok := _run_command(cmd, params)
	qa_command_executed.emit(cmd, ok)


func _run_command(cmd: String, params: Array) -> bool:
	last_error = ""
	last_cmd = cmd
	match cmd:
		"start_tutorial":
			return _start_mission_index(0)
		"start_campaign":
			return _start_mission_index(int(params[0]) if not params.is_empty() else 1)
		"start_boss":
			return _start_boss(str(params[0]) if not params.is_empty() else "coil_warden")
		"start_endless":
			return _start_endless()
		"pause":
			return _pause_game()
		"resume":
			return _resume_game()
		"complete_mission":
			return _complete_mission()
		"fail_run":
			return _fail_run()
		"return_menu":
			return _return_menu()
		"simulate_input":
			return _simulate_input(str(params[0]) if not params.is_empty() else "")
		"unlock_characters":
			return _unlock_characters()
		"unlock_missions":
			return _unlock_missions()
		"advance_boss_phase":
			return _advance_boss_phase()
		"defeat_boss":
			return _defeat_boss()
		"spawn_boss":
			return _spawn_boss_now()
		"open_missions":
			return _open_menu_screen("missions")
		"open_characters":
			return _open_menu_screen("characters")
		"select_character":
			return _select_character(str(params[0]) if not params.is_empty() else "kestrel_9")
		"enable_touch_hud":
			return _enable_touch_hud()
		_:
			last_error = "unknown command: %s" % cmd
			return false


func _start_mission_index(index: int) -> bool:
	if index < 0 or index >= MissionManager.missions.size():
		last_error = "invalid mission index"
		return false
	MissionManager.start_mission(index)
	return _go_gameplay()


func _start_boss(boss_id: String) -> bool:
	for i in MissionManager.missions.size():
		if MissionManager.missions[i].get("boss_id", "") == boss_id:
			MissionManager.start_mission(i)
			return _go_gameplay()
	last_error = "boss not found: %s" % boss_id
	return false


func _start_endless() -> bool:
	MissionManager.start_endless()
	return _go_gameplay()


func _go_gameplay() -> bool:
	var tree := get_tree()
	if tree == null:
		last_error = "no scene tree"
		return false
	var path := "res://scenes/gameplay/gameplay.tscn"
	# Immediate swap from menu; deferred when already inside gameplay/results.
	if tree.current_scene and tree.current_scene.name == "MenuRoot":
		var err: Error = tree.change_scene_to_file(path)
		if err != OK:
			last_error = "gameplay scene load failed: %s" % error_string(err)
			return false
		return true
	tree.call_deferred("change_scene_to_file", path)
	return true


func _get_gameplay() -> Node:
	var scene := get_tree().current_scene
	if scene and scene.name == "Gameplay":
		return scene
	for n in get_tree().get_nodes_in_group("gameplay_controller"):
		return n
	return null


func _pause_game() -> bool:
	var gp := _get_gameplay()
	if gp and gp.has_method("qa_force_pause"):
		gp.qa_force_pause()
		return GameState.current_state == GameState.State.PAUSED or get_tree().paused
	last_error = "gameplay not active"
	return false


func _resume_game() -> bool:
	var gp := _get_gameplay()
	if gp and gp.has_method("qa_force_resume"):
		gp.qa_force_resume()
		return GameState.current_state == GameState.State.GAMEPLAY and not get_tree().paused
	if gp and gp.has_method("_on_resume"):
		gp._on_resume()
		return GameState.current_state == GameState.State.GAMEPLAY
	last_error = "cannot resume"
	return false


func _complete_mission() -> bool:
	var gp := _get_gameplay()
	if gp == null:
		last_error = "gameplay not active"
		return false
	if gp.has_method("qa_force_complete"):
		gp.qa_force_complete(true)
		return true
	last_error = "qa_force_complete missing"
	return false


func _fail_run() -> bool:
	var gp := _get_gameplay()
	if gp and gp.has_method("qa_force_complete"):
		gp.qa_force_complete(false)
		return true
	last_error = "gameplay not active"
	return false


func _return_menu() -> bool:
	GameState.change_state(GameState.State.MENU)
	get_tree().paused = false
	MissionManager.current_mission_index = -1
	MissionManager.is_endless_mode = false
	get_tree().change_scene_to_file("res://scenes/menus/menu_root.tscn")
	return true


func _unlock_missions() -> bool:
	var ids: Array = []
	for m in MissionManager.missions:
		var mid: String = m.get("id", "")
		if not mid.is_empty():
			ids.append(mid)
	SaveManager.set_value("missions_completed", ids)
	return true


func _simulate_input(action: String) -> bool:
	if action.is_empty():
		return false
	Input.action_press(action)
	Input.action_release(action)
	InputManager.buffer_action(action)
	return true


func _unlock_characters() -> bool:
	SaveManager.set_value("characters_unlocked", [
		"kestrel_9", "ember_relay", "halcyon", "pulse_warden", "drift_echo", "vector_crown",
	])
	return true


func _advance_boss_phase() -> bool:
	var gp := _get_gameplay()
	if gp and gp.has_method("qa_advance_boss_phase"):
		return gp.qa_advance_boss_phase()
	last_error = "no boss to advance"
	return false


func _defeat_boss() -> bool:
	var gp := _get_gameplay()
	if gp and gp.has_method("qa_defeat_boss"):
		return gp.qa_defeat_boss()
	last_error = "no boss to defeat"
	return false


func _spawn_boss_now() -> bool:
	var gp := _get_gameplay()
	if gp and gp.has_method("qa_spawn_boss_now"):
		gp.qa_spawn_boss_now()
		return gp.get("_boss") != null
	last_error = "gameplay not active"
	return false


func _open_menu_screen(screen: String) -> bool:
	var menu := get_tree().current_scene
	if menu and menu.has_method("_show_screen"):
		menu._show_screen(screen)
		return true
	last_error = "menu_root not active"
	return false


func _select_character(char_id: String) -> bool:
	GameState.current_character = char_id
	SaveManager.set_value("selected_character", char_id)
	return true


func _enable_touch_hud() -> bool:
	var gp := _get_gameplay()
	if gp and gp.has_method("qa_enable_touch_hud"):
		gp.qa_enable_touch_hud()
		return true
	last_error = "gameplay not active"
	return false


func _get_perf_metrics() -> Dictionary:
	var mem_used := -1.0
	if OS.has_feature("web"):
		var raw: Variant = JavaScriptBridge.eval(
			"""(function() {
				try {
					if (performance.memory) return performance.memory.usedJSHeapSize;
				} catch(e) {}
				return -1;
			})();"""
		)
		if typeof(raw) == TYPE_FLOAT or typeof(raw) == TYPE_INT:
			mem_used = float(raw) / (1024.0 * 1024.0)
	return {
		"fps": Engine.get_frames_per_second(),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"memory_mb": mem_used,
	}


func _collect_state() -> Dictionary:
	var scene_name := ""
	if get_tree() and get_tree().current_scene:
		scene_name = get_tree().current_scene.name

	var player_state := ""
	var player_lane := 0
	var player_spawned := false
	var boss_id := ""
	var boss_phase := -1
	var paused := GameState.current_state == GameState.State.PAUSED or get_tree().paused
	var results_visible := GameState.current_state == GameState.State.RESULTS
	var menu_screen := ""

	if scene_name == "MenuRoot":
		var menu := get_tree().current_scene
		if menu and menu.get("_current_screen") and menu._current_screen:
			menu_screen = menu._current_screen.name

	var gp := _get_gameplay()
	if gp:
		if gp.get("player"):
			player_spawned = true
			player_state = gp.player.PlayerState.keys()[gp.player.current_state]
			player_lane = int(gp.player.target_lane)
		if gp.get("_boss") and gp._boss:
			boss_id = gp._boss.boss_name if gp._boss.get("boss_name") else "boss"
			if gp._boss.get("current_phase") != null:
				boss_phase = int(gp._boss.current_phase)

	var mission_id := ""
	var mission := MissionManager.get_current_mission()
	if not mission.is_empty():
		mission_id = mission.get("id", "")

	return {
		"scene": scene_name,
		"game_mode": "endless" if MissionManager.is_endless_mode else "mission",
		"mission_id": mission_id,
		"game_state": GameState.State.keys()[GameState.current_state],
		"player_state": player_state,
		"player_lane": player_lane,
		"player_spawned": player_spawned,
		"paused": paused,
		"boss_id": boss_id,
		"boss_phase": boss_phase,
		"results_visible": results_visible,
		"menu_screen": menu_screen,
		"distance": GameState.distance_traveled,
		"fatal_error": last_error,
		"last_cmd": last_cmd,
		"qa_enabled": enabled,
		"perf": _get_perf_metrics(),
	}


func get_state() -> Dictionary:
	return _state.duplicate(true)
