## Results Screen — End-of-run results with animated score, rewards, and next-actions.
extends Control

signal next_mission_pressed
signal retry_pressed
signal double_rewards_pressed
signal menu_pressed

const COL_BG       := Color("#0a0a1a")
const COL_PANEL    := Color("#1a1a2e")
const COL_ACCENT   := Color("#00d4ff")
const COL_SECONDARY := Color("#7c3aed")
const COL_TEXT     := Color("#e0e0e0")
const COL_DIM      := Color("#808080")
const COL_AMBER    := Color("#ffa726")
const COL_GREEN    := Color("#4caf50")

var _score_label: Label
var _shards_label: Label
var _combo_label: Label
var _flow_label: Label
var _objectives_container: VBoxContainer
var _buttons_container: VBoxContainer
var _header_label: Label
var _next_button: Button

# Data
var mission_name: String = ""
var final_score: int = 0
var shards_earned: int = 0
var objectives_completed: Array = []
var flow_tier_reached: String = "STABLE"
var best_combo: int = 0
var _rewards_doubled: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build_ui()


## ─── Build UI ────────────────────────────────────────────────────
func _build_ui() -> void:
	# Background
	var bg := ColorRect.new()
	bg.color = COL_BG
	bg.color.a = 0.95
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	# Center container
	var center := VBoxContainer.new()
	center.set_anchors_preset(PRESET_CENTER)
	center.offset_left = -240
	center.offset_right = 240
	center.offset_top = -260
	center.offset_bottom = 260
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 10)
	add_child(center)

	# Mission complete header
	_header_label = Label.new()
	_header_label.text = "MISSION COMPLETE"
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_label.add_theme_font_size_override("font_size", 28)
	_header_label.add_theme_color_override("font_color", COL_ACCENT)
	center.add_child(_header_label)

	# Mission name
	var mission := Label.new()
	mission.name = "MissionName"
	mission.text = ""
	mission.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mission.add_theme_font_size_override("font_size", 18)
	mission.add_theme_color_override("font_color", COL_DIM)
	center.add_child(mission)

	# Stats panel
	var stats_panel := PanelContainer.new()
	var sp_style := StyleBoxFlat.new()
	sp_style.bg_color = COL_PANEL
	sp_style.corner_radius_top_left = 12
	sp_style.corner_radius_top_right = 12
	sp_style.corner_radius_bottom_left = 12
	sp_style.corner_radius_bottom_right = 12
	sp_style.content_margin_left = 24
	sp_style.content_margin_right = 24
	sp_style.content_margin_top = 20
	sp_style.content_margin_bottom = 20
	stats_panel.add_theme_stylebox_override("panel", sp_style)
	center.add_child(stats_panel)

	var stats_vbox := VBoxContainer.new()
	stats_vbox.add_theme_constant_override("separation", 12)
	stats_panel.add_child(stats_vbox)

	# Score
	_score_label = _add_stat_row(stats_vbox, "SCORE", "0", COL_ACCENT, 28)
	# Shards
	_shards_label = _add_stat_row(stats_vbox, "SHARDS EARNED", "0", COL_AMBER, 22)
	# Best combo
	_combo_label = _add_stat_row(stats_vbox, "BEST COMBO", "x0", COL_SECONDARY, 22)
	# Flow tier
	_flow_label = _add_stat_row(stats_vbox, "FLOW TIER", "STABLE", COL_GREEN, 22)

	# Objectives
	_objectives_container = VBoxContainer.new()
	_objectives_container.add_theme_constant_override("separation", 4)
	center.add_child(_objectives_container)

	# Buttons
	_buttons_container = VBoxContainer.new()
	_buttons_container.add_theme_constant_override("separation", 10)
	_buttons_container.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(_buttons_container)

	_next_button = _add_action_button("NEXT MISSION", COL_ACCENT, func() -> void:
		next_mission_pressed.emit()
	)
	_add_action_button("RETRY", COL_TEXT, func() -> void:
		retry_pressed.emit()
	)
	_add_action_button("DOUBLE REWARDS (AD)", COL_AMBER, func() -> void:
		if not _rewards_doubled:
			double_rewards_pressed.emit()
	)
	_add_action_button("MENU", COL_DIM, func() -> void:
		menu_pressed.emit()
	)


