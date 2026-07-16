## Route segment factory — 25+ validated procedural rooftop segments.
extends RefCounted
class_name RouteSegmentFactory

const SEGMENT_LENGTH := 50.0
const LANE_WIDTH := 3.0

## Segment template ids (25+).
static var TEMPLATE_IDS: Array[String] = [
	"straight_clear", "straight_shards", "lane_choice_left", "lane_choice_right",
	"triple_barrier", "slide_tunnel", "jump_sequence", "shard_chain_center",
	"wall_run_left", "wall_run_right", "mixed_obstacles_1", "mixed_obstacles_2",
	"filament_gap", "precision_gate", "enemy_lane_0", "enemy_lane_1", "enemy_lane_2",
	"low_high_combo", "full_wall_gap_0", "full_wall_gap_1", "full_wall_gap_2",
	"chase_start", "freefall_start", "foundry_pipes", "null_fracture",
	"boss_approach", "tutorial_lanes", "tutorial_jump", "tutorial_slide",
	"endless_variety",
]

static func build_segment(template_id: String, district: int, length: float = SEGMENT_LENGTH) -> Node3D:
	# Resolve the endless alias before allocating a scene tree. Resolving it in
	# the match below used to abandon a fully allocated platform and its RIDs.
	if template_id == "endless_variety":
		var candidates := TEMPLATE_IDS.filter(func(id: String): return id != "endless_variety")
		return build_segment(candidates[randi() % candidates.size()], district, length)
	var root := Node3D.new()
	root.name = "Segment_" + template_id
	root.set_meta("template_id", template_id)
	root.set_meta("segment_length", length)

	var platform := SegmentBuilder.create_rooftop_platform(length, district)
	root.add_child(platform)

	# Side buildings for depth
	for i in range(2):
		var z := -float(i) * (length / 3.0) - 5.0
		root.add_child(SegmentBuilder.create_building_decoration(district, -1, z))
		root.add_child(SegmentBuilder.create_building_decoration(district, 1, z))

	match template_id:
		"straight_clear":
			pass
		"straight_shards":
			root.add_child(SegmentBuilder.create_shard_pickup(0, 1.2))
			root.add_child(_offset_z(SegmentBuilder.create_shard_pickup(-1, 1.0), -15.0))
			root.add_child(_offset_z(SegmentBuilder.create_shard_pickup(1, 1.0), -30.0))
		"lane_choice_left":
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_barrier(1), -20.0))
			root.add_child(_offset_z(SegmentBuilder.create_shard_pickup(-1, 1.0), -25.0))
		"lane_choice_right":
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_barrier(-1), -20.0))
			root.add_child(_offset_z(SegmentBuilder.create_shard_pickup(1, 1.0), -25.0))
		"triple_barrier":
			for lane in [-1, 0, 1]:
				root.add_child(_offset_z(SegmentBuilder.create_obstacle_barrier(lane, 1.2), -10.0 - lane * 8.0))
		"slide_tunnel":
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_barrier(0, 2.8), -18.0))
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_low(0), -35.0))
		"jump_sequence":
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_barrier(0, 1.8), -12.0))
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_barrier(-1, 1.5), -28.0))
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_barrier(1, 1.5), -40.0))
		"shard_chain_center":
			root.add_child(_offset_z(SegmentBuilder.create_shard_chain(0, 6, 4.0, 1.2), -8.0))
		"wall_run_left":
			root.add_child(SegmentBuilder.create_wall_run_zone(-1, 18.0, -5.0))
			root.add_child(_offset_z(SegmentBuilder.create_shard_pickup(0, 1.5), -30.0))
		"wall_run_right":
			root.add_child(SegmentBuilder.create_wall_run_zone(1, 18.0, -5.0))
			root.add_child(_offset_z(SegmentBuilder.create_shard_pickup(0, 1.5), -30.0))
		"mixed_obstacles_1":
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_low(-1), -10.0))
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_barrier(1, 1.6), -22.0))
			root.add_child(_offset_z(SegmentBuilder.create_shard_pickup(0, 1.0), -35.0))
		"mixed_obstacles_2":
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_full_wall(0), -15.0))
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_low(0), -32.0))
		"filament_gap":
			root.add_child(SegmentBuilder.create_filament_anchor(Vector3(0, 6.0, -25.0)))
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_barrier(0, 2.5), -8.0))
		"precision_gate":
			root.add_child(_make_precision_gate(-12.0))
			root.add_child(_offset_z(SegmentBuilder.create_shard_pickup(0, 1.5), -20.0))
		"enemy_lane_0", "enemy_lane_1", "enemy_lane_2":
			var lane := int(template_id.get_slice("_", 2))
			root.add_child(_offset_z(_make_enemy_marker(lane - 1), -22.0))
		"low_high_combo":
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_low(1), -10.0))
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_barrier(-1, 2.0), -25.0))
		"full_wall_gap_0":
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_full_wall(0), -18.0))
		"full_wall_gap_1":
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_full_wall(1), -18.0))
		"full_wall_gap_2":
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_full_wall(-1), -18.0))
		"chase_start":
			root.set_meta("cinematic", "chase")
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_barrier(0, 1.0), -5.0))
			root.add_child(_offset_z(SegmentBuilder.create_shard_chain(0, 4, 5.0, 1.5), -15.0))
		"freefall_start":
			root.set_meta("cinematic", "freefall")
			root.add_child(SegmentBuilder.create_filament_anchor(Vector3(0, 8.0, -20.0)))
		"foundry_pipes":
			for i in range(4):
				root.add_child(_offset_z(_make_pipe_obstacle(i % 3 - 1), -8.0 - i * 10.0))
		"null_fracture":
			root.set_meta("cinematic", "gravity_shift")
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_full_wall(0), -12.0))
			root.add_child(_offset_z(SegmentBuilder.create_shard_chain(0, 5, 3.5, 2.0), -25.0))
		"boss_approach":
			root.set_meta("boss_segment", true)
			root.add_child(_offset_z(SegmentBuilder.create_shard_pickup(0, 2.0), -10.0))
		"tutorial_lanes":
			root.add_child(_offset_z(SegmentBuilder.create_shard_pickup(-1, 1.0), -8.0))
			root.add_child(_offset_z(SegmentBuilder.create_shard_pickup(1, 1.0), -20.0))
		"tutorial_jump":
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_barrier(0, 1.4), -15.0))
		"tutorial_slide":
			root.add_child(_offset_z(SegmentBuilder.create_obstacle_barrier(0, 2.6), -15.0))
		"endless_variety":
			pass
		_:
			root.add_child(_offset_z(SegmentBuilder.create_shard_pickup(0, 1.0), -20.0))

	_connect_segment_signals(root)
	return root


