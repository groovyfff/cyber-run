## Settings Screen — Volume sliders, toggles, quality dropdown, reset progress.
extends Control

signal back_pressed
signal settings_changed

const COL_BG       := Color("#0a0a1a")
const COL_PANEL    := Color("#1a1a2e")
const COL_ACCENT   := Color("#00d4ff")
const COL_TEXT     := Color("#e0e0e0")
const COL_DIM      := Color("#808080")
const COL_RED      := Color("#ff4444")

var _master_slider: HSlider
var _music_slider: HSlider
var _sfx_slider: HSlider
var _shake_toggle: CheckButton
var _motion_toggle: CheckButton
var _left_hand_toggle: CheckButton
var _quality_dropdown: OptionButton
var _confirm_dialog: Control


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_build_ui()
	_load_settings()


## ─── Build UI ────────────────────────────────────────────────────
func _build_ui() -> void:
	# Background
	var bg := ColorRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.color = COL_BG
	add_child(bg)

	# Top bar
	var top := HBoxContainer.new()
	top.set_anchors_preset(PRESET_TOP_WIDE)
	top.position = Vector2(16, 16)
	top.custom_minimum_size = Vector2(0, 50)
	add_child(top)

	var back_btn := Button.new()
	back_btn.text = "← BACK"
	back_btn.custom_minimum_size = Vector2(100, 40)
	_style_btn(back_btn, COL_DIM)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		_save_settings()
		back_pressed.emit()
	)
	top.add_child(back_btn)

	var title := Label.new()
	title.text = "   SETTINGS"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", COL_ACCENT)
	top.add_child(title)

	# Settings container
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(PRESET_FULL_RECT)
	scroll.offset_top = 80
	scroll.offset_bottom = -16
	scroll.offset_left = 60
	scroll.offset_right = -60
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var container := VBoxContainer.new()
	container.add_theme_constant_override("separation", 8)
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(container)

	# ─── Audio Section ───
	_add_section_header(container, "AUDIO")
	_master_slider = _add_slider(container, "Master Volume", 0.0, 1.0, 1.0)
	_master_slider.value_changed.connect(func(val: float) -> void:
		AudioManager.set_master_volume(val)
	)
	_music_slider = _add_slider(container, "Music Volume", 0.0, 1.0, 0.8)
	_music_slider.value_changed.connect(func(val: float) -> void:
		AudioManager.set_music_volume(val)
	)
	_sfx_slider = _add_slider(container, "Effects Volume", 0.0, 1.0, 1.0)
	_sfx_slider.value_changed.connect(func(val: float) -> void:
		AudioManager.set_sfx_volume(val)
		AudioManager.play_sfx("ui_click")
	)

	_add_separator(container)

	# ─── Accessibility Section ───
	_add_section_header(container, "ACCESSIBILITY")
	_shake_toggle = _add_toggle(container, "Reduced Camera Shake", false)
	_motion_toggle = _add_toggle(container, "Reduced Motion", false)
	_left_hand_toggle = _add_toggle(container, "Left-Handed Touch Layout", false)

	_add_separator(container)

	# ─── Graphics Section ───
	_add_section_header(container, "GRAPHICS")
	_quality_dropdown = _add_dropdown(container, "Quality", ["Low", "Medium", "High"], 1)

	_add_separator(container)

	# ─── Danger Zone ───
	_add_section_header(container, "DATA")
	var reset_btn := Button.new()
	reset_btn.text = "RESET ALL PROGRESS"
	reset_btn.custom_minimum_size = Vector2(280, 44)
	_style_btn(reset_btn, COL_RED)
	reset_btn.pressed.connect(_show_reset_confirm)
	container.add_child(reset_btn)

	# Build confirm dialog (hidden)
	_build_confirm_dialog()


func _add_section_header(parent: VBoxContainer, text: String) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	parent.add_child(spacer)

	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", COL_ACCENT)
	parent.add_child(label)


func _add_separator(parent: VBoxContainer) -> void:
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = COL_DIM
	sep.color.a = 0.2
	parent.add_child(sep)


func _add_slider(parent: VBoxContainer, label_text: String, min_val: float, max_val: float, default_val: float) -> HSlider:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 40)
	parent.add_child(row)

	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(200, 0)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", COL_TEXT)
	row.add_child(label)

	var slider := HSlider.new()
	slider.min_value = min_val
	slider.max_value = max_val
	slider.step = 0.05
	slider.value = default_val
	slider.custom_minimum_size = Vector2(250, 24)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)

	var val_label := Label.new()
	val_label.text = "%d%%" % int(default_val * 100)
	val_label.custom_minimum_size = Vector2(60, 0)
	val_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_label.add_theme_font_size_override("font_size", 16)
	val_label.add_theme_color_override("font_color", COL_DIM)
	row.add_child(val_label)

	slider.value_changed.connect(func(val: float) -> void:
		val_label.text = "%d%%" % int(val * 100)
	)

	return slider


func _add_toggle(parent: VBoxContainer, label_text: String, default_val: bool) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = label_text
	toggle.button_pressed = default_val
	toggle.custom_minimum_size = Vector2(0, 36)
	toggle.add_theme_font_size_override("font_size", 18)
	toggle.add_theme_color_override("font_color", COL_TEXT)
	parent.add_child(toggle)
	return toggle


