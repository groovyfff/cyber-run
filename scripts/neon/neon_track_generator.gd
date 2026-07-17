extends Node3D
class_name NeonTrackGenerator

const KIT := preload("res://assets/models/environment/neon_kit.glb")
const MovingHazard := preload("res://scripts/neon/neon_hazard.gd")
const CollapsePanel := preload("res://scripts/neon/neon_collapse.gd")
const TriggerHazard := preload("res://scripts/neon/neon_trigger_hazard.gd")
const SEGMENT_LENGTH := 12.0
const LANE_X := [-2.05, 0.0, 2.05]

signal phase_changed(phase: int)

var player: CharacterBody3D
var elapsed := 0.0
var active := false
var generated_count := 0
var last_template := -1
var _recovery_segments := 0
var _next_z := 6.0
var _segments: Array[Node3D] = []
var _mesh_cache: Dictionary = {}
var _templates: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _phase := -1
var _dark_material: StandardMaterial3D
var _cyan_material: StandardMaterial3D
var _danger_material: StandardMaterial3D


func _ready() -> void:
	_rng.seed = 7049
	_cache_kit_meshes()
	_build_templates()
	_make_fallback_materials()
	reset_track()


func set_run(active_run: bool) -> void:
	active = active_run


func reset_track() -> void:
	for segment in _segments:
		if is_instance_valid(segment): segment.queue_free()
	_segments.clear()
	_next_z = 6.0
	generated_count = 0
	last_template = -1
	_recovery_segments = 0
	elapsed = 0.0
	for i in 16:
		_spawn_next(i < 5)


func _process(_delta: float) -> void:
	if player == null:
		return
	while _next_z > player.position.z - 168.0:
		_spawn_next(false)
	while not _segments.is_empty() and _segments[0].position.z > player.position.z + 42.0:
		var old: Node3D = _segments.pop_front()
		old.queue_free()
	var next_phase := int(elapsed / 42.0) % 4
	if next_phase != _phase:
		_phase = next_phase
		phase_changed.emit(_phase)


func difficulty_tier() -> int:
	if elapsed < 20.0: return 0
	if elapsed < 45.0: return 1
	if elapsed < 90.0: return 2
	if elapsed < 150.0: return 3
	return 4


func current_speed() -> float:
	return lerpf(14.0, 28.0, clampf(elapsed / 165.0, 0.0, 1.0))


func active_segment_count() -> int:
	return _segments.size()


## Read-only runtime inspection used by browser acceptance tests to choose a
## visible, ordinary player input. It never changes the route or player state.
func nearest_full_height_hazard() -> Dictionary:
	if player == null:
		return {}
	var nearest := {}
	var nearest_distance: float = INF
	for segment in _segments:
		for child in segment.get_children():
			if not child is PhysicsBody3D:
				continue
			if child.name not in ["energy_wall", "compression_wall"]:
				continue
			var distance: float = player.global_position.z - child.global_position.z
			if distance > 1.5 and distance < nearest_distance:
				nearest_distance = distance
				var lane_index := 0
				var lane_error := INF
				for candidate in 3:
					var error := absf(child.global_position.x - LANE_X[candidate])
					if error < lane_error:
						lane_error = error
						lane_index = candidate
				nearest = {"kind": child.name, "lane": lane_index, "distance": snappedf(distance, .1)}
	return nearest


## Snapshot of visible upcoming collision objects for non-mutating browser QA.
func approaching_obstacles(max_distance: float = 42.0) -> Array[Dictionary]:
	if player == null:
		return []
	var result: Array[Dictionary] = []
	for segment in _segments:
		for child in segment.get_children():
			if not child is CollisionObject3D:
				continue
			var kind := str(child.get_meta("obstacle_kind", child.name))
			var lethal := bool(child.get_meta("lethal", false)) or kind == "GapDeath"
			if not lethal:
				continue
			var distance: float = player.global_position.z - child.global_position.z
			if distance <= 1.0 or distance > max_distance:
				continue
			var lane_index := 0
			var lane_error: float = INF
			for candidate in 3:
				var error := absf(child.global_position.x - LANE_X[candidate])
				if error < lane_error:
					lane_error = error
					lane_index = candidate
			result.append({"kind":kind,"lane":lane_index,"distance":snappedf(distance,.1)})
	result.sort_custom(func(a,b): return float(a.distance) < float(b.distance))
	return result


