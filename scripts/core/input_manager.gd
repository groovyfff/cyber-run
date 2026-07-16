## input_manager.gd — Global input singleton (Autoload)
## Handles action buffering, coyote time, and touch/swipe detection.
extends Node

# ---------------------------------------------------------------------------
# Signals
# ---------------------------------------------------------------------------
signal action_buffered(action_name: String)
signal swipe_detected(direction: Vector2)

# ---------------------------------------------------------------------------
# Buffer / Coyote
# ---------------------------------------------------------------------------
## Each entry: { "action": String, "timestamp": float }
var input_buffer: Array[Dictionary] = []
var buffer_window: float = 0.15          # seconds an action stays valid
var coyote_time: float = 0.12            # grace period after leaving ground
var is_coyote_active: bool = false
var _coyote_timer: float = 0.0

# ---------------------------------------------------------------------------
# Touch / Swipe
# ---------------------------------------------------------------------------
var touch_enabled: bool = false
var _touch_start_pos: Vector2 = Vector2.ZERO
var _touch_start_time: float = 0.0
var _is_touching: bool = false
const SWIPE_MIN_DISTANCE: float = 50.0   # pixels
const SWIPE_MAX_TIME: float = 0.4        # seconds


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	touch_enabled = _detect_touch()


func _process(delta: float) -> void:
	_flush_expired_buffer()
	_update_coyote(delta)


func _unhandled_input(event: InputEvent) -> void:
	if touch_enabled:
		_process_touch_input(event)

	# Auto-buffer mapped actions on press
	for action_name: String in ["move_left", "move_right", "jump", "slide", "attack", "filament", "dodge", "ability"]:
		if event.is_action_pressed(action_name):
			buffer_action(action_name)


# ---------------------------------------------------------------------------
# Buffer API
# ---------------------------------------------------------------------------
func buffer_action(action_name: String) -> void:
	input_buffer.append({
		"action": action_name,
		"timestamp": Time.get_ticks_msec() / 1000.0,
	})
	action_buffered.emit(action_name)


func has_buffered(action_name: String) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	for entry: Dictionary in input_buffer:
		if entry["action"] == action_name and (now - entry["timestamp"]) <= buffer_window:
			return true
	return false


func consume_buffered(action_name: String) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	for i: int in range(input_buffer.size() - 1, -1, -1):
		var entry: Dictionary = input_buffer[i]
		if entry["action"] == action_name and (now - entry["timestamp"]) <= buffer_window:
			input_buffer.remove_at(i)
			return true
	return false


func _flush_expired_buffer() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var cutoff := now - buffer_window
	while input_buffer.size() > 0 and input_buffer[0]["timestamp"] < cutoff:
		input_buffer.remove_at(0)


# ---------------------------------------------------------------------------
# Coyote Time
# ---------------------------------------------------------------------------
func start_coyote() -> void:
	is_coyote_active = true
	_coyote_timer = coyote_time


func _update_coyote(delta: float) -> void:
	if is_coyote_active:
		_coyote_timer -= delta
		if _coyote_timer <= 0.0:
			is_coyote_active = false


# ---------------------------------------------------------------------------
# Touch / Swipe
# ---------------------------------------------------------------------------
func _detect_touch() -> bool:
	# The gameplay TouchControls layer owns gesture routing so touches that begin
	# over action buttons cannot leak into lane/jump input. Keeping a second
	# global recognizer enabled would enqueue every swipe twice.
	return false


func _process_touch_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed:
			_touch_start_pos = touch_event.position
			_touch_start_time = Time.get_ticks_msec() / 1000.0
			_is_touching = true
		else:
			if _is_touching:
				_evaluate_swipe(touch_event.position)
			_is_touching = false


func _evaluate_swipe(end_pos: Vector2) -> void:
	var elapsed := (Time.get_ticks_msec() / 1000.0) - _touch_start_time
	if elapsed > SWIPE_MAX_TIME:
		return

	var diff := end_pos - _touch_start_pos
	if diff.length() < SWIPE_MIN_DISTANCE:
		return

	var direction := diff.normalized()
	swipe_detected.emit(direction)

	# Map swipes to game actions
	if absf(direction.x) > absf(direction.y):
		if direction.x > 0.0:
			buffer_action("move_right")
		else:
			buffer_action("move_left")
	else:
		if direction.y < 0.0:
			buffer_action("jump")
		else:
			buffer_action("slide")