func _add_dropdown(parent: VBoxContainer, label_text: String, options: Array, default_idx: int) -> OptionButton:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 40)
	parent.add_child(row)

	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(200, 0)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", COL_TEXT)
	row.add_child(label)

	var dropdown := OptionButton.new()
	for opt in options:
		dropdown.add_item(opt)
	dropdown.selected = default_idx
	dropdown.custom_minimum_size = Vector2(150, 32)
	row.add_child(dropdown)

	return dropdown


## ─── Reset Confirmation ─────────────────────────────────────────
func _build_confirm_dialog() -> void:
	_confirm_dialog = Control.new()
	_confirm_dialog.set_anchors_preset(PRESET_FULL_RECT)
	_confirm_dialog.visible = false
	add_child(_confirm_dialog)

	var overlay := ColorRect.new()
	overlay.set_anchors_preset(PRESET_FULL_RECT)
	overlay.color = Color(0, 0, 0, 0.8)
	_confirm_dialog.add_child(overlay)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(PRESET_CENTER)
	panel.position = Vector2(-180, -100)
	panel.custom_minimum_size = Vector2(360, 200)
	var ps := StyleBoxFlat.new()
	ps.bg_color = COL_PANEL
	ps.corner_radius_top_left = 12
	ps.corner_radius_top_right = 12
	ps.corner_radius_bottom_left = 12
	ps.corner_radius_bottom_right = 12
	ps.border_color = COL_RED
	ps.border_width_top = 2
	ps.border_width_bottom = 2
	ps.border_width_left = 2
	ps.border_width_right = 2
	ps.content_margin_left = 24
	ps.content_margin_right = 24
	ps.content_margin_top = 24
	ps.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", ps)
	_confirm_dialog.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var warn := Label.new()
	warn.text = "RESET ALL PROGRESS?"
	warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warn.add_theme_font_size_override("font_size", 22)
	warn.add_theme_color_override("font_color", COL_RED)
	vbox.add_child(warn)

	var desc := Label.new()
	desc.text = "This cannot be undone. All unlocks,\nshards, and progress will be lost."
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", COL_DIM)
	vbox.add_child(desc)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vbox.add_child(btn_row)

	var cancel_btn := Button.new()
	cancel_btn.text = "CANCEL"
	cancel_btn.custom_minimum_size = Vector2(120, 40)
	_style_btn(cancel_btn, COL_DIM)
	cancel_btn.pressed.connect(func() -> void: _confirm_dialog.visible = false)
	btn_row.add_child(cancel_btn)

	var confirm_btn := Button.new()
	confirm_btn.text = "RESET"
	confirm_btn.custom_minimum_size = Vector2(120, 40)
	_style_btn(confirm_btn, COL_RED)
	confirm_btn.pressed.connect(func() -> void:
		SaveManager.reset_all()
		_load_settings()
		_confirm_dialog.visible = false
	)
	btn_row.add_child(confirm_btn)


func _show_reset_confirm() -> void:
	_confirm_dialog.visible = true


## ─── Save / Load Settings ────────────────────────────────────────
func _load_settings() -> void:
	if not SaveManager:
		return
	_master_slider.value = SaveManager.get_setting("master_vol", 1.0)
	_music_slider.value = SaveManager.get_setting("music_vol", 0.8)
	_sfx_slider.value = SaveManager.get_setting("sfx_vol", 1.0)
	_shake_toggle.button_pressed = SaveManager.get_setting("reduced_shake", false)
	_motion_toggle.button_pressed = SaveManager.get_setting("reduced_motion", false)
	_left_hand_toggle.button_pressed = SaveManager.get_setting("left_handed", false)
	_quality_dropdown.selected = SaveManager.get_setting("quality", 1)

	# Apply audio
	AudioManager.set_master_volume(_master_slider.value)
	AudioManager.set_music_volume(_music_slider.value)
	AudioManager.set_sfx_volume(_sfx_slider.value)


func _save_settings() -> void:
	if not SaveManager:
		return
	SaveManager.set_setting("master_vol", _master_slider.value)
	SaveManager.set_setting("music_vol", _music_slider.value)
	SaveManager.set_setting("sfx_vol", _sfx_slider.value)
	SaveManager.set_setting("reduced_shake", _shake_toggle.button_pressed)
	SaveManager.set_setting("reduced_motion", _motion_toggle.button_pressed)
	SaveManager.set_setting("left_handed", _left_hand_toggle.button_pressed)
	SaveManager.set_setting("quality", _quality_dropdown.selected)
	settings_changed.emit()


func _style_btn(btn: Button, color: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(color.r, color.g, color.b, 0.15)
	normal.corner_radius_top_left = 6
	normal.corner_radius_top_right = 6
	normal.corner_radius_bottom_left = 6
	normal.corner_radius_bottom_right = 6
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	btn.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color(color.r, color.g, color.b, 0.3)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_color_override("font_color", color)
	btn.add_theme_color_override("font_hover_color", color.lightened(0.3))
	btn.add_theme_font_size_override("font_size", 16)
