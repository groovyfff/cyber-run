## Daily Challenge — deterministic, local-date challenge with one reward per day.
extends Control

signal back_pressed
signal start_pressed

const BG := Color("#090b1d")
const PANEL := Color("#171a32")
const CYAN := Color("#00d4ff")
const VIOLET := Color("#9b6cff")
const TEXT := Color("#e8ecff")
const DIM := Color("#8a93ad")


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = BG
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(112, 48)
	back.position = Vector2(24, 20)
	back.pressed.connect(func(): back_pressed.emit())
	add_child(back)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 470)
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = VIOLET
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(36)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)
	_add_label(column, "DAILY RIFT", 38, CYAN)
	_add_label(column, Time.get_date_string_from_system(), 16, DIM)
	_add_label(column, "ATMOSPHERIC BREACH", 22, VIOLET)
	_add_label(column, "Cross 650m and execute 12 clean lane changes.\nThe district rotates daily. One reward is available per date.", 18, TEXT)
	_add_label(column, "REWARD  150 AETHER SHARDS", 20, Color("#ffbd45"))

	var daily: Dictionary = SaveManager.get_value("daily_challenge", {})
	var completed_today: bool = daily.get("last_date", "") == Time.get_date_string_from_system() and bool(daily.get("completed", false))
	var state := "COMPLETED TODAY — PRACTICE RUN AVAILABLE" if completed_today else "DAILY REWARD AVAILABLE"
	_add_label(column, state, 15, Color("#52e391") if completed_today else CYAN)

	var start := Button.new()
	start.text = "START PRACTICE" if completed_today else "START DAILY RIFT"
	start.custom_minimum_size = Vector2(330, 58)
	start.add_theme_font_size_override("font_size", 21)
	start.pressed.connect(func(): start_pressed.emit())
	column.add_child(start)


func _add_label(parent: Control, value: String, size: int, color: Color) -> void:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
