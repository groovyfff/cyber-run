## Player-facing mission browser. Every canonical mission is always represented.
extends Control

signal mission_selected(mission_id: String)
signal back_pressed

const COL_BG := Color("#080b18")
const COL_PANEL := Color("#141a2d")
const COL_PANEL_LOCKED := Color("#101522")
const COL_ACCENT := Color("#18d7ff")
const COL_VIOLET := Color("#9b72ff")
const COL_TEXT := Color("#f1f6ff")
const COL_DIM := Color("#8c99ad")
const COL_AMBER := Color("#ffbf47")
const COL_RED := Color("#ff5c78")
const COL_GREEN := Color("#5ce0a2")

const MissionDataScript := preload("res://scripts/gameplay/mission_data.gd")

var _missions: Array[Dictionary] = []
var _list: VBoxContainer
var _status_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_load_missions()
	_build_ui()


func _load_missions() -> void:
	_missions.clear()
	# MissionManager is authoritative. Rebuild once if an unusual autoload order left
	# it empty, then show a visible error rather than an empty ScrollContainer.
	if MissionManager.missions.is_empty() and MissionManager.has_method("ensure_missions_loaded"):
		MissionManager.ensure_missions_loaded()
	var campaign_number := 0
	for mission in MissionManager.missions:
		var is_boss: bool = mission.get("is_boss", false)
		var is_tutorial: bool = mission.get("is_tutorial", false)
		if not is_boss:
			campaign_number += 1
		var objectives: Array = mission.get("objectives", [])
		var objective_text := "Objective unavailable"
		if not objectives.is_empty():
			objective_text = str(objectives[0].get("description", objective_text))
		var mission_type := "BOSS" if is_boss else ("TUTORIAL" if is_tutorial else "CAMPAIGN")
		_missions.append({
			"id": str(mission.get("id", "")),
			"num": 0 if is_boss else campaign_number,
			"name": str(mission.get("name", "Untitled mission")),
			"district": MissionDataScript.get_district_name(mission.get("district", 0)),
			"type": mission_type,
			"objective": objective_text,
			"difficulty": clampi(int(mission.get("difficulty", 1)), 1, 5),
			"reward_shards": int(mission.get("reward_shards", 0)),
			"reward_tokens": int(mission.get("reward_tokens", 0)),
			"boss": is_boss,
		})


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = COL_BG
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var glow := ColorRect.new()
	glow.color = Color(COL_VIOLET.r, COL_VIOLET.g, COL_VIOLET.b, 0.055)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	glow.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	margin.add_child(page)

	var top := HBoxContainer.new()
	top.custom_minimum_size.y = 52
	top.add_theme_constant_override("separation", 18)
	page.add_child(top)

	var back_button := Button.new()
	back_button.text = "BACK"
	back_button.custom_minimum_size = Vector2(112, 44)
	_style_button(back_button, COL_DIM, false)
	back_button.pressed.connect(_on_back_pressed)
	top.add_child(back_button)

	var heading := VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)

	var title := Label.new()
	title.text = "MISSION NETWORK"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", COL_ACCENT)
	heading.add_child(title)

	_status_label = Label.new()
	_status_label.text = "%d OPERATIONS  /  LOCKED MISSIONS REMAIN VISIBLE" % _missions.size()
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", COL_DIM)
	heading.add_child(_status_label)

	var scroll := ScrollContainer.new()
	scroll.name = "MissionScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.clip_contents = true
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	page.add_child(scroll)

	_list = VBoxContainer.new()
	_list.name = "MissionCards"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)

	if _missions.is_empty():
		_build_error_panel("Mission data could not be loaded. Return to the menu and try again.")
		push_error("MissionSelect: canonical mission list is empty")
		return

	for mission in _missions:
		_create_mission_card(mission)

	if _list.get_child_count() != _missions.size():
		_build_error_panel("Some mission cards failed to build (%d of %d)." % [_list.get_child_count(), _missions.size()])
		push_error("MissionSelect: card count mismatch")