func _add_stat_row(parent: VBoxContainer, label_text: String, value_text: String, color: Color, font_size: int) -> Label:
	var row := HBoxContainer.new()
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", COL_DIM)
	row.add_child(lbl)

	var val := Label.new()
	val.text = value_text
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.add_theme_font_size_override("font_size", font_size)
	val.add_theme_color_override("font_color", color)
	row.add_child(val)

	return val


func _add_action_button(text: String, color: Color, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(300, 44)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(color.r, color.g, color.b, 0.12)
	normal.corner_radius_top_left = 8
	normal.corner_radius_top_right = 8
	normal.corner_radius_bottom_left = 8
	normal.corner_radius_bottom_right = 8
	normal.border_color = color.darkened(0.3)
	normal.border_width_bottom = 1
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	btn.add_theme_stylebox_override("normal", normal)

	var hover := normal.duplicate()
	hover.bg_color = Color(color.r, color.g, color.b, 0.25)
	hover.border_color = color
	hover.border_width_bottom = 2
	btn.add_theme_stylebox_override("hover", hover)

	btn.add_theme_color_override("font_color", color)
	btn.add_theme_color_override("font_hover_color", color.lightened(0.3))
	btn.add_theme_font_size_override("font_size", 18)
	btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		callback.call()
	)
	_buttons_container.add_child(btn)
	return btn


## ─── Public API ──────────────────────────────────────────────────
func show_results(data: Dictionary) -> void:
	var success: bool = data.get("success", true)
	mission_name = data.get("mission_name", "")
	final_score = data.get("score", 0)
	shards_earned = data.get("shards", 0)
	objectives_completed = data.get("objectives", [])
	flow_tier_reached = data.get("flow_tier", "STABLE")
	best_combo = data.get("best_combo", 0)
	_rewards_doubled = false
	_header_label.text = "MISSION COMPLETE" if success else "RUN ENDED"
	_header_label.add_theme_color_override("font_color", COL_ACCENT if success else Color("#ff5c78"))
	_next_button.visible = success

	# Set mission name
	var mission_lbl := find_child("MissionName") as Label
	if mission_lbl:
		mission_lbl.text = mission_name

	# Animate stats
	_animate_score_count()
	_shards_label.text = str(shards_earned)
	_combo_label.text = "x%d" % best_combo
	_flow_label.text = flow_tier_reached

	# Objectives
	for child in _objectives_container.get_children():
		child.queue_free()
	for obj in objectives_completed:
		var obj_label := Label.new()
		obj_label.text = str(obj)
		obj_label.add_theme_font_size_override("font_size", 14)
		obj_label.add_theme_color_override("font_color", COL_GREEN if str(obj).begins_with("DONE") else COL_DIM)
		_objectives_container.add_child(obj_label)

	visible = true


func _animate_score_count() -> void:
	var counter: int = 0
	var tw := create_tween()
	tw.tween_method(func(val: float) -> void:
		counter = int(val)
		_score_label.text = _format_number(counter)
	, 0.0, float(final_score), 1.5)
	tw.set_ease(Tween.EASE_OUT)
	tw.set_trans(Tween.TRANS_EXPO)


func apply_double_rewards() -> void:
	if _rewards_doubled:
		return
	_rewards_doubled = true
	shards_earned *= 2
	_shards_label.text = str(shards_earned)
	# Flash effect
	var tw := create_tween()
	_shards_label.modulate = COL_AMBER
	tw.tween_property(_shards_label, "modulate", Color.WHITE, 0.5)


func _format_number(n: int) -> String:
	var s: String = str(n)
	var result: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			result = "," + result
		result = s[i] + result
		count += 1
	return result
