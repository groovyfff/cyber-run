## Main Menu — Polished main menu screen with animated background.
extends Control

signal play_pressed
signal missions_pressed
signal characters_pressed
signal endless_pressed
signal daily_pressed
signal upgrades_pressed
signal settings_pressed
signal credits_pressed

const COL_BG       := Color("#0a0a1a")
const COL_PANEL    := Color("#1a1a2e")
const COL_ACCENT   := Color("#00d4ff")
const COL_SECONDARY := Color("#7c3aed")
const COL_TEXT     := Color("#e0e0e0")
const COL_DIM      := Color("#808080")

var _bg_gradient: ColorRect
var _time: float = 0.0
var _buttons: Array[Button] = []
var _particle_rects: Array[ColorRect] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_PASS
	_build_background()
	_build_particles()
	_build_menu_column()
	_build_version_label()
	_animate_entrance()


func _process(delta: float) -> void:
	_time += delta
	_update_gradient()
	_update_particles(delta)


## ─── Background ──────────────────────────────────────────────────
func _build_background() -> void:
	_bg_gradient = ColorRect.new()
	_bg_gradient.set_anchors_preset(PRESET_FULL_RECT)
	_bg_gradient.color = COL_BG
	_bg_gradient.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_bg_gradient)
	_bg_gradient.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	# Animated overlay gradient
	var overlay := ColorRect.new()
	overlay.name = "GradientOverlay"
	overlay.color = COL_SECONDARY
	overlay.color.a = 0.08
	overlay.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _update_gradient() -> void:
	var alpha: float = 0.05 + sin(_time * 0.5) * 0.03
	_bg_gradient.color = Color(COL_BG.r, COL_BG.g, COL_BG.b + sin(_time * 0.3) * 0.02, 1.0)


## ─── Particles (subtle floating dots) ────────────────────────────
func _build_particles() -> void:
	var particle_container := Control.new()
	particle_container.name = "Particles"
	particle_container.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(particle_container)
	particle_container.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	for i in 20:
		var p := ColorRect.new()
		p.custom_minimum_size = Vector2(3, 3)
		p.size = Vector2(3, 3)
		p.color = COL_ACCENT
		p.color.a = randf_range(0.1, 0.4)
		p.position = Vector2(randf_range(0, 1280), randf_range(0, 720))
		p.mouse_filter = MOUSE_FILTER_IGNORE
		p.set_meta("speed", randf_range(10.0, 40.0))
		p.set_meta("drift", randf_range(-15.0, 15.0))
		particle_container.add_child(p)
		_particle_rects.append(p)


func _update_particles(delta: float) -> void:
	for p in _particle_rects:
		var spd: float = p.get_meta("speed")
		var drift: float = p.get_meta("drift")
		p.position.y -= spd * delta
		p.position.x += drift * delta
		if p.position.y < -10:
			p.position.y = 730
			p.position.x = randf_range(0, 1280)


## ─── Logo + Menu (single centered column) ─────────────────────────
func _build_menu_column() -> void:
	var center_wrap := CenterContainer.new()
	add_child(center_wrap)
	center_wrap.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 18)
	center_wrap.add_child(column)

	var title := Label.new()
	title.text = "AETHERLINE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", COL_ACCENT)
	column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "SKYLINE RIFT"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 22)
	subtitle.add_theme_color_override("font_color", COL_SECONDARY)
	column.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	column.add_child(spacer)

	var container := VBoxContainer.new()
	container.name = "ButtonContainer"
	container.custom_minimum_size = Vector2(300, 420)
	container.add_theme_constant_override("separation", 12)
	column.add_child(container)

	var btn_data: Array[Dictionary] = [
		{"text": "PLAY", "signal": "play_pressed", "accent": true},
		{"text": "MISSIONS", "signal": "missions_pressed", "accent": false},
		{"text": "CHARACTERS", "signal": "characters_pressed", "accent": false},
		{"text": "ENDLESS", "signal": "endless_pressed", "accent": false},
		{"text": "DAILY RIFT", "signal": "daily_pressed", "accent": false},
		{"text": "UPGRADES", "signal": "upgrades_pressed", "accent": false},
		{"text": "SETTINGS", "signal": "settings_pressed", "accent": false},
		{"text": "CREDITS", "signal": "credits_pressed", "accent": false},
	]

	for data in btn_data:
		var btn := Button.new()
		btn.text = data["text"]
		btn.custom_minimum_size = Vector2(280, 50)

		if data["accent"]:
			_style_accent_button(btn)
		else:
			_style_menu_button(btn)

		var sig_name: String = data["signal"]
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			emit_signal(sig_name)
		)
		btn.mouse_entered.connect(_on_button_hover.bind(btn))
		container.add_child(btn)
		_buttons.append(btn)


