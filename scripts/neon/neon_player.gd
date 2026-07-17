extends CharacterBody3D
class_name NeonRunnerPlayer

signal death_requested(kind: String)
signal action_performed(action: String)

const LANE_X := [-2.05, 0.0, 2.05]
const GRAVITY := 25.0
const JUMP_VELOCITY := 11.2
const LANE_SPEED := 13.5

var run_active := false
var dead := false
var lane := 1
var target_lane := 1
var forward_speed := 14.0
var sliding := false
var _slide_left := 0.0
var _coyote := 0.0
var _jump_buffer := 0.0
var _lane_queue := 0
var _anim: AnimationPlayer
var _current_anim := ""
var _normal_shape: CollisionShape3D
var _slide_shape: CollisionShape3D
var _last_grounded := false
var last_impact_source := ""


func _ready() -> void:
	collision_layer = 1
	collision_mask = 2 | 64
	_normal_shape = get_node("NormalCollider")
	_slide_shape = get_node("SlideCollider")
	_anim = _find_animation_player(self)
	_play("idle")


func set_run_enabled(enabled: bool) -> void:
	run_active = enabled
	if enabled:
		_play("run")
	else:
		velocity = Vector3.ZERO


func reset_runner() -> void:
	dead = false
	last_impact_source = ""
	run_active = false
	lane = 1
	target_lane = 1
	position = Vector3(0, 0.5, 0)
	velocity = Vector3.ZERO
	set_slide(false)
	_play("ready")


func queue_lane(direction: int) -> void:
	if not run_active or dead:
		return
	_lane_queue = clampi(_lane_queue + direction, -1, 1)


func queue_jump() -> void:
	if run_active and not dead:
		_jump_buffer = 0.15


func queue_slide() -> void:
	if run_active and not dead:
		set_slide(true)
		_slide_left = 0.72


func set_slide(enabled: bool) -> void:
	sliding = enabled
	_normal_shape.disabled = enabled
	_slide_shape.disabled = not enabled
	if enabled:
		_play("slide")


func impact(kind: String) -> void:
	if dead:
		return
	dead = true
	last_impact_source = kind
	run_active = false
	velocity = Vector3.ZERO
	set_slide(false)
	_play("impact")
	death_requested.emit(kind)


func play_death() -> void:
	_play("death")


func play_record_pose() -> void:
	_play("new_record")


func _physics_process(delta: float) -> void:
	if dead or not run_active:
		return
	_jump_buffer = maxf(0.0, _jump_buffer - delta)
	_coyote = 0.11 if is_on_floor() else maxf(0.0, _coyote - delta)
	if _lane_queue != 0 and absf(position.x - LANE_X[target_lane]) < 0.18:
		var old := target_lane
		target_lane = clampi(target_lane + _lane_queue, 0, 2)
		_lane_queue = 0
		if target_lane != old:
			_sfx("lane_change")
			_play("lane_left" if target_lane < old else "lane_right")
			action_performed.emit("lane")
	position.x = move_toward(position.x, LANE_X[target_lane], LANE_SPEED * delta)
	if absf(position.x - LANE_X[target_lane]) < 0.04:
		position.x = LANE_X[target_lane]
		lane = target_lane

	if _jump_buffer > 0.0 and _coyote > 0.0 and not sliding:
		velocity.y = JUMP_VELOCITY
		_jump_buffer = 0.0
		_coyote = 0.0
		_play("jump_rise")
		_sfx("jump")
		action_performed.emit("jump")
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
		if velocity.y < -1.0:
			_play("fall")
	elif not _last_grounded:
		_play("land")
		_sfx("landing")

	if sliding:
		_slide_left -= delta
		if _slide_left <= 0.0:
			set_slide(false)
			_play("run_fast" if forward_speed > 22.0 else "run")
	velocity.z = -forward_speed
	# CharacterBody3D's motion test is already swept. Add the explicit forward
	# query only near maximum speed, where a sub-half-metre hazard could otherwise
	# cross an entire physics step; avoiding it at lower speed also preserves
	# deliberate near-miss forgiveness during lane transitions.
	if forward_speed > 24.0:
		_swept_hazard_check(delta)
	move_and_slide()
	for index in get_slide_collision_count():
		var hit := get_slide_collision(index).get_collider()
		if hit and hit.get_meta("lethal", false):
			impact(str(hit.get_meta("obstacle_kind", hit.name)))
			return
	if position.y < -2.5:
		impact("gap")
	_last_grounded = is_on_floor()
	if not sliding and is_on_floor() and absf(position.x - LANE_X[target_lane]) < .08:
		_play("run_fast" if forward_speed > 22.0 else "run")


func _swept_hazard_check(delta: float) -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(.40, .78 if sliding else 1.52, maxf(.45, forward_speed * delta + .28))
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0, .35 if sliding else .65, -shape.size.z*.5))
	query.collision_mask = 2
	query.exclude = [get_rid()]
	for result in get_world_3d().direct_space_state.intersect_shape(query, 4):
		var collider: Object = result.get("collider")
		if collider and collider.get_meta("lethal", false):
			impact(str(collider.get_meta("obstacle_kind", collider.name)))
			return


func _play(name: String) -> void:
	if _anim == null or _current_anim == name:
		return
	if _anim.has_animation(name):
		_anim.play(name, 0.14)
		_current_anim = name


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null


func _sfx(name: String) -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx(name)
