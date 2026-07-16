## Loading Screen — Progress bar, game logo, animated dots.
extends CanvasLayer

signal loading_finished

const COL_BG     := Color("#0a0a1a")
const COL_ACCENT := Color("#00d4ff")
const COL_TEXT   := Color("#e0e0e0")
const COL_DIM    := Color("#808080")
const COL_PANEL  := Color("#1a1a2e")

var _progress_bar: ProgressBar
var _status_label: Label
var _dots_label: Label
var _dots_timer: float = 0.0
var _dot_count: int = 0
var _root: Control


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _process(delta: float) -> void:
	# Animate dots
	_dots_timer += delta
	if _dots_timer >= 0.4:
		_dots_timer = 0.0
		_dot_count = (_dot_count + 1) % 4
		var dots: String = ""
		for i in _dot_count:
			dots += "."
		_dots_label.text = dots


## ─── Build UI ────────────────────────────────────────────────────
func _build_ui() -> void:
	_root = Control.new()
	_root.name = "LoadingRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	# Background
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = COL_BG
	_root.add_child(bg)

	# Center container
	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.offset_left = -180
	center.offset_right = 180
	center.offset_top = -90
	center.offset_bottom = 90
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 16)
	_root.add_child(center)

	# Logo text
	var logo := Label.new()
	logo.text = "AETHERLINE"
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_theme_font_size_override("font_size", 36)
	logo.add_theme_color_override("font_color", COL_ACCENT)
	center.add_child(logo)

	# Progress bar
	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(300, 12)
	_progress_bar.max_value = 100.0
	_progress_bar.value = 0.0
	_progress_bar.show_percentage = false

	# Style the progress bar
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = COL_PANEL
	bg_style.corner_radius_top_left = 6
	bg_style.corner_radius_top_right = 6
	bg_style.corner_radius_bottom_left = 6
	bg_style.corner_radius_bottom_right = 6
	_progress_bar.add_theme_stylebox_override("background", bg_style)

	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = COL_ACCENT
	fill_style.corner_radius_top_left = 6
	fill_style.corner_radius_top_right = 6
	fill_style.corner_radius_bottom_left = 6
	fill_style.corner_radius_bottom_right = 6
	_progress_bar.add_theme_stylebox_override("fill", fill_style)
	center.add_child(_progress_bar)

	# Status row
	var status_row := HBoxContainer.new()
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(status_row)

	_status_label = Label.new()
	_status_label.text = "Loading"
	_status_label.add_theme_font_size_override("font_size", 16)
	_status_label.add_theme_color_override("font_color", COL_DIM)
	status_row.add_child(_status_label)

	_dots_label = Label.new()
	_dots_label.text = "."
	_dots_label.custom_minimum_size = Vector2(30, 0)
	_dots_label.add_theme_font_size_override("font_size", 16)
	_dots_label.add_theme_color_override("font_color", COL_DIM)
	status_row.add_child(_dots_label)


## ─── Public API ──────────────────────────────────────────────────
func set_progress(value: float) -> void:
	_progress_bar.value = clampf(value, 0.0, 100.0)


func set_status(text: String) -> void:
	_status_label.text = text


func show_loading() -> void:
	_root.visible = true
	_progress_bar.value = 0.0
	_status_label.text = "Loading"


func hide_loading() -> void:
	# Fade out
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func() -> void:
		_root.visible = false
		_root.modulate.a = 1.0
		loading_finished.emit()
	)


func finish_loading() -> void:
	set_progress(100.0)
	set_status("Ready")
	await get_tree().create_timer(0.3).timeout
	hide_loading()
