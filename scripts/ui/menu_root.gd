## Menu root — navigation hub for all menu screens.
extends Control

var _current_screen: Control
var _screens: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	PlatformBridge.loading_stop()
	GameState.change_state(GameState.State.MENU)
	_show_screen("main_menu")


func _show_screen(screen_name: String) -> void:
	if _current_screen:
		_current_screen.queue_free()
		_current_screen = null

	var script_path := ""
	match screen_name:
		"main_menu":
			script_path = "res://scripts/ui/main_menu.gd"
		"missions":
			script_path = "res://scripts/ui/mission_select.gd"
		"characters":
			script_path = "res://scripts/ui/character_select.gd"
		"settings":
			script_path = "res://scripts/ui/settings_screen.gd"
		"credits":
			script_path = "res://scripts/ui/credits_screen.gd"
		"upgrade":
			script_path = "res://scripts/ui/upgrade_screen.gd"
		"daily":
			script_path = "res://scripts/ui/daily_challenge.gd"
		_:
			return

	var scr: Script = load(script_path)
	_current_screen = scr.new()
	_current_screen.name = screen_name
	add_child(_current_screen)
	_connect_screen_signals(screen_name)


func _connect_screen_signals(screen_name: String) -> void:
	match screen_name:
		"main_menu":
			_current_screen.play_pressed.connect(_on_play, CONNECT_DEFERRED)
			_current_screen.missions_pressed.connect(func(): call_deferred("_show_screen", "missions"), CONNECT_DEFERRED)
			_current_screen.characters_pressed.connect(func(): call_deferred("_show_screen", "characters"), CONNECT_DEFERRED)
			_current_screen.endless_pressed.connect(_on_endless)
			_current_screen.daily_pressed.connect(func(): call_deferred("_show_screen", "daily"), CONNECT_DEFERRED)
			_current_screen.upgrades_pressed.connect(func(): call_deferred("_show_screen", "upgrade"), CONNECT_DEFERRED)
			_current_screen.settings_pressed.connect(func(): call_deferred("_show_screen", "settings"), CONNECT_DEFERRED)
			_current_screen.credits_pressed.connect(func(): call_deferred("_show_screen", "credits"), CONNECT_DEFERRED)
		"missions":
			_current_screen.back_pressed.connect(func(): call_deferred("_show_screen", "main_menu"), CONNECT_DEFERRED)
			_current_screen.mission_selected.connect(_on_mission_selected, CONNECT_DEFERRED)
		"characters":
			_current_screen.back_pressed.connect(func(): call_deferred("_show_screen", "main_menu"), CONNECT_DEFERRED)
			_current_screen.character_selected.connect(_on_character_selected)
		"settings", "credits", "upgrade", "daily":
			if _current_screen.has_signal("back_pressed"):
				_current_screen.back_pressed.connect(func(): call_deferred("_show_screen", "main_menu"), CONNECT_DEFERRED)
			if screen_name == "daily" and _current_screen.has_signal("start_pressed"):
				_current_screen.start_pressed.connect(_on_daily, CONNECT_DEFERRED)


func _on_play() -> void:
	call_deferred("_show_screen", "missions")


func _on_endless() -> void:
	MissionManager.start_endless()
	_go_gameplay()


func _on_daily() -> void:
	MissionManager.start_daily()
	_go_gameplay()


func _on_mission_selected(mission_id: String) -> void:
	for i in MissionManager.missions.size():
		if MissionManager.missions[i].get("id", "") == mission_id:
			if MissionManager.is_mission_unlocked(mission_id):
				MissionManager.start_mission(i)
				_go_gameplay()
			return


func _on_character_selected(character_id: String) -> void:
	GameState.current_character = character_id
	SaveManager.set_value("selected_character", character_id)


func _start_mission(index: int) -> void:
	MissionManager.start_mission(index)
	_go_gameplay()


func _go_gameplay() -> void:
	PlatformBridge.loading_start()
	get_tree().call_deferred("change_scene_to_file", "res://scenes/gameplay/gameplay.tscn")