static func get_template_for_mission(mission_index: int, segment_index: int, is_tutorial: bool) -> String:
	if is_tutorial:
		match segment_index:
			0: return "tutorial_lanes"
			1: return "tutorial_jump"
			2: return "tutorial_slide"
			3: return "filament_gap"
			_: return "straight_shards"

	# Guarantee that objective-specific traversal and encounters occur before
	# each mission's distance target. The former global rotation could place an
	# objective template beyond the finish line (m06 contained no wall runs).
	match mission_index:
		1:
			if segment_index in [3, 7, 11, 15, 19]: return "slide_tunnel"
		2:
			if segment_index % 3 == 2: return "enemy_lane_%d" % (segment_index % 3)
		3:
			if segment_index in [3, 8, 13]: return "filament_gap"
		6:
			if segment_index in [3, 7, 11]: return "wall_run_left" if segment_index != 7 else "wall_run_right"
		7, 8, 12, 13:
			if segment_index % 3 == 2: return "enemy_lane_%d" % (segment_index % 3)
		11:
			if segment_index in [3, 8, 13, 18, 23]: return "filament_gap"

	if segment_index == 0:
		return "straight_clear"

	var pool: Array[String] = []
	for tid in TEMPLATE_IDS:
		if tid.begins_with("tutorial"):
			continue
		if tid == "boss_approach":
			continue
		pool.append(tid)
	if pool.is_empty():
		return "straight_clear"
	return pool[(mission_index * 7 + segment_index) % pool.size()]