func _style_accent_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = COL_ACCENT.darkened(0.6)
	normal.corner_radius_top_left = 8
	normal.corner_radius_top_right = 8
	normal.corner_radius_bottom_left = 8
	normal.corner_radius_bottom_right = 8
	normal.border_color = COL_ACCENT
	normal.border_width_bottom = 2
	normal.border_width_left = 1
	normal.border_width_right = 1
	normal.content_margin_left = 20
	normal.content_margin_right = 20
	normal.content_margin_top = 12
	normal.content_margin_bottom = 12
	btn.add_theme_stylebox_override("normal", normal)

	var hover := normal.duplicate()
	hover.bg_color = COL_ACCENT.darkened(0.4)
	btn.add_theme_stylebox_override("hover", hover)

	var pressed := normal.duplicate()
	pressed.bg_color = COL_ACCENT.darkened(0.7)
	btn.add_theme_stylebox_override("pressed", pressed)

	btn.add_theme_font_size_override("font_size", 24)
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)


func _style_menu_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = COL_PANEL
	normal.bg_color.a = 0.6
	normal.corner_radius_top_left = 6
	normal.corner_radius_top_right = 6
	normal.corner_radius_bottom_left = 6
	normal.corner_radius_bottom_right = 6
	normal.border_color = COL_DIM
	normal.border_color.a = 0.3
	normal.border_width_bottom = 1
	normal.content_margin_left = 20
	normal.content_margin_right = 20
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	btn.add_theme_stylebox_override("normal", normal)

	var hover := normal.duplicate()
	hover.bg_color = COL_PANEL
	hover.border_color = COL_ACCENT
	hover.border_width_bottom = 2
	hover.border_width_left = 1
	hover.border_width_right = 1
	btn.add_theme_stylebox_override("hover", hover)

	var pressed := normal.duplicate()
	pressed.bg_color = COL_PANEL.darkened(0.3)
	btn.add_theme_stylebox_override("pressed", pressed)

	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", COL_ACCENT)


func _on_button_hover(btn: Button) -> void:
	AudioManager.play_sfx("ui_hover")
	var tw := create_tween()
	btn.scale = Vector2(1.02, 1.02)
	tw.tween_property(btn, "scale", Vector2.ONE, 0.15).set_ease(Tween.EASE_OUT)


## ─── Version Label ───────────────────────────────────────────────
func _build_version_label() -> void:
	var ver := Label.new()
	ver.text = "v1.0.0"
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	ver.offset_left = -120
	ver.offset_right = -16
	ver.offset_top = -36
	ver.offset_bottom = -12
	ver.add_theme_font_size_override("font_size", 14)
	ver.add_theme_color_override("font_color", COL_DIM)
	add_child(ver)


## ─── Entrance Animation ─────────────────────────────────────────
func _animate_entrance() -> void:
	for i in _buttons.size():
		var btn: Button = _buttons[i]
		btn.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(btn, "modulate:a", 1.0, 0.3).set_delay(0.1 + i * 0.08)