func _spawn_next(force_safe: bool) -> void:
	if _recovery_segments > 0:
		force_safe = true
		_recovery_segments -= 1
	var eligible: Array[int] = []
	var tier := difficulty_tier()
	for i in _templates.size():
		if int(_templates[i].rating) <= tier and i != last_template:
			eligible.append(i)
	var idx := 0 if force_safe else eligible[_rng.randi_range(0, eligible.size()-1)]
	last_template = idx
	var definition := _templates[idx]
	var obstacles: Array = definition.get("obstacles", [])
	var recovery_needed := 1 if not obstacles.is_empty() else 0
	if not (definition.get("gap_lanes", []) as Array).is_empty():
		recovery_needed = 2
	for obstacle: Dictionary in obstacles:
		if str(obstacle.get("kind", "")) in ["low_energy_beam", "overhead_frame", "high_sweeping_beam", "rotating_gate", "moving_lane_block", "cross_lane_laser", "digital_debris", "collapsing_panel", "launch_ramp"]:
			recovery_needed = 2
	if recovery_needed > 0:
		_recovery_segments = maxi(_recovery_segments, recovery_needed)
	var segment := Node3D.new()
	segment.name = "Segment_%05d_%s" % [generated_count, definition.name]
	segment.position.z = _next_z
	segment.set_meta("template_id", idx)
	add_child(segment)
	_segments.append(segment)
	_build_track(segment, definition)
	_build_obstacles(segment, definition)
	_build_scenery(segment)
	_next_z -= SEGMENT_LENGTH
	generated_count += 1


func _build_track(segment: Node3D, definition: Dictionary) -> void:
	var gap_lanes: Array = definition.get("gap_lanes", [])
	for lane in 3:
		if gap_lanes.has(lane):
			_add_gap_trigger(segment, lane)
			continue
		var floor := StaticBody3D.new()
		floor.name = "TrackLane_%d" % lane
		floor.collision_layer = 64
		floor.collision_mask = 1
		floor.position = Vector3(LANE_X[lane], 0.0, -SEGMENT_LENGTH*.5)
		var mesh := MeshInstance3D.new()
		mesh.mesh = _mesh_cache.get("track_panel")
		if mesh.mesh:
			mesh.scale = Vector3(.29, 1, 1)
		else:
			var fallback := BoxMesh.new(); fallback.size = Vector3(1.85,.18,SEGMENT_LENGTH); mesh.mesh=fallback; mesh.material_override=_dark_material
		floor.add_child(mesh)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new(); shape.size = Vector3(1.83,.22,SEGMENT_LENGTH)
		collision.shape = shape; collision.position.y = .02
		floor.add_child(collision)
		segment.add_child(floor)


func _build_obstacles(segment: Node3D, definition: Dictionary) -> void:
	for obstacle: Dictionary in definition.obstacles:
		_add_obstacle(segment, str(obstacle.kind), int(obstacle.lane), float(obstacle.get("z", -6.0)))


func _add_obstacle(parent: Node3D, kind: String, lane: int, z: float) -> void:
	if kind == "collapsing_panel":
		_add_collapsing_panel(parent, lane, z)
		return
	if kind == "gravity_strip":
		_add_gravity_strip(parent, lane, z)
		return
	if kind == "launch_ramp":
		_add_launch_ramp(parent, lane, z)
		return
	if kind == "cross_lane_laser":
		_add_cross_lane_laser(parent, lane, z)
		return
	var moving := kind in ["high_sweeping_beam", "moving_lane_block", "rotating_gate", "data_pylon", "alternating_barrier", "digital_debris"]
	var body: PhysicsBody3D
	if moving:
		body = AnimatableBody3D.new()
		body.set_script(MovingHazard)
	else:
		body = StaticBody3D.new()
	body.name = kind
	body.set_meta("obstacle_kind", kind)
	body.position = Vector3(LANE_X[lane], 0, z)
	body.collision_layer = 2
	body.collision_mask = 1
	body.set_meta("lethal", true)
	body.set_meta("death_kind", "overhead" if kind in ["high_sweeping_beam","overhead_frame"] else "frontal")
	var visual := MeshInstance3D.new(); visual.mesh = _mesh_cache.get(kind); visual.name = "FinalMesh"
	if kind == "cross_lane_laser":
		visual.position.y = -.22
	if visual.mesh == null:
		var fallback := PrismMesh.new(); fallback.size = Vector3(1.5,2,.5); visual.mesh=fallback; visual.material_override=_danger_material
	body.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	match kind:
		"energy_wall": shape.size=Vector3(2.15,2.45,.48); collision.position.y=1.25
		"low_energy_beam": shape.size=Vector3(2.2,.25,.5); collision.position.y=1.0
		"high_sweeping_beam": shape.size=Vector3(1.82,.24,.5); collision.position.y=1.47
		"data_pylon": shape.size=Vector3(1.15,2.5,.85); collision.position.y=1.25
		"rotating_gate": shape.size=Vector3(1.82,.22,.48); collision.position.y=1.5
		"pulse_mine": shape.size=Vector3(1.15,.42,1.0); collision.position.y=.28
		"moving_lane_block": shape.size=Vector3(1.4,1.2,.9); collision.position.y=.60
		"compression_wall": shape.size=Vector3(1.95,2.55,1.0); collision.position.y=1.3
		"alternating_barrier": shape.size=Vector3(2.35,.28,.5); collision.position.y=1.15
		"cross_lane_laser": shape.size=Vector3(6.0,.18,.45); collision.position.y=.40
		"digital_debris": shape.size=Vector3(1.7,1.8,.9); collision.position.y=.9
		"overhead_frame": shape.size=Vector3(2.25,.34,.55); collision.position.y=1.78
		_: shape.size=Vector3(1.5,1.5,.7); collision.position.y=.75
	collision.shape=shape; body.add_child(collision); parent.add_child(body)
	if body is NeonMovingHazard:
		var h := body as NeonMovingHazard
		h.motion_speed = 1.2 + difficulty_tier()*.25
		match kind:
			"high_sweeping_beam": h.motion_type="sweep"; h.amplitude=.6
			"moving_lane_block": h.motion_type="shift"; h.amplitude=1.85
			"rotating_gate": h.motion_type="rotate"; h.amplitude=0
			"data_pylon": h.motion_type="rise"; h.amplitude=1.4
			"alternating_barrier": h.motion_type="alternate"; h.amplitude=1.8
			"digital_debris": h.motion_type="sweep"; h.amplitude=.4


