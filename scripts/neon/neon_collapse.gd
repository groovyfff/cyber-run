extends AnimatableBody3D
class_name NeonCollapsingPanel

var triggered := false
var _fall_speed := 0.0


func _physics_process(delta: float) -> void:
	if not triggered:
		var players := get_tree().get_nodes_in_group("neon_player")
		if not players.is_empty() and global_position.z - players[0].global_position.z < 14.0:
			triggered = true
			var audio := get_node_or_null("/root/AudioManager")
			if audio: audio.play_sfx("warning")
	else:
		_fall_speed += 12.0 * delta
		position.y -= _fall_speed * delta
		rotation.x += delta * .8
		if position.y < -4.0:
			collision_layer = 0
			set_physics_process(false)
