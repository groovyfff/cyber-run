## enemy_base.gd — Base enemy script for CharacterBody3D
## Provides health, damage, activation/deactivation, and defeat dissolve.
extends CharacterBody3D

class_name EnemyBase

# ---------------------------------------------------------------------------
# Signals
# ---------------------------------------------------------------------------
signal defeated(enemy: EnemyBase)

# ---------------------------------------------------------------------------
# Enums
# ---------------------------------------------------------------------------
enum EnemyType {
	SENTINEL,
	DRONE,
	HEAVY,
	SNIPER,
	BOSS,
}

# ---------------------------------------------------------------------------
# Properties
# ---------------------------------------------------------------------------
@export var max_health: int = 30
var health: int = 30
@export var damage: int = 10
@export var enemy_type: EnemyType = EnemyType.SENTINEL
@export var speed: float = 5.0
var lane: int = 0
var is_active: bool = false

## Internal
var _dissolve_tween: Tween = null


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------
func _ready() -> void:
	health = max_health


func _physics_process(delta: float) -> void:
	if not is_active:
		return
	# Move toward the player (positive Z since player runs in -Z)
	velocity.z = speed
	move_and_slide()


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------
func take_damage(amount: int) -> void:
	if not is_active:
		return
	health -= amount
	# Flash feedback
	_flash_hit()
	if health <= 0:
		defeat()


func is_defeated() -> bool:
	return health <= 0


func defeat() -> void:
	is_active = false
	health = 0
	defeated.emit(self)
	_play_dissolve()


func activate() -> void:
	is_active = true
	health = max_health
	visible = true
	scale = Vector3.ONE
	modulate_reset()


func deactivate() -> void:
	is_active = false
	visible = false
	if _dissolve_tween and _dissolve_tween.is_running():
		_dissolve_tween.kill()


func get_attack_pattern() -> Dictionary:
	## Override in subclasses for specific attack patterns.
	match enemy_type:
		EnemyType.SENTINEL:
			return { "type": "melee", "range": 2.0, "cooldown": 1.0 }
		EnemyType.DRONE:
			return { "type": "ranged", "range": 8.0, "cooldown": 2.0 }
		EnemyType.HEAVY:
			return { "type": "charge", "range": 3.0, "cooldown": 3.0 }
		EnemyType.SNIPER:
			return { "type": "ranged", "range": 15.0, "cooldown": 4.0 }
		EnemyType.BOSS:
			return { "type": "multi", "range": 5.0, "cooldown": 1.5 }
	return { "type": "melee", "range": 2.0, "cooldown": 1.0 }


func get_damage() -> int:
	return damage


# ---------------------------------------------------------------------------
# Visual Effects
# ---------------------------------------------------------------------------
func _play_dissolve() -> void:
	if _dissolve_tween and _dissolve_tween.is_running():
		_dissolve_tween.kill()

	_dissolve_tween = create_tween()
	_dissolve_tween.set_parallel(true)
	_dissolve_tween.tween_property(self, "scale", Vector3(0.1, 0.1, 0.1), 0.4).set_ease(Tween.EASE_IN)

	# Modulate alpha on all MeshInstance3D children
	for child: Node in get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if mi.material_override and mi.material_override is StandardMaterial3D:
				var mat := mi.material_override as StandardMaterial3D
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				_dissolve_tween.tween_property(mat, "albedo_color:a", 0.0, 0.4)

	_dissolve_tween.set_parallel(false)
	_dissolve_tween.tween_callback(_on_dissolve_finished)


func _on_dissolve_finished() -> void:
	ObjectPool.return_instance(self)


func _flash_hit() -> void:
	# Brief white flash on meshes
	for child: Node in get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if mi.material_override and mi.material_override is StandardMaterial3D:
				var mat := mi.material_override as StandardMaterial3D
				var original_color := mat.albedo_color
				mat.albedo_color = Color.WHITE
				var tw := create_tween()
				tw.tween_property(mat, "albedo_color", original_color, 0.15)


func modulate_reset() -> void:
	for child: Node in get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if mi.material_override and mi.material_override is StandardMaterial3D:
				var mat := mi.material_override as StandardMaterial3D
				mat.albedo_color.a = 1.0
				mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
