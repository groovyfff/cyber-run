## Procedural skeletal animator with smooth pose blending for Kestrel-9.
extends Node
class_name CharacterAnimator

var skeleton: Skeleton3D
var anim_state: String = "idle"
var run_speed: float = 15.0
var flow_tier: int = 0

var _phase: float = 0.0
var _blend_from: Dictionary = {}
var _blend_to: Dictionary = {}
var _blend_t: float = 1.0
var _blend_duration: float = 0.15
var _upper_overlay: String = ""
var _overlay_t: float = 0.0


func _ready() -> void:
	_apply_pose(_pose_idle())


func _process(delta: float) -> void:
	if skeleton == null:
		return
	_phase += delta * lerpf(8.0, 14.0, clampf(run_speed / 30.0, 0.0, 1.0))
	if _blend_t < 1.0:
		_blend_t = minf(_blend_t + delta / maxf(_blend_duration, 0.01), 1.0)
	var base_pose := _get_state_pose()
	if _blend_t < 1.0:
		base_pose = _lerp_pose(_blend_from, base_pose, _ease(_blend_t))
	if _overlay_t > 0.0:
		_overlay_t = maxf(_overlay_t - delta, 0.0)
		var overlay := _get_overlay_pose()
		base_pose = _lerp_pose(base_pose, overlay, 1.0 - _overlay_t / 0.25)
	_apply_pose(base_pose)


func set_anim_state(state: String, blend_time: float = 0.12) -> void:
	if state == anim_state and _blend_t >= 1.0:
		return
	_blend_from = _read_current_pose()
	anim_state = state
	_blend_to = _get_state_pose()
	_blend_t = 0.0
	_blend_duration = blend_time


func play_overlay(overlay: String, duration: float = 0.25) -> void:
	_upper_overlay = overlay
	_overlay_t = duration


func set_run_speed(speed: float) -> void:
	run_speed = speed


func set_flow_tier(tier: int) -> void:
	flow_tier = tier


func _get_state_pose() -> Dictionary:
	match anim_state:
		"intro": return _pose_intro()
		"run", "lane_l", "lane_r": return _pose_run()
		"run_fast": return _pose_run_fast()
		"jump_anticipate": return _pose_jump_anticipate()
		"jump_rise": return _pose_jump_rise()
		"fall": return _pose_fall()
		"land_soft": return _pose_land_soft()
		"land_hard": return _pose_land_hard()
		"slide": return _pose_slide()
		"wall_run_l": return _pose_wall_run(-1)
		"wall_run_r": return _pose_wall_run(1)
		"wall_jump": return _pose_wall_jump()
		"dodge_l": return _pose_dodge(-1)
		"dodge_r": return _pose_dodge(1)
		"perfect_dodge": return _pose_perfect_dodge()
		"attack": return _pose_attack()
		"attack_air": return _pose_attack_air()
		"attack_heavy": return _pose_attack_heavy()
		"filament_launch": return _pose_filament_launch()
		"filament_pull": return _pose_filament_pull()
		"filament_swing": return _pose_filament_swing()
		"vault": return _pose_vault()
		"finisher": return _pose_finisher()
		"hit": return _pose_hit()
		"stumble": return _pose_stumble()
		"victory": return _pose_victory()
		"defeat": return _pose_defeat()
		_: return _pose_idle()


func _get_overlay_pose() -> Dictionary:
	match _upper_overlay:
		"attack": return _pose_attack()
		"attack_air": return _pose_attack_air()
		_: return _get_state_pose()


func _apply_pose(pose: Dictionary) -> void:
	# Pose dictionaries contain animation offsets. Every bone must still receive
	# its authored rest translation; otherwise bones omitted by a pose collapse
	# to the skeleton origin in WebGL.
	for idx in skeleton.get_bone_count():
		var bone_name := skeleton.get_bone_name(idx)
		var t: Transform3D = pose.get(bone_name, Transform3D.IDENTITY)
		var rest := skeleton.get_bone_rest(idx)
		skeleton.set_bone_pose_rotation(idx, rest.basis.get_rotation_quaternion() * t.basis.get_rotation_quaternion())
		skeleton.set_bone_pose_position(idx, rest.origin + t.origin)


