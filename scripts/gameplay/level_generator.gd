## level_generator.gd — Procedural level segment spawner
extends Node

class_name LevelGenerator

signal segment_spawned(segment: Node3D)
signal segment_despawned(segment: Node3D)

@export var segment_scenes: Array[String] = []
@export var segment_length: float = 50.0
@export var visible_segments: int = 5
@export var spawn_distance: float = 200.0
@export var despawn_distance: float = -50.0

var active_segments: Array[Node3D] = []
var current_district: int = 0
var segment_factory_mode: bool = true

var _next_spawn_z: float = 0.0
var _segment_index: int = 0
var level_root: Node3D = null
var player: Node3D = null


func _ready() -> void:
	call_deferred("_bootstrap_segments")


func _bootstrap_segments() -> void:
	for i in range(visible_segments):
		spawn_segment()


func _process(_delta: float) -> void:
	if player == null or GameState.current_state != GameState.State.GAMEPLAY:
		return
	while _next_spawn_z > player.position.z - spawn_distance:
		spawn_segment()
	despawn_old_segments()


func spawn_segment() -> void:
	var parent: Node = level_root if level_root else self
	var segment: Node3D = null

	if segment_factory_mode:
		var template_id: String = RouteSegmentFactory.get_template_for_mission(
			GameState.current_mission,
			_segment_index,
			GameState.is_tutorial
		)
		segment = RouteSegmentFactory.build_segment(template_id, current_district, segment_length)
		parent.add_child(segment)
	elif not segment_scenes.is_empty():
		var scene_path := segment_scenes[randi() % segment_scenes.size()]
		segment = ObjectPool.get_instance(scene_path, parent)
	else:
		segment = _create_fallback_segment()
		parent.add_child(segment)

	if segment == null:
		return

	segment.position = Vector3(0.0, 0.0, _next_spawn_z)
	_next_spawn_z -= segment_length
	_segment_index += 1
	active_segments.append(segment)
	segment_spawned.emit(segment)
	_spawn_segment_enemies(segment)


func despawn_old_segments() -> void:
	if player == null:
		return
	var to_remove: Array[Node3D] = []
	for seg in active_segments:
		if seg.position.z > player.position.z + absf(despawn_distance):
			to_remove.append(seg)
	for seg in to_remove:
		active_segments.erase(seg)
		segment_despawned.emit(seg)
		seg.queue_free()


func get_next_segment() -> String:
	if segment_scenes.is_empty():
		return ""
	return segment_scenes[randi() % segment_scenes.size()]


func _spawn_segment_enemies(segment: Node3D) -> void:
	for child in segment.get_children():
		_find_enemy_markers(child)


func _find_enemy_markers(node: Node) -> void:
	if node is Marker3D and node.get_meta("spawn_enemy", false):
		var lane: int = node.get_meta("lane", 0)
		var gp := get_parent()
		while gp and not gp.has_method("on_enemy_defeated"):
			gp = gp.get_parent()
		# Spawn via enemy director at world position
		var enemy_dir := get_node_or_null("../EnemyDirector") as EnemyDirector
		if enemy_dir:
			var world_pos: Vector3 = node.global_position
			enemy_dir.spawn_enemy_procedural(lane, world_pos)
	for c in node.get_children():
		_find_enemy_markers(c)


func _create_fallback_segment() -> Node3D:
	return RouteSegmentFactory.build_segment("straight_clear", current_district, segment_length)
