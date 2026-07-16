## mission_manager.gd — Mission lifecycle singleton (Autoload)
extends Node

const MissionDataScript := preload("res://scripts/gameplay/mission_data.gd")

signal mission_started(index: int)
signal mission_completed(index: int)
signal mission_failed(index: int)
signal objective_updated(objective_id: String, progress: float)

var missions: Array[Dictionary] = []
var current_mission_index: int = -1
var mission_objectives: Array[Dictionary] = []
var is_endless_mode: bool = false
var is_daily_mode: bool = false
var _objective_trackers: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensure_missions_loaded()


func ensure_missions_loaded() -> bool:
	if missions.size() == 15:
		return true
	_load_missions_from_data()
	if missions.size() != 15:
		push_error("MissionManager: expected 15 canonical missions, loaded %d" % missions.size())
		return false
	return true


func _load_missions_from_data() -> void:
	missions.clear()
	for md in MissionDataScript.get_all_missions():
		var district: int = md.district
		var is_boss: bool = md.mission_type == MissionDataScript.MissionType.BOSS
		var is_tutorial: bool = md.mission_type == MissionDataScript.MissionType.TUTORIAL
		missions.append({
			"id": md.id,
			"name": md.display_name,
			"description": md.description,
			"district": district,
			"difficulty": md.difficulty,
			"target_distance": md.target_distance,
			"target_score": md.target_score,
			"objectives": md.objectives.duplicate(true),
			"unlock_requirement": md.unlock_requirement,
			"boss_id": md.boss_id,
			"is_boss": is_boss,
			"is_tutorial": is_tutorial,
			"reward_shards": md.reward_shards,
			"reward_tokens": md.reward_tokens,
		})


func start_mission(index: int) -> void:
	if index < 0 or index >= missions.size():
		push_warning("MissionManager: invalid mission index %d" % index)
		return
	current_mission_index = index
	is_endless_mode = false
	is_daily_mode = false
	var data := missions[index]
	mission_objectives = _build_objectives(data)
	_objective_trackers.clear()
	GameState.current_mission = index
	GameState.reset_run()
	GameState.aether_shards = 0
	GameState.core_tokens = 0
	GameState.change_state(GameState.State.GAMEPLAY)
	mission_started.emit(index)


func start_endless() -> void:
	is_endless_mode = true
	is_daily_mode = false
	current_mission_index = -1
	mission_objectives = [
		{"id": "distance", "type": "distance", "description": "Survive as long as possible", "target": 99999.0, "current": 0.0, "completed": false},
	]
	_objective_trackers.clear()
	GameState.current_mission = -1
	GameState.reset_run()
	GameState.change_state(GameState.State.GAMEPLAY)
	mission_started.emit(-1)


func start_daily() -> void:
	is_endless_mode = false
	is_daily_mode = true
	current_mission_index = -1
	mission_objectives = [
		{"id": "distance", "type": "distance", "description": "Cross 650m", "target": 650.0, "current": 0.0, "completed": false},
		{"id": "lane_change", "type": "lane_change", "description": "Make 12 clean lane changes", "target": 12.0, "current": 0.0, "completed": false},
	]
	_objective_trackers.clear()
	GameState.current_mission = -1
	GameState.reset_run()
	GameState.change_state(GameState.State.GAMEPLAY)
	mission_started.emit(-1)


func complete_mission() -> void:
	var idx := current_mission_index
	if is_daily_mode:
		var daily: Dictionary = SaveManager.get_value("daily_challenge", {})
		var today := Time.get_date_string_from_system()
		if daily.get("last_date", "") != today or not daily.get("completed", false):
			SaveManager.set_value("aether_shards", int(SaveManager.get_value("aether_shards", 0)) + 150 + GameState.aether_shards)
			SaveManager.set_value("daily_challenge", {"last_date": today, "completed": true})
	if idx >= 0 and idx < missions.size():
		var mid: String = missions[idx].get("id", "")
		var high_scores: Dictionary = SaveManager.get_value("high_scores", {})
		high_scores[mid] = maxi(int(high_scores.get(mid, 0)), GameState.score)
		SaveManager.set_value("high_scores", high_scores)
		var completed: Array = SaveManager.get_value("missions_completed", [])
		if mid not in completed:
			completed.append(mid)
			SaveManager.set_value("missions_completed", completed)
		var shards: int = missions[idx].get("reward_shards", 0) + GameState.aether_shards
		var tokens: int = missions[idx].get("reward_tokens", 0)
		SaveManager.set_value("aether_shards", SaveManager.get_value("aether_shards", 0) + shards)
		SaveManager.set_value("core_tokens", SaveManager.get_value("core_tokens", 0) + tokens)
	GameState.change_state(GameState.State.RESULTS)
	mission_completed.emit(idx)


func fail_mission() -> void:
	var idx := current_mission_index
	if is_endless_mode:
		SaveManager.set_value("endless_best", maxi(int(SaveManager.get_value("endless_best", 0)), GameState.score))
	GameState.change_state(GameState.State.RESULTS)
	mission_failed.emit(idx)


func get_current_mission() -> Dictionary:
	if current_mission_index < 0 or current_mission_index >= missions.size():
		if is_daily_mode:
			return {"name": "Daily Rift", "target_distance": 650.0, "district": Time.get_date_dict_from_system().get("day", 1) % 3, "reward_shards": 150, "reward_tokens": 0}
		if is_endless_mode:
			return {"name": "Endless Run", "target_distance": 99999.0, "district": 0}
		return {}
	return missions[current_mission_index]


func get_mission_data(index: int) -> Dictionary:
	if index < 0 or index >= missions.size():
		return {}
	return missions[index]


func is_mission_completed(mission_id: String) -> bool:
	var completed: Array = SaveManager.get_value("missions_completed", [])
	return mission_id in completed


func is_mission_unlocked(mission_id: String) -> bool:
	for m in missions:
		if m.get("id", "") == mission_id:
			var req: String = m.get("unlock_requirement", "")
			if req.is_empty():
				return true
			return is_mission_completed(req)
	return false


func update_objective(obj_type: String, amount: float) -> void:
	for obj in mission_objectives:
		var otype: String = obj.get("type", obj.get("id", ""))
		if otype != obj_type:
			continue
		if obj_type == "distance":
			obj["current"] = amount
		else:
			obj["current"] = minf(obj.get("current", 0.0) + amount, obj.get("target", 1.0))
		if obj["current"] >= obj.get("target", 1.0):
			obj["completed"] = true
		objective_updated.emit(otype, obj["current"] / maxf(obj.get("target", 1.0), 1.0))
		break

	# Flow tier objectives
	if obj_type == "flow_tier" or obj_type == "flow":
		for obj in mission_objectives:
			if obj.get("type", "") == "flow_tier":
				if GameState.flow_tier >= int(obj.get("target", 1)):
					obj["current"] = obj.get("target", 1.0)
					obj["completed"] = true

	check_objectives()


func check_objectives() -> bool:
	if mission_objectives.is_empty():
		return false
	for obj in mission_objectives:
		if not obj.get("completed", false):
			return false
	return true


func _build_objectives(mission_data: Dictionary) -> Array[Dictionary]:
	var objs: Array[Dictionary] = []
	for raw in mission_data.get("objectives", []):
		objs.append({
			"id": raw.get("type", "obj"),
			"type": raw.get("type", "obj"),
			"description": raw.get("description", ""),
			"target": float(raw.get("target", 1)),
			"current": 0.0,
			"completed": false,
		})
	return objs
