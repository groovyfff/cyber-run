## Pause Menu — Semi-transparent overlay with game pause/resume.
extends CanvasLayer

signal resumed
signal restart_requested
signal settings_requested
signal quit_to_menu_requested

const COL_BG      := Color("#0a0a1a")
const COL_PANEL   := Color("#1a1a2e")
const COL_ACCENT  := Color("#00d4ff")
const COL_TEXT    := Color("#e0e0e0")
const COL_DIM     := Color("#808080")
const COL_RED     := Color("#ff4444")

var _root: Control
var _is_paused: bool = false


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	hide_menu()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if _is_paused:
			hide_menu()
		else:
			show_menu()
		get_viewport().set_input_as_handled()


## ─── Build UI ────────────────────────────────────────────────────
func _build_ui() -> void:
	_root = Control.new()
	_root.name = "PauseRoot"
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Dark overlay
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.7)
	_root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Center panel
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -160
	panel.offset_right = 160
	panel.offset_top = -160
	panel.offset_bottom = 160
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = COL_PANEL
	panel_style.corner_radius_top_left = 16
	panel_style.corner_radius_top_right = 16
	panel_style.corner_radius_bottom_left = 16
	panel_style.corner_radius_bottom_right = 16
	panel_style.border_color = COL_ACCENT.darkened(0.5)
	panel_style.border_width_top = 2
	panel_style.border_width_bottom = 2
	panel_style.border_width_left = 2
	panel_style.border_width_right = 2
	panel_style.content_margin_left = 30
	panel_style.content_margin_right = 30
	panel_style.content_margin_top = 30
	panel_style.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", panel_style)
	_root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	# Title
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", COL_ACCENT)
	vbox.add_child(title)

	# Spacer
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(spacer)

	# Buttons
	_add_button(vbox, "RESUME", COL_ACCENT, func() -> void:
		hide_menu()
	)
	_add_button(vbox, "RESTART", COL_TEXT, func() -> void:
		hide_menu()
		restart_requested.emit()
	)
	_add_button(vbox, "SETTINGS", COL_TEXT, func() -> void:
		settings_requested.emit()
	)
	_add_button(vbox, "QUIT TO MENU", COL_RED, func() -> void:
		hide_menu()
		quit_to_menu_requested.emit()
	)


func _add_button(parent: VBoxContainer, text: String, color: Color, callback: Callable) -> void:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(240, 44)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(color.r, color.g, color.b, 0.1)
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
	hover.bg_color = Color(color.r, color.g, color.b, 0.2)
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
	parent.add_child(btn)


## ─── Show / Hide ─────────────────────────────────────────────────
func show_menu() -> void:
	_is_paused = true
	_root.visible = true
	get_tree().paused = true

	# Fade in
	_root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 1.0, 0.15)


func hide_menu() -> void:
	_is_paused = false
	get_tree().paused = false
	_root.visible = false
	resumed.emit()
