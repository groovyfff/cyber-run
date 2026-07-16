## Lightweight scarf / coat-tail secondary motion (no cloth sim).
extends Node
class_name ScarfSecondaryMotion

var skeleton: Skeleton3D
var scarf_bone: int = -1
var _velocity: Vector3 = Vector3.ZERO
var _last_player_speed: float = 0.0


func _process(delta: float) -> void:
	if skeleton == null or scarf_bone < 0:
		return
	var speed := 10.0
	var tree := Engine.get_main_loop() as SceneTree
	if tree:
		var game_state := tree.root.get_node_or_null("GameState")
		if game_state:
			speed = float(game_state.get("current_speed"))
	var target_rot := Vector3(
		deg_to_rad(15.0 + speed * 0.8),
		sin(Time.get_ticks_msec() * 0.004) * 0.15,
		deg_to_rad(-8.0 - speed * 0.3)
	)
	_velocity = _velocity.lerp(target_rot, delta * 6.0)
	var base_rot := skeleton.get_bone_pose_rotation(scarf_bone)
	var extra := Basis.from_euler(_velocity)
	skeleton.set_bone_pose_rotation(scarf_bone, (Basis(base_rot) * extra).get_rotation_quaternion())
