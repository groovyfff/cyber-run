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
const SWIPE_THRESHOLD: float = 50.0

var _attack_btn: TouchScreenButton
var _filament_btn: TouchScreenButton
var _ability_btn: TouchScreenButton


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_detect_touch()
	_build_ui()
	_apply_layout()


func _detect_touch() -> void:
	is_touch_device = DisplayServer.is_touchscreen_available() or OS.has_feature("web")


func qa_force_visible() -> void:
	is_touch_device = true
	if _root:
		_root.visible = true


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
			_swipe_start = touch.position
			_is_swiping = true
		else:
			if _is_swiping:
				var delta: Vector2 = touch.position - _swipe_start
				_process_swipe(delta)
			_is_swiping = false

	elif event is InputEventScreenDrag:
		pass  # Could add visual feedback here


func _process_swipe(delta: Vector2) -> void:
	if delta.length() < SWIPE_THRESHOLD:
		return
	if abs(delta.x) > abs(delta.y):
		if delta.x > 0:
			swipe_right.emit()
			Input.action_press("move_right")
			await get_tree().create_timer(0.1).timeout
			Input.action_release("move_right")
		else:
			swipe_left.emit()
			Input.action_press("move_left")
			await get_tree().create_timer(0.1).timeout
			Input.action_release("move_left")
	else:
		if delta.y > 0:
			swipe_down.emit()
			Input.action_press("slide")
			await get_tree().create_timer(0.1).timeout
			Input.action_release("slide")
		else:
			swipe_up.emit()
			Input.action_press("jump")
			await get_tree().create_timer(0.1).timeout
			Input.action_release("jump")


## ─── Build UI ────────────────────────────────────────────────────
func _build_ui() -> void:
	_root = Control.new()
	_root.name = "TouchRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = is_touch_device
	add_child(_root)

	# Action buttons (right side by default)
	_attack_btn = _create_action_button("ATK", COL_ACCENT, func() -> void:
		attack_pressed.emit()
		Input.action_press("attack")
		await get_tree().create_timer(0.1).timeout
		Input.action_release("attack")
	)

	_filament_btn = _create_action_button("FIL", COL_SECONDARY, func() -> void:
		filament_pressed.emit()
		Input.action_press("filament")
		await get_tree().create_timer(0.1).timeout
		Input.action_release("filament")
	)

	_ability_btn = _create_action_button("ABL", COL_AMBER, func() -> void:
		ability_pressed.emit()
		Input.action_press("dodge")
		await get_tree().create_timer(0.1).timeout
		Input.action_release("dodge")
	)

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


func _create_action_button(text: String, color: Color, callback: Callable) -> TouchScreenButton:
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

	# We return null for TouchScreenButton compat; using Button directly
	return null


func _apply_layout() -> void:
	if not _root or _root.get_child_count() < 4:
		return

	var buttons: Array[Button] = []
	for child in _root.get_children():
		if child is Button:
			buttons.append(child)

	var swipe_zone: ColorRect = _root.find_child("SwipeZone") as ColorRect

	if left_handed:
		# Buttons on left, swipe on right
		var base_x: float = 30.0
		var base_y: float = 500.0
		for i in buttons.size():
			buttons[i].position = Vector2(base_x + i * 90, base_y)
		if swipe_zone:
			swipe_zone.position = Vector2(1050, 480)
	else:
		# Buttons on right, swipe on left
		var base_x: float = 1060.0
		var base_y: float = 500.0
		for i in buttons.size():
			buttons[i].position = Vector2(base_x - i * 90, base_y)
		if swipe_zone:
			swipe_zone.position = Vector2(30, 480)


func set_left_handed(enabled: bool) -> void:
	left_handed = enabled
	_apply_layout()


func set_visible_touch(show: bool) -> void:
	if _root:
		_root.visible = show