func _create_mission_card(data: Dictionary) -> void:
	var mission_id := str(data.get("id", ""))
	var completed := _is_completed(mission_id)
	var unlocked := _is_unlocked(mission_id)

	var card := PanelContainer.new()
	card.name = "MissionCard_%s" % mission_id
	card.custom_minimum_size = Vector2(0, 126)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = COL_PANEL if unlocked else COL_PANEL_LOCKED
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	style.border_color = COL_RED if data["boss"] else (COL_GREEN if completed else COL_ACCENT)
	style.border_color.a = 0.9 if unlocked else 0.25
	style.border_width_left = 4
	card.add_theme_stylebox_override("panel", style)
	_list.add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)

	var index_panel := PanelContainer.new()
	index_panel.custom_minimum_size = Vector2(76, 76)
	var index_style := StyleBoxFlat.new()
	index_style.bg_color = Color(COL_ACCENT.r, COL_ACCENT.g, COL_ACCENT.b, 0.11 if unlocked else 0.035)
	index_style.corner_radius_top_left = 8
	index_style.corner_radius_top_right = 8
	index_style.corner_radius_bottom_left = 8
	index_style.corner_radius_bottom_right = 8
	index_panel.add_theme_stylebox_override("panel", index_style)
	row.add_child(index_panel)

	var index_label := Label.new()
	index_label.text = "BOSS" if data["boss"] else ("%02d" % int(data["num"]))
	index_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	index_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	index_label.add_theme_font_size_override("font_size", 18)
	index_label.add_theme_color_override("font_color", COL_RED if data["boss"] else (COL_ACCENT if unlocked else COL_DIM))
	index_panel.add_child(index_label)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 3)
	row.add_child(info)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	info.add_child(title_row)

	var name_label := Label.new()
	name_label.text = str(data["name"])
	name_label.add_theme_font_size_override("font_size", 20)
	name_label.add_theme_color_override("font_color", COL_TEXT if unlocked else COL_DIM)
	title_row.add_child(name_label)

	var type_label := Label.new()
	type_label.text = str(data["type"])
	type_label.add_theme_font_size_override("font_size", 11)
	type_label.add_theme_color_override("font_color", COL_RED if data["boss"] else COL_VIOLET)
	title_row.add_child(type_label)

	var district_label := Label.new()
	district_label.text = "%s  /  %s" % [data["district"], _difficulty_text(int(data["difficulty"]))]
	district_label.add_theme_font_size_override("font_size", 13)
	district_label.add_theme_color_override("font_color", COL_AMBER if unlocked else COL_DIM)
	info.add_child(district_label)

	var objective_label := Label.new()
	objective_label.text = "OBJECTIVE  %s" % str(data["objective"])
	objective_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	objective_label.add_theme_font_size_override("font_size", 14)
	objective_label.add_theme_color_override("font_color", COL_TEXT if unlocked else COL_DIM)
	info.add_child(objective_label)

	var reward_label := Label.new()
	reward_label.text = "REWARD  %d shards  +  %d core tokens" % [data["reward_shards"], data["reward_tokens"]]
	reward_label.add_theme_font_size_override("font_size", 13)
	reward_label.add_theme_color_override("font_color", COL_GREEN if unlocked else COL_DIM)
	info.add_child(reward_label)

	var action_column := VBoxContainer.new()
	action_column.alignment = BoxContainer.ALIGNMENT_CENTER
	action_column.custom_minimum_size.x = 132
	row.add_child(action_column)

	var state_label := Label.new()
	state_label.text = "COMPLETE" if completed else ("AVAILABLE" if unlocked else "LOCKED")
	state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state_label.add_theme_font_size_override("font_size", 11)
	state_label.add_theme_color_override("font_color", COL_GREEN if completed else (COL_ACCENT if unlocked else COL_DIM))
	action_column.add_child(state_label)

	var start_button := Button.new()
	start_button.name = "Start_%s" % mission_id
	start_button.text = "START" if unlocked else "LOCKED"
	start_button.disabled = not unlocked
	start_button.custom_minimum_size = Vector2(128, 42)
	_style_button(start_button, COL_RED if data["boss"] else COL_ACCENT, true)
	start_button.pressed.connect(_on_start_pressed.bind(mission_id))
	action_column.add_child(start_button)


func _build_error_panel(message: String) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.y = 120
	var style := StyleBoxFlat.new()
	style.bg_color = Color(COL_RED.r, COL_RED.g, COL_RED.b, 0.12)
	style.border_color = COL_RED
	style.border_width_left = 4
	style.content_margin_left = 18
	style.content_margin_top = 18
	panel.add_theme_stylebox_override("panel", style)
	_list.add_child(panel)
	var label := Label.new()
	label.text = "MISSION DATA ERROR\n%s" % message
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", COL_TEXT)
	panel.add_child(label)


func _difficulty_text(value: int) -> String:
	var labels := ["TRAINING", "STANDARD", "HARD", "ELITE", "RIFT"]
	return "%s  %d/5" % [labels[clampi(value, 1, 5) - 1], value]


func _on_back_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	back_pressed.emit()


func _on_start_pressed(mission_id: String) -> void:
	AudioManager.play_sfx("mission_select")
	mission_selected.emit(mission_id)


func _is_completed(mission_id: String) -> bool:
	var completed: Array = SaveManager.get_value("missions_completed", [])
	return mission_id in completed


func _is_unlocked(mission_id: String) -> bool:
	return MissionManager.is_mission_unlocked(mission_id)


func _style_button(button: Button, color: Color, prominent: bool) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(color.r, color.g, color.b, 0.22 if prominent else 0.09)
	normal.corner_radius_top_left = 7
	normal.corner_radius_top_right = 7
	normal.corner_radius_bottom_left = 7
	normal.corner_radius_bottom_right = 7
	normal.border_color = Color(color.r, color.g, color.b, 0.85)
	normal.border_width_bottom = 2
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 7
	normal.content_margin_bottom = 7
	button.add_theme_stylebox_override("normal", normal)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color(color.r, color.g, color.b, 0.4)
	button.add_theme_stylebox_override("hover", hover)
	var disabled: StyleBoxFlat = normal.duplicate()
	disabled.bg_color = Color(COL_DIM.r, COL_DIM.g, COL_DIM.b, 0.06)
	disabled.border_color = Color(COL_DIM.r, COL_DIM.g, COL_DIM.b, 0.18)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color", COL_TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(COL_DIM.r, COL_DIM.g, COL_DIM.b, 0.55))
	button.add_theme_font_size_override("font_size", 14)