static func _offset_z(node: Node3D, z: float) -> Node3D:
	node.position.z = z
	return node


static func _make_precision_gate(z: float) -> Area3D:
	var area := Area3D.new()
	area.name = "PrecisionGate"
	area.position = Vector3(0, 1.5, z)
	area.collision_layer = 16
	area.collision_mask = 1
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(LANE_WIDTH * 2.5, 3.0, 1.0)
	col.shape = shape
	area.add_child(col)
	area.set_meta("gate_type", "precision")

	var mesh := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.2
	torus.outer_radius = 1.5
	mesh.mesh = torus
	mesh.rotation_degrees.x = 90.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.0, 0.83, 1.0, 0.6)
	mat.emission_enabled = true
	mat.emission = Color(0.0, 0.83, 1.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material_override = mat
	area.add_child(mesh)
	return area


static func _make_enemy_marker(lane: int) -> Marker3D:
	var m := Marker3D.new()
	m.name = "EnemySpawn"
	m.position = Vector3(float(lane) * LANE_WIDTH, 0.0, 0.0)
	m.set_meta("spawn_enemy", true)
	m.set_meta("lane", lane)
	return m


static func _make_pipe_obstacle(lane: int) -> Node3D:
	var root := Node3D.new()
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.6
	cyl.bottom_radius = 0.6
	cyl.height = 2.5
	mesh.mesh = cyl
	mesh.position = Vector3(float(lane) * LANE_WIDTH, 1.25, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.4, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.0) * 0.3
	mesh.material_override = mat
	root.add_child(mesh)

	var area := Area3D.new()
	area.position = mesh.position
	area.collision_layer = 2
	area.collision_mask = 1
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.7
	shape.height = 2.5
	col.shape = shape
	area.add_child(col)
	area.set_meta("obstacle_type", "pipe")
	area.set_meta("requires_jump", true)
	root.add_child(area)
	return root


static func _connect_segment_signals(root: Node3D) -> void:
	for child in root.get_children():
		_connect_areas_recursive(child)


static func _connect_areas_recursive(node: Node) -> void:
	if node is Area3D:
		var area := node as Area3D
		if not area.body_entered.is_connected(_on_area_body_entered):
			area.body_entered.connect(_on_area_body_entered.bind(area))
	for c in node.get_children():
		_connect_areas_recursive(c)


static func _on_area_body_entered(body: Node3D, area: Area3D) -> void:
	if not body.is_in_group("player"):
		return
	var gs := _game_state()
	var audio := _audio()
	if area.get_meta("pickup_type", "") == "shard":
		if gs:
			gs.add_shards(area.get_meta("value", 1))
			gs.add_score(50)
		if area.get_parent().name == "AetherShard":
			area.get_parent().queue_free()
		else:
			area.queue_free()
		if audio:
			audio.play_sfx("collect")
	elif area.get_meta("gate_type", "") == "precision":
		if gs:
			gs.add_flow(8.0)
			gs.add_score(200)
	elif area.has_meta("wall_run_side"):
		if body.has_method("start_wall_run"):
			body.start_wall_run(int(area.get_meta("wall_run_side", 0)))
	elif area.get_meta("obstacle_type", "") != "":
		if body.has_method("handle_obstacle_hit"):
			body.handle_obstacle_hit(area)


static func _game_state() -> Node:
	var tree := Engine.get_main_loop()
	if tree is SceneTree:
		return (tree as SceneTree).root.get_node_or_null("GameState")
	return null


static func _audio() -> Node:
	var tree := Engine.get_main_loop()
	if tree is SceneTree:
		return (tree as SceneTree).root.get_node_or_null("AudioManager")
	return null