func _read_current_pose() -> Dictionary:
	var pose := {}
	for i in skeleton.get_bone_count():
		var n := skeleton.get_bone_name(i)
		var rot := skeleton.get_bone_pose_rotation(i)
		var pos := skeleton.get_bone_pose_position(i)
		var rest := skeleton.get_bone_rest(i)
		var offset_rot := rest.basis.get_rotation_quaternion().inverse() * rot
		pose[n] = Transform3D(Basis(offset_rot), pos - rest.origin)
	return pose


func _lerp_pose(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	var keys := a.keys()
	for k in b:
		if k not in keys:
			keys.append(k)
	for bone in keys:
		var ta: Transform3D = a.get(bone, Transform3D.IDENTITY)
		var tb: Transform3D = b.get(bone, Transform3D.IDENTITY)
		out[bone] = ta.interpolate_with(tb, t)
	return out


func _ease(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


func _bone_rot(bone: String, rot: Vector3) -> Dictionary:
	return {bone: Transform3D(Basis.from_euler(rot), Vector3.ZERO)}


func _merge(base: Dictionary, extra: Dictionary) -> Dictionary:
	var out := base.duplicate()
	for k in extra:
		out[k] = extra[k]
	return out


func _pose_idle() -> Dictionary:
	return _merge(_pose_run(), _bone_rot("arm_l_u", Vector3(0.1, 0, 0.2)))


func _pose_intro() -> Dictionary:
	var p := _pose_idle()
	return _merge(p, _bone_rot("chest", Vector3(-0.3, 0, 0)))


func _pose_run() -> Dictionary:
	var s := sin(_phase)
	var c := cos(_phase)
	var p := {}
	p = _merge(p, _bone_rot("leg_l_u", Vector3(deg_to_rad(35.0) * s, 0, 0)))
	p = _merge(p, _bone_rot("leg_r_u", Vector3(deg_to_rad(-35.0) * s, 0, 0)))
	p = _merge(p, _bone_rot("leg_l_l", Vector3(deg_to_rad(25.0) * maxf(s, 0), 0, 0)))
	p = _merge(p, _bone_rot("leg_r_l", Vector3(deg_to_rad(25.0) * maxf(-s, 0), 0, 0)))
	p = _merge(p, _bone_rot("arm_l_u", Vector3(deg_to_rad(-25.0) * s, 0, 0)))
	p = _merge(p, _bone_rot("arm_r_u", Vector3(deg_to_rad(25.0) * s, 0, 0)))
	p = _merge(p, _bone_rot("chest", Vector3(deg_to_rad(8.0 + 4.0 * c), 0, 0)))
	p = _merge(p, _bone_rot("head", Vector3(deg_to_rad(-4.0), 0, 0)))
	return p


func _pose_run_fast() -> Dictionary:
	var p := _pose_run()
	return _merge(p, _bone_rot("chest", Vector3(deg_to_rad(15.0), 0, 0)))


func _pose_jump_anticipate() -> Dictionary:
	return _merge(_pose_run(), _bone_rot("chest", Vector3(deg_to_rad(-18.0), 0, 0)))


func _pose_jump_rise() -> Dictionary:
	var p := {}
	p = _merge(p, _bone_rot("leg_l_u", Vector3(deg_to_rad(-25.0), 0, 0)))
	p = _merge(p, _bone_rot("leg_r_u", Vector3(deg_to_rad(-20.0), 0, 0)))
	p = _merge(p, _bone_rot("arm_l_u", Vector3(deg_to_rad(-50.0), 0, 0)))
	p = _merge(p, _bone_rot("arm_r_u", Vector3(deg_to_rad(-45.0), 0, 0)))
	p = _merge(p, _bone_rot("chest", Vector3(deg_to_rad(10.0), 0, 0)))
	return p


func _pose_fall() -> Dictionary:
	return _merge(_pose_jump_rise(), _bone_rot("chest", Vector3(deg_to_rad(25.0), 0, 0)))


func _pose_land_soft() -> Dictionary:
	return _merge(_pose_run(), _bone_rot("chest", Vector3(deg_to_rad(-12.0), 0, 0)))


func _pose_land_hard() -> Dictionary:
	return _merge(_pose_slide(), _bone_rot("chest", Vector3(deg_to_rad(-25.0), 0, 0)))


func _pose_slide() -> Dictionary:
	var p := {}
	p = _merge(p, _bone_rot("chest", Vector3(deg_to_rad(55.0), 0, 0)))
	p = _merge(p, _bone_rot("leg_l_u", Vector3(deg_to_rad(70.0), 0, 0)))
	p = _merge(p, _bone_rot("leg_r_u", Vector3(deg_to_rad(75.0), 0, 0)))
	p = _merge(p, _bone_rot("arm_r_u", Vector3(deg_to_rad(-30.0), 0, deg_to_rad(40.0))))
	return p


func _pose_wall_run(side: int) -> Dictionary:
	var lean := deg_to_rad(20.0 * side)
	return _merge(_pose_run(), _bone_rot("chest", Vector3(0, 0, lean)))


func _pose_wall_jump() -> Dictionary:
	return _pose_jump_rise()


func _pose_dodge(side: int) -> Dictionary:
	return _merge(_pose_slide(), _bone_rot("chest", Vector3(0, deg_to_rad(25.0 * side), deg_to_rad(30.0 * side))))


func _pose_perfect_dodge() -> Dictionary:
	return _merge(_pose_dodge(1), _bone_rot("head", Vector3(0, deg_to_rad(15.0), 0)))


func _pose_attack() -> Dictionary:
	var p := _pose_run()
	p = _merge(p, _bone_rot("arm_r_u", Vector3(deg_to_rad(-70.0), deg_to_rad(-20.0), 0)))
	p = _merge(p, _bone_rot("arm_r_l", Vector3(deg_to_rad(-40.0), 0, 0)))
	p = _merge(p, _bone_rot("chest", Vector3(deg_to_rad(5.0), deg_to_rad(15.0), 0)))
	return p


func _pose_attack_air() -> Dictionary:
	return _merge(_pose_fall(), _bone_rot("arm_r_u", Vector3(deg_to_rad(-90.0), 0, 0)))


func _pose_attack_heavy() -> Dictionary:
	return _merge(_pose_attack(), _bone_rot("arm_l_u", Vector3(deg_to_rad(-50.0), deg_to_rad(20.0), 0)))


func _pose_filament_launch() -> Dictionary:
	return _merge(_pose_jump_rise(), _bone_rot("hand_r", Vector3(deg_to_rad(-30.0), 0, 0)))


func _pose_filament_pull() -> Dictionary:
	return _merge(_pose_fall(), _bone_rot("arm_r_u", Vector3(deg_to_rad(-120.0), 0, 0)))


func _pose_filament_swing() -> Dictionary:
	return _merge(_pose_fall(), _bone_rot("chest", Vector3(deg_to_rad(30.0), 0, deg_to_rad(20.0))))


func _pose_vault() -> Dictionary:
	return _merge(_pose_jump_rise(), _bone_rot("leg_r_u", Vector3(deg_to_rad(45.0), 0, 0)))


func _pose_finisher() -> Dictionary:
	return _merge(_pose_attack_heavy(), _bone_rot("chest", Vector3(deg_to_rad(-12.0), deg_to_rad(30.0), 0)))


func _pose_hit() -> Dictionary:
	return _merge(_pose_run(), _bone_rot("chest", Vector3(deg_to_rad(-15.0), deg_to_rad(-20.0), 0)))


func _pose_stumble() -> Dictionary:
	return _merge(_pose_hit(), _bone_rot("head", Vector3(deg_to_rad(10.0), 0, 0)))


func _pose_victory() -> Dictionary:
	var p := {}
	p = _merge(p, _bone_rot("arm_r_u", Vector3(deg_to_rad(-160.0), 0, 0)))
	p = _merge(p, _bone_rot("arm_l_u", Vector3(deg_to_rad(-30.0), 0, 0)))
	p = _merge(p, _bone_rot("chest", Vector3(deg_to_rad(-8.0), 0, 0)))
	return p


func _pose_defeat() -> Dictionary:
	return _merge(_pose_idle(), _bone_rot("chest", Vector3(deg_to_rad(40.0), 0, 0)))