func _add_cross_lane_laser(parent: Node3D, lane: int, z: float) -> void:
	var area := Area3D.new()
	area.set_script(TriggerHazard)
	area.name = "cross_lane_laser"
	area.position = Vector3(LANE_X[lane], 0, z)
	area.collision_layer = 16
	area.collision_mask = 1
	area.set_meta("obstacle_kind", "cross_lane_laser")
	area.set_meta("lethal", true)
	var visual := MeshInstance3D.new()
	visual.name = "FinalMesh"
	visual.mesh = _mesh_cache.get("cross_lane_laser")
	visual.position.y = -.22
	area.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(6.0, .18, .45)
	collision.shape = shape
	collision.position.y = .40
	area.add_child(collision)
	parent.add_child(area)


func _add_collapsing_panel(parent: Node3D, lane: int, z: float) -> void:
	var body := AnimatableBody3D.new(); body.set_script(CollapsePanel); body.name="collapsing_panel"
	body.position=Vector3(LANE_X[lane],.05,z); body.collision_layer=64; body.collision_mask=1
	var visual:=MeshInstance3D.new(); visual.mesh=_mesh_cache.get("collapsing_panel"); body.add_child(visual)
	var cs:=CollisionShape3D.new(); var sh:=BoxShape3D.new(); sh.size=Vector3(1.8,.18,3.8); cs.shape=sh; body.add_child(cs); parent.add_child(body)
	_add_gap_trigger(parent,lane,z)


func _add_gravity_strip(parent: Node3D, lane: int, z: float) -> void:
	var area:=Area3D.new(); area.name="gravity_strip"; area.position=Vector3(LANE_X[lane],.1,z); area.collision_layer=16; area.collision_mask=1
	var mi:=MeshInstance3D.new(); mi.mesh=_mesh_cache.get("gravity_strip"); area.add_child(mi)
	var cs:=CollisionShape3D.new(); var sh:=BoxShape3D.new(); sh.size=Vector3(1.8,.3,3.5); cs.shape=sh; area.add_child(cs); parent.add_child(area)
	area.body_entered.connect(func(body):
		if body is NeonRunnerPlayer:
			body.velocity.y += 3.2
			var audio := get_node_or_null("/root/AudioManager")
			if audio: audio.play_sfx("energy_pulse")
	)


func _add_launch_ramp(parent: Node3D, lane: int, z: float) -> void:
	var area:=Area3D.new(); area.name="launch_ramp"; area.position=Vector3(LANE_X[lane],.12,z); area.collision_layer=16; area.collision_mask=1
	var mi:=MeshInstance3D.new(); mi.mesh=_mesh_cache.get("launch_ramp"); area.add_child(mi)
	# The trigger extends above the ramp so an already-airborne runner still
	# receives the launch impulse before entering the gap.
	var cs:=CollisionShape3D.new(); var sh:=BoxShape3D.new(); sh.size=Vector3(1.8,3.0,2.6); cs.shape=sh; cs.position.y=1.2; area.add_child(cs); parent.add_child(area)
	area.body_entered.connect(func(body):
		if body is NeonRunnerPlayer:
			body.velocity.y = maxf(body.velocity.y, 11.3)
			var audio := get_node_or_null("/root/AudioManager")
			if audio: audio.play_sfx("jump")
	)


