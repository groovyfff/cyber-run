## Touch Controls — Mobile overlay for Attack, Filament, Ability + swipe movement.
## Only visible when touch input is detected.
extends CanvasLayer

signal attack_pressed
signal filament_pressed
signal ability_pressed
signal swipe_left
signal swipe_right
signal swipe_up
signal swipe_down

const COL_ACCENT   := Color("#00d4ff")
const COL_SECONDARY := Color("#7c3aed")
const COL_AMBER    := Color("#ffa726")
const COL_TEXT     := Color("#e0e0e0")

var is_touch_device: bool = false
var left_handed: bool = false

var _root: Control
var _swipe_start: Vector2 = Vector2.ZERO
var _is_swiping: bool = false
var _swipe_touch_index: int = -1
const SWIPE_THRESHOLD: float = 50.0

var _attack_btn: Button
var _filament_btn: Button
var _ability_btn: Button
var _rotation_prompt: ColorRect


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_detect_touch()
	_build_ui()
	_apply_layout()
	get_viewport().size_changed.connect(_apply_layout)


func _detect_touch() -> void:
	is_touch_device = DisplayServer.is_touchscreen_available()
	if OS.has_feature("web"):
		var result: Variant = JavaScriptBridge.eval("navigator.maxTouchPoints > 0")
		is_touch_device = result == true


func _input(event: InputEvent) -> void:
	if not is_touch_device:
		# Auto-detect touch on first touch event
		if event is InputEventScreenTouch:
			is_touch_device = true
			_root.visible = true

	# Handle swipe detection in the swipe zone
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			var touch_action := _action_at_position(touch.position)
			if not touch_action.is_empty():
				InputManager.buffer_action(touch_action)
				match touch_action:
					"attack": attack_pressed.emit()
					"filament": filament_pressed.emit()
					"ability": ability_pressed.emit()
				return
			if _swipe_touch_index >= 0 or touch.position.x > get_viewport().get_visible_rect().size.x * 0.55:
				return
			_swipe_touch_index = touch.index
			_swipe_start = touch.position
			_is_swiping = true
		else:
			if _is_swiping and touch.index == _swipe_touch_index:
				var delta: Vector2 = touch.position - _swipe_start
				_process_swipe(delta)
				_is_swiping = false
				_swipe_touch_index = -1

	elif event is InputEventScreenDrag:
		pass  # Could add visual feedback here


func _process_swipe(delta: Vector2) -> void:
	if delta.length() < SWIPE_THRESHOLD:
		return
	if abs(delta.x) > abs(delta.y):
		if delta.x > 0:
			swipe_right.emit()
			InputManager.buffer_action("move_right")
		else:
			swipe_left.emit()
			InputManager.buffer_action("move_left")
	else:
		if delta.y > 0:
			swipe_down.emit()
			InputManager.buffer_action("slide")
		else:
			swipe_up.emit()
			InputManager.buffer_action("jump")


## ─── Build UI ────────────────────────────────────────────────────
func _build_ui() -> void:
	_root = Control.new()
	_root.name = "TouchRoot"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = is_touch_device
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Action buttons (right side by default)
	_attack_btn = _create_action_button("ATK", COL_ACCENT, func() -> void:
		attack_pressed.emit()
		InputManager.buffer_action("attack")
	)
	_attack_btn.set_meta("touch_action", "attack")

	_filament_btn = _create_action_button("FIL", COL_SECONDARY, func() -> void:
		filament_pressed.emit()
		InputManager.buffer_action("filament")
	)
	_filament_btn.set_meta("touch_action", "filament")

	_ability_btn = _create_action_button("ABL", COL_AMBER, func() -> void:
		ability_pressed.emit()
		InputManager.buffer_action("ability")
	)
	_ability_btn.set_meta("touch_action", "ability")

	# Swipe zone indicator (left side by default)
	var swipe_zone := ColorRect.new()
	swipe_zone.name = "SwipeZone"
	swipe_zone.custom_minimum_size = Vector2(200, 200)
	swipe_zone.color = Color(1, 1, 1, 0.03)
	swipe_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(swipe_zone)

	var swipe_label := Label.new()
	swipe_label.text = "SWIPE"
	swipe_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	swipe_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	swipe_label.set_anchors_preset(Control.PRESET_CENTER)
	swipe_label.add_theme_font_size_override("font_size", 14)
	swipe_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.15))
	swipe_zone.add_child(swipe_label)

	_rotation_prompt = ColorRect.new()
	_rotation_prompt.color = Color(0.02, 0.025, 0.07, 0.97)
	_rotation_prompt.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_rotation_prompt)
	_rotation_prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rotate_label := Label.new()
	rotate_label.text = "ROTATE YOUR DEVICE\nAETHERLINE IS BUILT FOR LANDSCAPE"
	rotate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotate_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotate_label.add_theme_font_size_override("font_size", 40)
	rotate_label.add_theme_color_override("font_color", COL_ACCENT)
	_rotation_prompt.add_child(rotate_label)
	rotate_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _create_action_button(text: String, color: Color, callback: Callable) -> Button:
	# Use a regular Button as visual, with a TouchScreenButton wrapper is complex in code.
	# Instead, use Button nodes for code simplicity.
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(80, 80)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(color.r, color.g, color.b, 0.3)
	style.corner_radius_top_left = 40
	style.corner_radius_top_right = 40
	style.corner_radius_bottom_left = 40
	style.corner_radius_bottom_right = 40
	style.border_color = color
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_width_left = 2
	style.border_width_right = 2
	btn.add_theme_stylebox_override("normal", style)

	var hover := style.duplicate()
	hover.bg_color = Color(color.r, color.g, color.b, 0.5)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)

	btn.add_theme_color_override("font_color", color)
	btn.add_theme_font_size_override("font_size", 16)
	btn.pressed.connect(func() -> void: callback.call())
	_root.add_child(btn)
	return btn


func _action_at_position(position: Vector2) -> String:
	for button in [_attack_btn, _filament_btn, _ability_btn]:
		if button and button.visible and button.get_global_rect().has_point(position):
			return str(button.get_meta("touch_action", ""))
	return ""


func _apply_layout() -> void:
	if not _root or _root.get_child_count() < 4:
		return

	var buttons: Array[Button] = []
	for child in _root.get_children():
		if child is Button:
			buttons.append(child)

	var swipe_zone: ColorRect = _root.find_child("SwipeZone") as ColorRect
	var viewport_size := get_viewport().get_visible_rect().size
	var button_y := maxf(16.0, viewport_size.y - 108.0)

	if left_handed:
		# Buttons on left, swipe on right
		var base_x: float = 24.0
		var base_y: float = button_y
		for i in buttons.size():
			buttons[i].position = Vector2(base_x + i * 90, base_y)
		if swipe_zone:
			swipe_zone.position = Vector2(maxf(0.0, viewport_size.x - 230.0), maxf(0.0, viewport_size.y - 240.0))
	else:
		# Buttons on right, swipe on left
		var base_x: float = maxf(24.0, viewport_size.x - 104.0)
		var base_y: float = button_y
		for i in buttons.size():
			buttons[i].position = Vector2(base_x - i * 90, base_y)
		if swipe_zone:
			swipe_zone.position = Vector2(24, maxf(0.0, viewport_size.y - 240.0))
	if _rotation_prompt:
		_rotation_prompt.visible = is_touch_device and viewport_size.y > viewport_size.x


func set_left_handed(enabled: bool) -> void:
	left_handed = enabled
	_apply_layout()


func set_visible_touch(show: bool) -> void:
	if _root:
		_root.visible = show
