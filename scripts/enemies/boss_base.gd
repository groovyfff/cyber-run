## Boss base class and individual boss implementations
extends CharacterBody3D
class_name BossBase

signal phase_changed(phase: int)
signal boss_defeated()
signal health_changed(current: float, maximum: float)

enum BossPhase { INTRO, PHASE_1, PHASE_2, PHASE_3, DEFEATED }

@export var boss_name: String = "Boss"
@export var max_health: float = 300.0
@export var phase_2_threshold: float = 0.66
@export var phase_3_threshold: float = 0.33

var current_health: float = 300.0
var current_phase: BossPhase = BossPhase.INTRO
var is_active: bool = false
var is_invincible: bool = false
var attack_timer: float = 0.0
var attack_cooldown: float = 2.0
var player_ref: Node3D = null
var _boss_animator: BossAnimator


func _ready() -> void:
	current_health = max_health
	collision_layer = 4  # enemies
	collision_mask = 1   # player

func activate(player: Node3D) -> void:
	player_ref = player
	is_active = true
	current_phase = BossPhase.INTRO
	_play_intro()

func _play_intro() -> void:
	# Override in subclasses
	await get_tree().create_timer(2.0).timeout
	_enter_phase(BossPhase.PHASE_1)

func _enter_phase(phase: BossPhase) -> void:
	current_phase = phase
	is_invincible = true
	phase_changed.emit(phase)
	
	# Brief invincibility during transition
	await get_tree().create_timer(1.0).timeout
	is_invincible = false
	if _boss_animator:
		match phase:
			BossPhase.PHASE_1:
				_boss_animator.set_phase(1)
			BossPhase.PHASE_2:
				_boss_animator.set_phase(2)
			BossPhase.PHASE_3:
				_boss_animator.set_phase(3)
	
	match phase:
		BossPhase.PHASE_1:
			attack_cooldown = 2.5
		BossPhase.PHASE_2:
			attack_cooldown = 2.0
		BossPhase.PHASE_3:
			attack_cooldown = 1.5

func take_damage(amount: float) -> void:
	if is_invincible or not is_active:
		return
	
	current_health = max(0.0, current_health - amount)
	health_changed.emit(current_health, max_health)
	
	var ratio := current_health / max_health
	
	if current_health <= 0.0:
		_enter_phase(BossPhase.DEFEATED)
		_on_defeated()
	elif ratio <= phase_3_threshold and current_phase == BossPhase.PHASE_2:
		_enter_phase(BossPhase.PHASE_3)
	elif ratio <= phase_2_threshold and current_phase == BossPhase.PHASE_1:
		_enter_phase(BossPhase.PHASE_2)

func _on_defeated() -> void:
	is_active = false
	boss_defeated.emit()
	# Dissolve effect
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ZERO, 1.5)
	tween.tween_callback(queue_free)

func _physics_process(delta: float) -> void:
	if not is_active or current_phase == BossPhase.INTRO or current_phase == BossPhase.DEFEATED:
		return
	
	attack_timer += delta
	if attack_timer >= attack_cooldown:
		attack_timer = 0.0
		_execute_attack()

func _execute_attack() -> void:
	# Override in subclasses
	pass

func get_telegraph_duration() -> float:
	return 0.8

func get_safe_lanes() -> Array[int]:
	# Override: return lanes that are safe from current attack
	return [-1, 0, 1]
