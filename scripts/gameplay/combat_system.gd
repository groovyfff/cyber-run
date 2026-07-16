## combat_system.gd — Handles combat interactions
## Attach as child under the Systems node in the gameplay scene.
extends Node

class_name CombatSystem

# ---------------------------------------------------------------------------
# Signals
# ---------------------------------------------------------------------------
signal enemy_hit(enemy: Node, damage: int)
signal enemy_defeated(enemy: Node)
signal combo_updated(count: int)

# ---------------------------------------------------------------------------
# Properties
# ---------------------------------------------------------------------------
@export var attack_damage: int = 10
@export var attack_range: float = 3.0
@export var attack_cooldown: float = 0.3
var combo_multiplier: float = 1.0
var combo_count: int = 0

var _cooldown_timer: float = 0.0
var _combo_reset_timer: float = 0.0
const COMBO_RESET_TIME: float = 2.0

## Reference set at runtime by the gameplay scene.
var player: Node3D = null
var flow_system: FlowSystem = null
var enemy_director: EnemyDirector = null


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	if GameState.current_state != GameState.State.GAMEPLAY:
		return

	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta

	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0:
			_reset_combo()


# ---------------------------------------------------------------------------
# Strike Types
# ---------------------------------------------------------------------------
func quick_strike(target: Node3D) -> void:
	if not _can_attack(target):
		return
	var dmg := _calculate_damage(1.0)
	_apply_damage(target, dmg)
	_advance_combo()
	if flow_system:
		flow_system.add_flow(3.0, "quick_strike")


func charged_strike(target: Node3D) -> void:
	if not _can_attack(target):
		return
	var dmg := _calculate_damage(2.0)
	_apply_damage(target, dmg)
	_advance_combo()
	if flow_system:
		flow_system.add_flow(6.0, "charged_strike")


func air_strike(target: Node3D) -> void:
	if not _can_attack(target):
		return
	var dmg := _calculate_damage(1.5)
	_apply_damage(target, dmg)
	_advance_combo()
	if flow_system:
		flow_system.add_flow(5.0, "air_strike")


func dodge_counter(target: Node3D) -> void:
	if not _can_attack(target):
		return
	var dmg := _calculate_damage(2.5)
	_apply_damage(target, dmg)
	_advance_combo()
	if flow_system:
		flow_system.add_flow(8.0, "dodge_counter")


func filament_pull(target: Node3D) -> void:
	if not _can_attack(target):
		return
	var dmg := _calculate_damage(1.2)
	_apply_damage(target, dmg)
	_advance_combo()
	if flow_system:
		flow_system.add_flow(4.0, "filament_pull")


func finisher(target: Node3D) -> void:
	if target == null:
		return
	var dmg := _calculate_damage(5.0)
	_apply_damage(target, dmg)
	combo_count = 0
	combo_multiplier = 1.0
	if flow_system:
		flow_system.add_flow(15.0, "finisher")


# ---------------------------------------------------------------------------
# Internal
# ---------------------------------------------------------------------------
func _can_attack(target: Node3D) -> bool:
	if target == null or _cooldown_timer > 0.0:
		return false
	if player != null:
		var dist := player.global_position.distance_to(target.global_position)
		if dist > attack_range:
			return false
	return true


func _calculate_damage(type_multiplier: float) -> int:
	return int(float(attack_damage) * type_multiplier * combo_multiplier)


func _apply_damage(target: Node3D, damage: int) -> void:
	_cooldown_timer = attack_cooldown
	enemy_hit.emit(target, damage)

	if target.has_method("take_damage"):
		target.take_damage(damage)
		if target.has_method("is_defeated") and target.is_defeated():
			enemy_defeated.emit(target)
			GameState.add_score(100 * int(combo_multiplier))


func _advance_combo() -> void:
	combo_count += 1
	combo_multiplier = minf(1.0 + float(combo_count) * 0.15, 4.0)
	_combo_reset_timer = COMBO_RESET_TIME
	combo_updated.emit(combo_count)

	if player and player.has_method("set"):
		player.combo_count = combo_count


func _reset_combo() -> void:
	combo_count = 0
	combo_multiplier = 1.0
	combo_updated.emit(combo_count)


func perform_attack() -> void:
	var target := _find_nearest_enemy()
	if target:
		if player and player.has_method("get") and player.current_state == player.PlayerState.FALL:
			air_strike(target)
		else:
			quick_strike(target)
		AudioManager.play_sfx("attack")
	else:
		AudioManager.play_sfx("attack_miss")


func perform_finisher() -> bool:
	var target := _find_nearest_enemy()
	if target == null:
		AudioManager.play_sfx("attack_miss")
		return false
	finisher(target)
	AudioManager.play_sfx("heavy_attack")
	return true


func _find_nearest_enemy() -> Node3D:
	if enemy_director == null or player == null:
		return null
	var nearest: Node3D = null
	var best_dist := attack_range
	for enemy in enemy_director._active_enemies:
		if not is_instance_valid(enemy) or not enemy.visible:
			continue
		var d := player.global_position.distance_to(enemy.global_position)
		if d < best_dist:
			best_dist = d
			nearest = enemy
	return nearest
