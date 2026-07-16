## enemy_director.gd — AI director controlling enemy spawn pacing
extends Node

class_name EnemyDirector

signal enemy_spawned(enemy: Node3D, lane: int)
signal intensity_changed(new_intensity: float)

@export var base_spawn_rate: float = 0.3
@export var max_active_enemies: int = 8

var current_intensity: float = 0.0
var difficulty_curve: Curve = null
var procedural_mode: bool = true
var enemy_types: Array[String] = []
var enemy_scenes: Array[String] = []

var player: Node3D = null
var level_root: Node3D = null

const LANES: Array[int] = [-1, 0, 1]
const ENEMY_TYPE_DEFAULTS: Array[String] = [
	"lane_blocker", "aerial_drone", "shield_unit", "charging_unit",
	"turret", "pursuer", "heavy_elite", "fracture_construct",
]

var _spawn_timer: float = 0.0
var _active_enemies: Array[Node3D] = []


func _ready() -> void:
	if difficulty_curve == null:
		difficulty_curve = Curve.new()
		difficulty_curve.add_point(Vector2(0.0, 0.2))
		difficulty_curve.add_point(Vector2(0.5, 0.5))
		difficulty_curve.add_point(Vector2(1.0, 1.0))
	if enemy_types.is_empty():
		enemy_types = ENEMY_TYPE_DEFAULTS.duplicate()


func _process(delta: float) -> void:
	if GameState.current_state != GameState.State.GAMEPLAY or player == null:
		return
	if GameState.is_tutorial:
		return
	_update_intensity()
	_cleanup_inactive()
	_spawn_timer += delta
	var spawn_interval := 1.0 / maxf(base_spawn_rate * (0.5 + current_intensity), 0.05)
	if _spawn_timer >= spawn_interval:
		_spawn_timer = 0.0
		evaluate_spawn()


func evaluate_spawn() -> void:
	if _active_enemies.size() >= _get_enemy_cap():
		return
	var safe_lanes := get_safe_lanes()
	var spawn_lanes := LANES.duplicate()
	if safe_lanes.size() == 1:
		spawn_lanes.erase(safe_lanes[0])
	if spawn_lanes.is_empty():
		return
	var lane: int = spawn_lanes[randi() % spawn_lanes.size()]
	var spawn_z := player.position.z - 80.0
	spawn_enemy_procedural(lane, Vector3(float(lane) * 3.0, 0.0, spawn_z))


func spawn_enemy_procedural(lane: int, pos: Vector3) -> void:
	if _active_enemies.size() >= _get_enemy_cap():
		return
	var type_name: String = enemy_types[randi() % enemy_types.size()]
	var enemy := _create_procedural_enemy(type_name, lane)
	if enemy == null:
		return
	var parent: Node = level_root if level_root else self
	parent.add_child(enemy)
	enemy.position = pos
	if enemy.has_method("activate"):
		enemy.activate()
	if "lane" in enemy:
		enemy.lane = lane
	_active_enemies.append(enemy)
	enemy_spawned.emit(enemy, lane)


func spawn_enemy(type_index: int, lane: int, pos: Vector3) -> void:
	if procedural_mode or enemy_scenes.is_empty():
		spawn_enemy_procedural(lane, pos)
		return
	var scene_path: String = enemy_scenes[clampi(type_index, 0, enemy_scenes.size() - 1)]
	var parent: Node = level_root if level_root else self
	var enemy := ObjectPool.get_instance(scene_path, parent)
	if enemy == null:
		return
	enemy.position = pos
	if enemy.has_method("activate"):
		enemy.activate()
	if "lane" in enemy:
		enemy.lane = lane
	_active_enemies.append(enemy)
	enemy_spawned.emit(enemy, lane)


func get_safe_lanes() -> Array[int]:
	var occupied: Array[int] = []
	for enemy in _active_enemies:
		if is_instance_valid(enemy) and enemy.visible:
			var elane: int = _get_enemy_lane(enemy)
			if elane not in occupied:
				occupied.append(elane)
	var safe: Array[int] = []
	for l in LANES:
		if l not in occupied:
			safe.append(l)
	if safe.is_empty():
		safe.append(LANES[randi() % LANES.size()])
	return safe


func _create_procedural_enemy(type_name: String, lane: int) -> CharacterBody3D:
	var visual := EnemyRigBuilder.build(type_name)
	var enemy := CharacterBody3D.new()
	enemy.name = type_name
	enemy.add_to_group("active_enemies")
	enemy.collision_layer = 4
	enemy.collision_mask = 1
	enemy.set_script(load("res://scripts/enemies/enemy_runner.gd"))
	visual.position = Vector3(0, 0, 0)
	enemy.add_child(visual)

	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.5
	shape.height = 1.2
	col.shape = shape
	col.position = Vector3(0, 0.8, 0)
	enemy.add_child(col)

	enemy.set_meta("enemy_type", type_name)
	enemy.lane = lane
	enemy.defeated.connect(_on_enemy_defeated.bind(enemy))
	return enemy


func _on_enemy_defeated(enemy: Node3D) -> void:
	_active_enemies.erase(enemy)
	var gp := get_parent()
	while gp:
		if gp.has_method("on_enemy_defeated"):
			gp.on_enemy_defeated()
			break
		gp = gp.get_parent()
	enemy.queue_free()


func _update_intensity() -> void:
	var dist := GameState.distance_traveled
	var t := clampf(dist / 5000.0, 0.0, 1.0)
	current_intensity = difficulty_curve.sample(t) if difficulty_curve else t
	intensity_changed.emit(current_intensity)


func _get_enemy_cap() -> int:
	return mini(max_active_enemies, PerformanceManager.get_enemy_cap())


func _cleanup_inactive() -> void:
	var cleaned: Array[Node3D] = []
	for e in _active_enemies:
		if is_instance_valid(e) and e.visible:
			cleaned.append(e)
	_active_enemies = cleaned


func damage_all(amount: int) -> void:
	for enemy in _active_enemies.duplicate():
		if is_instance_valid(enemy) and enemy.has_method("take_damage"):
			enemy.take_damage(amount)


func stun_all(duration: float) -> void:
	for enemy in _active_enemies:
		if is_instance_valid(enemy):
			enemy.set_physics_process(false)
	await get_tree().create_timer(duration).timeout
	for enemy in _active_enemies:
		if is_instance_valid(enemy):
			enemy.set_physics_process(true)


func _get_enemy_lane(enemy: Node3D) -> int:
	if "lane" in enemy:
		return enemy.lane
	var x := enemy.position.x
	if x < -1.5:
		return -1
	elif x > 1.5:
		return 1
	return 0