func _add_gap_trigger(parent: Node3D, lane: int, z: float=-6.0) -> void:
	var area:=Area3D.new(); area.name="GapDeath"; area.position=Vector3(LANE_X[lane],-1.5,z); area.collision_layer=16; area.collision_mask=1
	var cs:=CollisionShape3D.new(); var sh:=BoxShape3D.new(); sh.size=Vector3(1.9,2.5,SEGMENT_LENGTH*.85); cs.shape=sh; area.add_child(cs); parent.add_child(area)
	area.body_entered.connect(func(body): if body is NeonRunnerPlayer: body.impact("gap"))


func _build_scenery(segment: Node3D) -> void:
	if generated_count % 2 == 0:
		var side := -1 if generated_count % 4 == 0 else 1
		var tower:=MeshInstance3D.new(); tower.mesh=_mesh_cache.get("city_tower"); tower.position=Vector3(side*(7.5+_rng.randf_range(0,5)),0,-6); tower.scale=Vector3.ONE*_rng.randf_range(.7,1.35); segment.add_child(tower)
	if generated_count % 7 == 0:
		var arch:=MeshInstance3D.new(); arch.mesh=_mesh_cache.get("reactor_arch"); arch.position.z=-6; segment.add_child(arch)


func _cache_kit_meshes() -> void:
	var source := KIT.instantiate()
	_collect_meshes(source)
	source.free()


func _collect_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		_mesh_cache[node.name] = node.mesh
	for child in node.get_children(): _collect_meshes(child)


func _make_fallback_materials() -> void:
	_dark_material=StandardMaterial3D.new(); _dark_material.albedo_color=Color("07101c"); _dark_material.metallic=.7; _dark_material.roughness=.24
	_cyan_material=StandardMaterial3D.new(); _cyan_material.albedo_color=Color("00d9d2"); _cyan_material.emission_enabled=true; _cyan_material.emission=Color("00d9d2"); _cyan_material.emission_energy_multiplier=3.0
	_danger_material=StandardMaterial3D.new(); _danger_material.albedo_color=Color("f20f42"); _danger_material.emission_enabled=true; _danger_material.emission=Color("f20f42"); _danger_material.emission_energy_multiplier=4.0


