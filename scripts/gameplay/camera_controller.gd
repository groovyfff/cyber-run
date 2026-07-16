## camera_controller.gd — Smooth follow camera with flow-reactive FOV
## Attach to a Camera3D node in the gameplay scene.
extends Camera3D

class_name CameraController

# ---------------------------------------------------------------------------
# Properties
# ---------------------------------------------------------------------------
@export var follow_target: NodePath = NodePath("")
@export var offset: Vector3 = Vector3(0.0, 4.0, 8.0)
@export var look_offset: Vector3 = Vector3(0.0, 1.0, 0.0)
@export var follow_speed: float = 5.0
@export var anticipation_strength: float = 0.5

## FOV range
@export var base_fov: float = 65.0
@export var max_fov: float = 85.0
var _target_fov: float = 65.0

## Internal references
var _target_node: Node3D = null
var _last_target_x: float = 0.0

# ---------------------------------------------------------------------------
# Collision Avoidance
# ---------------------------------------------------------------------------
@export var collision_margin: float = 0.3
var _ray_query: PhysicsRayQueryParameters3D = null


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------
func _ready() -> void:
	if not follow_target.is_empty():
		_target_node = get_node_or_null(follow_target)
	_target_fov = base_fov
	fov = base_fov


func _process(delta: float) -> void:
	if _target_node == null:
		if not follow_target.is_empty():
			_target_node = get_node_or_null(follow_target)
		if _target_node == null:
			return

	_update_position(delta)
	_update_look(delta)
	_update_fov(delta)


# ---------------------------------------------------------------------------
# Position
# ---------------------------------------------------------------------------
func _update_position(delta: float) -> void:
	# Lane-change anticipation: shift camera slightly in the movement direction
	var target_x := _target_node.position.x
	var x_velocity := (target_x - _last_target_x) / maxf(delta, 0.001)
	_last_target_x = target_x

	var anticipation_offset := Vector3(x_velocity * anticipation_strength * 0.1, 0.0, 0.0)
	var desired_pos := _target_node.global_position + offset + anticipation_offset

	# Collision avoidance — pull camera forward if geometry is in the way
	desired_pos = _avoid_collision(desired_pos)

	global_position = global_position.lerp(desired_pos, minf(follow_speed * delta, 1.0))


# ---------------------------------------------------------------------------
# Look At
# ---------------------------------------------------------------------------
func _update_look(_delta: float) -> void:
	if _target_node:
		var look_pos := _target_node.global_position + look_offset
		look_at(look_pos, Vector3.UP)


# ---------------------------------------------------------------------------
# FOV — widens with Flow tier
# ---------------------------------------------------------------------------
func _update_fov(delta: float) -> void:
	var tier := GameState.flow_tier as int
	var t := clampf(float(tier) / 3.0, 0.0, 1.0)
	_target_fov = lerpf(base_fov, max_fov, t)
	fov = lerpf(fov, _target_fov, minf(3.0 * delta, 1.0))


# ---------------------------------------------------------------------------
# Collision Avoidance
# ---------------------------------------------------------------------------
func _avoid_collision(desired: Vector3) -> Vector3:
	if _target_node == null:
		return desired

	var space_state := get_world_3d().direct_space_state
	if space_state == null:
		return desired

	var from := _target_node.global_position + look_offset
	var query := PhysicsRayQueryParameters3D.create(from, desired)
	query.collision_mask = 0b01000010  # obstacles + ground layers
	query.exclude = [_target_node.get_rid()] if _target_node is CollisionObject3D else []

	var result := space_state.intersect_ray(query)
	if result.is_empty():
		return desired

	# Pull camera to just before hit point
	var hit_point: Vector3 = result["position"]
	var safe_pos := hit_point + (from - hit_point).normalized() * collision_margin
	return safe_pos
