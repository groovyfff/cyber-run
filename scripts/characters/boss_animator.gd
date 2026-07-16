## Procedural boss animation — idle, attack telegraph, hit, defeat.
extends Node
class_name BossAnimator

var skeleton: Skeleton3D
var boss_id: String = ""
var phase: int = 1
var telegraphing: bool = false
var attacking: bool = false

var _phase_t: float = 0.0
var _pulse: float = 0.0


func _process(delta: float) -> void:
	if skeleton == null:
		return
	_phase_t += delta
	_pulse += delta * (6.0 if telegraphing else 3.0)
	var pose := _base_pose()
	if telegraphing:
		pose = _blend_pose(pose, _telegraph_pose(), 0.35 + sin(_pulse * 8.0) * 0.15)
	if attacking:
		pose = _blend_pose(pose, _attack_pose(), 0.5)
	_apply_pose(pose)
	_orbit_fragments(delta)


func set_phase(p: int) -> void:
	phase = p


func set_telegraph(active: bool) -> void:
	telegraphing = active


func set_attacking(active: bool) -> void:
	attacking = active


func _base_pose() -> Dictionary:
	var pose: Dictionary = {}
	var hover := sin(_phase_t * 2.0) * 0.08
	var phase_scale := 1.0 + float(maxi(phase - 1, 0)) * 0.32
	match boss_id:
		"coil_warden":
			pose["root"] = Vector3(0, hover, 0)
			pose["coil_l"] = Vector3(0, sin(_phase_t * 4.0) * 7.0 * phase_scale, 0)
			pose["coil_r"] = Vector3(0, cos(_phase_t * 4.0) * 7.0 * phase_scale, 0)
			pose["arm_l"] = Vector3(0, sin(_phase_t * 3.0) * 5.0, 0)
			pose["arm_r"] = Vector3(0, cos(_phase_t * 3.0) * 5.0, 0)
		"glass_mantis":
			pose["root"] = Vector3(0, hover + abs(sin(_phase_t * 6.0)) * 0.15, 0)
			pose["thorax"] = Vector3(sin(_phase_t * 5.0) * 8.0, 0, 0)
			pose["blade_l"] = Vector3(0, 0, (-20.0 - sin(_phase_t * 8.0) * 10.0) * phase_scale)
			pose["blade_r"] = Vector3(0, 0, (20.0 + sin(_phase_t * 8.0) * 10.0) * phase_scale)
			for i in range(4):
				pose["leg_l_%d" % i] = Vector3(0, 0, -30.0 + sin(_phase_t * 10.0 + float(i)) * 12.0)
				pose["leg_r_%d" % i] = Vector3(0, 0, 30.0 - sin(_phase_t * 10.0 + float(i)) * 12.0)
		"null_architect":
			pose["root"] = Vector3(sin(_phase_t) * 0.2, hover * 2.0, cos(_phase_t) * 0.2)
			pose["core"] = Vector3(sin(_phase_t * 2.0) * 5.0, 0, cos(_phase_t * 2.0) * 5.0)
			pose["halo"] = Vector3(0, 0, _phase_t * 40.0 * phase_scale)
			for i in range(6):
				pose["frag_%d" % i] = Vector3(0, sin(_phase_t * 3.0 + float(i)) * 15.0, _phase_t * 25.0 + float(i) * 20.0)
	return pose


func _telegraph_pose() -> Dictionary:
	var pose: Dictionary = {}
	match boss_id:
		"coil_warden":
			pose["torso"] = Vector3(-8.0, 0, 0)
			pose["head"] = Vector3(-5.0, 0, 0)
		"glass_mantis":
			pose["thorax"] = Vector3(-15.0, -5.0, 0)
			pose["blade_l"] = Vector3(0, 0, -45.0)
			pose["blade_r"] = Vector3(0, 0, 45.0)
		"null_architect":
			pose["core"] = Vector3(0, 0, 0)
			for i in range(6):
				pose["frag_%d" % i] = Vector3(0, 0, 60.0)
	return pose


func _attack_pose() -> Dictionary:
	var pose: Dictionary = {}
	match boss_id:
		"coil_warden":
			pose["arm_l"] = Vector3(-40.0, 0, 0)
			pose["arm_r"] = Vector3(-40.0, 0, 0)
		"glass_mantis":
			pose["blade_l"] = Vector3(0, 0, -70.0)
			pose["blade_r"] = Vector3(0, 0, 70.0)
		"null_architect":
			for i in range(4):
				pose["tendril_%d" % i] = Vector3(0, -30.0, 0)
	return pose


func _apply_pose(pose: Dictionary) -> void:
	for bone_name in pose:
		var idx := skeleton.find_bone(bone_name)
		if idx < 0:
			continue
		var rot: Vector3 = pose[bone_name]
		var rest: Transform3D = skeleton.get_bone_rest(idx)
		var basis := Basis.from_euler(rot * (PI / 180.0))
		skeleton.set_bone_pose_rotation(idx, basis.get_rotation_quaternion())


func _blend_pose(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out: Dictionary = a.duplicate()
	for k in b:
		if out.has(k):
			out[k] = out[k].lerp(b[k], t)
		else:
			out[k] = b[k]
	return out


func _orbit_fragments(delta: float) -> void:
	if boss_id != "null_architect":
		return
	for i in range(6):
		var idx := skeleton.find_bone("frag_%d" % i)
		if idx < 0:
			continue
		var angle := _phase_t * (1.2 + float(phase - 1) * 0.35) + float(i) * TAU / 6.0
		var rest: Transform3D = skeleton.get_bone_rest(idx)
		var radius := 1.7 + float(phase - 1) * 0.38
		var offset := Vector3(cos(angle) * radius, sin(angle * 2.0) * (0.4 + phase * 0.08), sin(angle) * radius)
		skeleton.set_bone_pose_position(idx, rest.origin + offset)