func _build_templates() -> void:
	_templates = [
		{"name":"recovery_grid","rating":0,"obstacles":[]},
		{"name":"wall_left","rating":0,"obstacles":[{"kind":"energy_wall","lane":0,"z":-7}]},
		{"name":"wall_center","rating":0,"obstacles":[{"kind":"energy_wall","lane":1,"z":-7}]},
		{"name":"wall_right","rating":0,"obstacles":[{"kind":"energy_wall","lane":2,"z":-7}]},
		{"name":"jump_left","rating":0,"obstacles":[{"kind":"low_energy_beam","lane":0,"z":-7}]},
		{"name":"jump_center","rating":0,"obstacles":[{"kind":"low_energy_beam","lane":1,"z":-7}]},
		{"name":"slide_right","rating":0,"obstacles":[{"kind":"overhead_frame","lane":2,"z":-7}]},
		{"name":"double_wall_left_safe","rating":1,"obstacles":[{"kind":"energy_wall","lane":1,"z":-7},{"kind":"energy_wall","lane":2,"z":-7}]},
		{"name":"double_wall_right_safe","rating":1,"obstacles":[{"kind":"energy_wall","lane":0,"z":-7},{"kind":"energy_wall","lane":1,"z":-7}]},
		{"name":"mine_pair","rating":1,"obstacles":[{"kind":"pulse_mine","lane":0,"z":-5},{"kind":"pulse_mine","lane":2,"z":-8}]},
		{"name":"pylon_shift","rating":1,"obstacles":[{"kind":"data_pylon","lane":0,"z":-7}]},
		{"name":"moving_block","rating":1,"obstacles":[{"kind":"moving_lane_block","lane":1,"z":-7}]},
		{"name":"jump_slide_split","rating":1,"obstacles":[{"kind":"low_energy_beam","lane":0,"z":-7},{"kind":"overhead_frame","lane":2,"z":-7}]},
		{"name":"compression_left","rating":1,"obstacles":[{"kind":"compression_wall","lane":0,"z":-7}]},
		{"name":"compression_right","rating":1,"obstacles":[{"kind":"compression_wall","lane":2,"z":-7}]},
		{"name":"rotating_gate_center","rating":2,"obstacles":[{"kind":"rotating_gate","lane":1,"z":-7}]},
		{"name":"sweeper_left","rating":2,"obstacles":[{"kind":"high_sweeping_beam","lane":0,"z":-7}]},
		{"name":"alternating_center","rating":2,"obstacles":[{"kind":"alternating_barrier","lane":1,"z":-7}]},
		{"name":"laser_cross","rating":2,"obstacles":[{"kind":"cross_lane_laser","lane":1,"z":-7}]},
		{"name":"debris_right","rating":2,"obstacles":[{"kind":"digital_debris","lane":2,"z":-7}]},
		{"name":"collapse_left","rating":2,"obstacles":[{"kind":"collapsing_panel","lane":0,"z":-6}]},
		{"name":"collapse_center","rating":2,"obstacles":[{"kind":"collapsing_panel","lane":1,"z":-6}]},
		{"name":"split_bridge","rating":2,"gap_lanes":[1],"obstacles":[]},
		{"name":"launch_gap","rating":2,"gap_lanes":[1],"obstacles":[{"kind":"energy_wall","lane":0,"z":-7},{"kind":"launch_ramp","lane":1,"z":-1},{"kind":"energy_wall","lane":2,"z":-7}]},
		{"name":"pylon_overhead","rating":2,"obstacles":[{"kind":"data_pylon","lane":0,"z":-5},{"kind":"overhead_frame","lane":2,"z":-8}]},
		{"name":"gravity_intro","rating":3,"obstacles":[{"kind":"gravity_strip","lane":1,"z":-6},{"kind":"low_energy_beam","lane":1,"z":-9}]},
		{"name":"null_gap_left","rating":3,"gap_lanes":[0],"obstacles":[{"kind":"energy_wall","lane":2,"z":-7}]},
		{"name":"null_gap_right","rating":3,"gap_lanes":[2],"obstacles":[{"kind":"energy_wall","lane":0,"z":-7}]},
		{"name":"triple_action","rating":3,"obstacles":[{"kind":"low_energy_beam","lane":0,"z":-7},{"kind":"overhead_frame","lane":1,"z":-7},{"kind":"pulse_mine","lane":2,"z":-7}]},
		{"name":"gate_and_mine","rating":3,"obstacles":[{"kind":"rotating_gate","lane":0,"z":-7},{"kind":"pulse_mine","lane":2,"z":-7}]},
		{"name":"sweeper_pylon","rating":3,"obstacles":[{"kind":"high_sweeping_beam","lane":1,"z":-5},{"kind":"data_pylon","lane":2,"z":-8}]},
		{"name":"precision_left","rating":4,"gap_lanes":[2],"obstacles":[{"kind":"moving_lane_block","lane":1,"z":-7}]},
		{"name":"precision_right","rating":4,"gap_lanes":[0],"obstacles":[{"kind":"alternating_barrier","lane":1,"z":-7}]},
		{"name":"reactor_gauntlet","rating":4,"obstacles":[{"kind":"rotating_gate","lane":0,"z":-5},{"kind":"overhead_frame","lane":2,"z":-8}]},
		{"name":"null_precision","rating":4,"gap_lanes":[1],"obstacles":[{"kind":"digital_debris","lane":0,"z":-7}]},
	]


func validate_templates(iterations: int, seed: int=7049) -> Dictionary:
	if _templates.is_empty(): _build_templates()
	var rng:=RandomNumberGenerator.new(); rng.seed=seed
	var failures:Array=[]; var last=-1
	for transition in iterations:
		var idx:=rng.randi_range(0,_templates.size()-1)
		if idx==last: idx=(idx+1)%_templates.size()
		var t:=_templates[idx]
		var hard_blocked:=[]
		for o in t.obstacles:
			if str(o.kind) in ["energy_wall","compression_wall","data_pylon"]: hard_blocked.append(int(o.lane))
		for lane in t.get("gap_lanes",[]):
			var has_launch := false
			for obstacle in t.obstacles:
				if str(obstacle.kind) == "launch_ramp" and int(obstacle.lane) == int(lane):
					has_launch = true
			if not has_launch:
				hard_blocked.append(int(lane))
		if hard_blocked.has(0) and hard_blocked.has(1) and hard_blocked.has(2): failures.append({"transition":transition,"seed":seed,"template":idx})
		last=idx
	return {"transitions":iterations,"failures":failures.size(),"templates":_templates.size(),"seed":seed,"failure_details":failures.slice(0,20)}
