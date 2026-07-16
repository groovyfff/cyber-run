## Simple procedural enemy bone animation.
extends Node
class_name EnemyAnimator

var skeleton: Skeleton3D
var enemy_type: String = "lane_blocker"
var is_attacking: bool = false
var _phase: float = 0.0


func _process(delta: float) -> void:
	if skeleton == null:
		return
	_phase += delta * 4.0
	var s := sin(_phase)
	match enemy_type:
		"aerial_drone":
			_rotate("arm_fl", Vector3(0, 0, deg_to_rad(30.0 * s)))
			_rotate("arm_fr", Vector3(0, 0, deg_to_rad(-30.0 * s)))
			_rotate("core", Vector3(deg_to_rad(5.0 * s), _phase, 0))
		"charging_unit":
			_rotate("body", Vector3(deg_to_rad(-10.0 + 5.0 * s), 0, 0))
		"pursuer":
			_rotate("blade_l", Vector3(deg_to_rad(20.0 * s), 0, 0))
			_rotate("blade_r", Vector3(deg_to_rad(-20.0 * s), 0, 0))
		"fracture_construct":
			_rotate("shard_a", Vector3(0, _phase * 0.5, deg_to_rad(15.0 * s)))
			_rotate("shard_b", Vector3(deg_to_rad(10.0 * s), -_phase * 0.4, 0))
		_:
			_rotate("body", Vector3(0, 0, deg_to_rad(3.0 * s)))
	if is_attacking:
		_rotate("head" if enemy_type == "lane_blocker" else "barrel", Vector3(deg_to_rad(-20.0), 0, 0))


func play_attack() -> void:
	is_attacking = true
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_callback(func(): is_attacking = false)


func _rotate(bone: String, rot: Vector3) -> void:
	var idx := skeleton.find_bone(bone)
	if idx < 0:
		return
	skeleton.set_bone_pose_rotation(idx, Basis.from_euler(rot).get_rotation_quaternion())
