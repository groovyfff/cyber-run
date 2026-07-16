## player_controller.gd — Main player CharacterBody3D controller
## Full movement state machine for the 3D action runner.
## Attach to a CharacterBody3D node.
extends CharacterBody3D

# ---------------------------------------------------------------------------
# Enums
# ---------------------------------------------------------------------------
enum PlayerState {
	SPAWN,
	GROUND_RUN,
	LANE_TRANSITION,
	JUMP_ANTICIPATION,
	JUMP_RISE,
	JUMP_APEX,
	FALL,
	LANDING,
	HARD_LANDING,
	SLIDE,
	VAULT,
	WALL_RUN_LEFT,
	WALL_RUN_RIGHT,
	WALL_JUMP,
	FILAMENT_PULL,
	FILAMENT_SWING,
	ZIP_TRAVERSAL,
	AIR_DASH,
	PERFECT_DODGE,
	HIT_REACTION,
	STUMBLE_RECOVERY,
	ATTACK,
	FINISHER,
	VICTORY,
	DEFEAT,
}

# ---------------------------------------------------------------------------
# Signals
# ---------------------------------------------------------------------------
signal state_changed(old_state: PlayerState, new_state: PlayerState)
signal lane_changed(new_lane: int)
signal player_hit(damage: int)
signal player_defeated()
signal health_changed(current: int, maximum: int)
signal ability_activated(character_id: String)

# ---------------------------------------------------------------------------
# Lane Properties
# ---------------------------------------------------------------------------
@export var lane_width: float = 3.0
var current_lane: int = 0       # -1, 0, 1
var target_lane: int = 0
var _lane_lerp_t: float = 1.0
const LANE_LERP_SPEED: float = 12.0

# ---------------------------------------------------------------------------
# Movement
# ---------------------------------------------------------------------------
var move_speed: float = 15.0
var speed_multiplier: float = 1.0
@export var jump_force: float = 12.0
@export var gravity: float = 25.0
@export var slide_duration: float = 0.6
@export var wall_run_duration: float = 1.0
@export var dodge_window: float = 0.2

# ---------------------------------------------------------------------------
# Combat / Invincibility
# ---------------------------------------------------------------------------
var is_invincible: bool = false
var combo_count: int = 0
var max_health: int = 5
var current_health: int = 5
var _defeat_emitted: bool = false

# ---------------------------------------------------------------------------
# State Machine
# ---------------------------------------------------------------------------
var current_state: PlayerState = PlayerState.SPAWN
var _state_timer: float = 0.0
var _spawn_timer: float = 1.0

# ---------------------------------------------------------------------------
# Internal
# ---------------------------------------------------------------------------
var _previous_x: float = 0.0
var _apex_reached: bool = false
var _animator: CharacterAnimator
var _lane_dir: int = 0
var _hitstop_remaining: float = 0.0
var _vfx_root: Node3D
var _health_recovery_time := 0.0
var _ability_cooldown := 0.0


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------
var _stand_shape: CapsuleShape3D
var _slide_shape: CapsuleShape3D
var _collision_shape: CollisionShape3D


func _ready() -> void:
	move_speed = GameState.base_speed
	floor_snap_length = 0.45
	floor_stop_on_slope = true
	safe_margin = 0.04
	current_health = max_health
	_previous_x = position.x
	_collision_shape = $CollisionShape3D
	_stand_shape = CapsuleShape3D.new()
	_stand_shape.radius = 0.4
	_stand_shape.height = 1.6
	_slide_shape = CapsuleShape3D.new()
	_slide_shape.radius = 0.35
	_slide_shape.height = 0.8
	if _collision_shape:
		_collision_shape.shape = _stand_shape
	_vfx_root = get_node_or_null("PlayerMesh")
	enter_state(PlayerState.SPAWN)


func set_animator(animator: CharacterAnimator) -> void:
	_animator = animator
	state_changed.connect(_on_state_for_animation)


func _on_state_for_animation(_old: PlayerState, new_state: PlayerState) -> void:
	if _animator == null:
		return
	_animator.set_run_speed(move_speed)
	_animator.set_flow_tier(int(GameState.flow_tier))
	match new_state:
		PlayerState.SPAWN:
			_animator.set_anim_state("intro", 0.05)
		PlayerState.GROUND_RUN:
			_animator.set_anim_state("run_fast" if GameState.flow_tier >= GameState.FlowTier.OVERDRIVE else "run")
		PlayerState.LANE_TRANSITION:
			if _lane_dir < 0:
				_animator.set_anim_state("lane_l")
			elif _lane_dir > 0:
				_animator.set_anim_state("lane_r")
			else:
				_animator.set_anim_state("run")
		PlayerState.JUMP_ANTICIPATION:
			_animator.set_anim_state("jump_anticipate")
		PlayerState.JUMP_RISE, PlayerState.JUMP_APEX:
			_animator.set_anim_state("jump_rise")
		PlayerState.FALL:
			_animator.set_anim_state("fall")
		PlayerState.LANDING:
			_animator.set_anim_state("land_soft")
			_spawn_landing_vfx(false)
		PlayerState.HARD_LANDING:
			_animator.set_anim_state("land_hard")
			_spawn_landing_vfx(true)
		PlayerState.SLIDE:
			_animator.set_anim_state("slide")
		PlayerState.WALL_RUN_LEFT:
			_animator.set_anim_state("wall_run_l")
		PlayerState.WALL_RUN_RIGHT:
			_animator.set_anim_state("wall_run_r")
		PlayerState.WALL_JUMP:
			_animator.set_anim_state("wall_jump")
		PlayerState.PERFECT_DODGE:
			_animator.set_anim_state("perfect_dodge")
			_spawn_dodge_vfx()
		PlayerState.ATTACK:
			if _is_airborne():
				_animator.play_overlay("attack_air")
			else:
				_animator.play_overlay("attack")
			_trigger_hitstop(0.04)
		PlayerState.FILAMENT_PULL:
			_animator.set_anim_state("filament_pull")
			_spawn_filament_vfx()
		PlayerState.FILAMENT_SWING, PlayerState.ZIP_TRAVERSAL:
			_animator.set_anim_state("filament_swing")
		PlayerState.VAULT:
			_animator.set_anim_state("vault")
		PlayerState.FINISHER:
			_animator.set_anim_state("finisher")
		PlayerState.HIT_REACTION:
			_animator.set_anim_state("hit")
		PlayerState.STUMBLE_RECOVERY:
			_animator.set_anim_state("stumble")
		PlayerState.VICTORY:
			_animator.set_anim_state("victory")
		PlayerState.DEFEAT:
			_animator.set_anim_state("defeat")


func _physics_process(delta: float) -> void:
	if GameState.current_state != GameState.State.GAMEPLAY:
		return

	var step := delta
	if _hitstop_remaining > 0.0:
		_hitstop_remaining -= delta
		step *= 0.15

	move_speed = GameState.current_speed * speed_multiplier
	_state_timer += step
	_ability_cooldown = maxf(0.0, _ability_cooldown - step)
	if current_health < max_health and current_health > 0:
		_health_recovery_time += step
		if _health_recovery_time >= 12.0:
			_health_recovery_time = 0.0
			current_health += 1
			health_changed.emit(current_health, max_health)

	# --- Input Handling ---
	_handle_input()

	# --- State-specific logic ---
	match current_state:
		PlayerState.SPAWN:
			_process_spawn(delta)
		PlayerState.GROUND_RUN:
			_process_ground_run(delta)
		PlayerState.LANE_TRANSITION:
			_process_lane_transition(delta)
		PlayerState.JUMP_ANTICIPATION:
			_process_jump_anticipation(delta)
		PlayerState.JUMP_RISE:
			_process_jump_rise(delta)
		PlayerState.JUMP_APEX:
			_process_jump_apex(delta)
		PlayerState.FALL:
			_process_fall(delta)
		PlayerState.LANDING:
			_process_landing(delta)
		PlayerState.HARD_LANDING:
			_process_hard_landing(delta)
		PlayerState.SLIDE:
			_process_slide(delta)
		PlayerState.ATTACK:
			_process_attack(delta)
		PlayerState.AIR_DASH:
			_process_air_dash(delta)
		PlayerState.PERFECT_DODGE:
			_process_perfect_dodge(delta)
		PlayerState.WALL_RUN_LEFT, PlayerState.WALL_RUN_RIGHT:
			_process_wall_run(delta)
		PlayerState.HIT_REACTION:
			_process_hit_reaction(delta)
		PlayerState.STUMBLE_RECOVERY:
			_process_stumble_recovery(delta)
		PlayerState.FILAMENT_PULL:
			_process_filament_pull(delta)
		PlayerState.FILAMENT_SWING, PlayerState.ZIP_TRAVERSAL:
			_process_filament_swing(delta)
		PlayerState.WALL_JUMP:
			_process_wall_jump(delta)
		PlayerState.VAULT:
			_process_vault(delta)
		PlayerState.FINISHER:
			_process_finisher(delta)
		PlayerState.VICTORY, PlayerState.DEFEAT:
			velocity = Vector3.ZERO

	_update_lane_position(step)

	if current_state != PlayerState.VICTORY and current_state != PlayerState.DEFEAT:
		velocity.z = -move_speed

	move_and_slide()
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var collider := collision.get_collider() as Node3D
		if collider and collider.has_method("get_damage"):
			handle_collision(collider)
	GameState.distance_traveled += move_speed * step
	if position.y < -8.0 and not _defeat_emitted:
		_defeat_emitted = true
		enter_state(PlayerState.DEFEAT)
		player_defeated.emit()


# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------
func _handle_input() -> void:
	# Lane changes use the same buffer as touch swipes so each input maps to one
	# deterministic lane step and queued swipes survive short action states.
	if InputManager.consume_buffered("move_left"):
		change_lane(-1)
	if InputManager.consume_buffered("move_right"):
		change_lane(1)

	# Buffered actions
	if InputManager.consume_buffered("jump"):
		start_jump()
	if InputManager.consume_buffered("slide"):
		start_slide()
	if InputManager.consume_buffered("attack"):
		start_attack()
	if InputManager.consume_buffered("filament"):
		start_filament()
	if InputManager.consume_buffered("dodge"):
		start_dodge()
	if InputManager.consume_buffered("ability"):
		start_ability()


# ---------------------------------------------------------------------------
# Lane System
# ---------------------------------------------------------------------------
func change_lane(dir: int) -> void:
	var new_lane := clampi(target_lane + dir, -1, 1)
	if new_lane == target_lane:
		_lane_dir = 0
		return
	target_lane = new_lane
	_lane_dir = dir
	_lane_lerp_t = 0.0
	if current_state in [PlayerState.GROUND_RUN, PlayerState.LANE_TRANSITION]:
		enter_state(PlayerState.LANE_TRANSITION)
	lane_changed.emit(target_lane)


func _update_lane_position(delta: float) -> void:
	var target_x := float(target_lane) * lane_width
	var speed := LANE_LERP_SPEED * (1.2 if GameState.flow_tier >= GameState.FlowTier.CHARGED else 1.0)
	var blend := 1.0 - exp(-speed * delta)
	position.x = lerpf(position.x, target_x, blend)
	if absf(position.x - target_x) < 0.05:
		_lane_lerp_t = 1.0
		current_lane = target_lane
		_lane_dir = 0
	elif _lane_lerp_t < 1.0:
		_lane_lerp_t = minf(_lane_lerp_t + delta * speed, 1.0)


# ---------------------------------------------------------------------------
# Actions
# ---------------------------------------------------------------------------
func start_jump() -> void:
	var can_jump := (
		current_state == PlayerState.GROUND_RUN
		or current_state == PlayerState.LANE_TRANSITION
		or current_state == PlayerState.SLIDE
		or InputManager.is_coyote_active
	)
	if not can_jump:
		# Allow wall jump from wall run
		if current_state == PlayerState.WALL_RUN_LEFT or current_state == PlayerState.WALL_RUN_RIGHT:
			enter_state(PlayerState.WALL_JUMP)
			velocity.y = jump_force * 0.9
			return
		return

	enter_state(PlayerState.JUMP_ANTICIPATION)


func start_slide() -> void:
	if current_state == PlayerState.GROUND_RUN or current_state == PlayerState.LANE_TRANSITION:
		enter_state(PlayerState.SLIDE)
	elif _is_airborne():
		# Air slide → fast fall
		velocity.y = -jump_force * 1.5
		enter_state(PlayerState.FALL)


func start_attack() -> void:
	if current_state == PlayerState.DEFEAT or current_state == PlayerState.VICTORY:
		return
	enter_state(PlayerState.FINISHER if combo_count >= 5 else PlayerState.ATTACK)


func start_filament() -> void:
	if current_state == PlayerState.DEFEAT or current_state == PlayerState.VICTORY:
		return
	enter_state(PlayerState.FILAMENT_PULL)


func start_wall_run(side: int) -> void:
	if side == 0 or current_state in [PlayerState.DEFEAT, PlayerState.VICTORY]:
		return
	target_lane = -1 if side < 0 else 1
	current_lane = target_lane
	position.x = float(target_lane) * lane_width
	velocity.y = 1.5
	enter_state(PlayerState.WALL_RUN_LEFT if side < 0 else PlayerState.WALL_RUN_RIGHT)


func start_dodge() -> void:
	if current_state == PlayerState.DEFEAT or current_state == PlayerState.VICTORY:
		return
	enter_state(PlayerState.PERFECT_DODGE)
	is_invincible = true


func start_ability() -> void:
	if _ability_cooldown > 0.0 or current_state in [PlayerState.DEFEAT, PlayerState.VICTORY]:
		return
	var cooldowns := {
		"kestrel_9": 12.0, "ember_relay": 15.0, "halcyon": 18.0,
		"pulse_warden": 20.0, "drift_echo": 16.0, "vector_crown": 25.0,
	}
	var levels: Dictionary = SaveManager.get_value("character_levels", {})
	var ability_level := int(levels.get("%s_ability" % GameState.current_character, 0))
	_ability_cooldown = float(cooldowns.get(GameState.current_character, 15.0)) * (1.0 - ability_level * 0.035)
	ability_activated.emit(GameState.current_character)


# ---------------------------------------------------------------------------
# Collision / Hit
# ---------------------------------------------------------------------------
func handle_collision(body: Node3D) -> void:
	if is_invincible:
		return
	if body.has_method("get_damage"):
		apply_hit(body.get_damage())


func apply_hit(damage: int) -> void:
	if is_invincible:
		return
	combo_count = 0
	current_health -= 1
	_health_recovery_time = 0.0
	health_changed.emit(current_health, max_health)
	player_hit.emit(damage)
	GameState.reduce_flow(15.0)
	if current_health <= 0:
		if not _defeat_emitted:
			_defeat_emitted = true
			enter_state(PlayerState.DEFEAT)
			player_defeated.emit()
		return
	enter_state(PlayerState.HIT_REACTION)


# ---------------------------------------------------------------------------
# State Machine
# ---------------------------------------------------------------------------
func enter_state(new_state: PlayerState) -> void:
	if new_state == current_state:
		return
	var old := current_state
	exit_state(old)
	current_state = new_state
	_state_timer = 0.0

	match new_state:
		PlayerState.JUMP_ANTICIPATION:
			_apex_reached = false
			AudioManager.play_sfx("jump")
		PlayerState.SLIDE:
			if _collision_shape and _slide_shape:
				_collision_shape.shape = _slide_shape
				_collision_shape.position = Vector3(0, 0.5, 0)
		PlayerState.PERFECT_DODGE:
			is_invincible = true
		PlayerState.HIT_REACTION:
			is_invincible = true
		PlayerState.GROUND_RUN:
			is_invincible = false
			_apex_reached = false
		PlayerState.LANDING:
			is_invincible = false

	state_changed.emit(old, new_state)


func exit_state(old_state: PlayerState) -> void:
	match old_state:
		PlayerState.SLIDE:
			if _collision_shape and _stand_shape:
				_collision_shape.shape = _stand_shape
				_collision_shape.position = Vector3(0, 0.9, 0)
		PlayerState.PERFECT_DODGE:
			is_invincible = false
		PlayerState.GROUND_RUN:
			if not is_on_floor():
				InputManager.start_coyote()


# ---------------------------------------------------------------------------
# State Processors
# ---------------------------------------------------------------------------
func _process_spawn(delta: float) -> void:
	velocity = Vector3.ZERO
	if _state_timer >= _spawn_timer:
		enter_state(PlayerState.GROUND_RUN)


func _process_ground_run(_delta: float) -> void:
	velocity.y = 0.0
	if not is_on_floor():
		enter_state(PlayerState.FALL)


func _process_lane_transition(delta: float) -> void:
	velocity.y = 0.0 if is_on_floor() else velocity.y - gravity * delta
	if absf(position.x - float(target_lane) * lane_width) < 0.05:
		if is_on_floor():
			enter_state(PlayerState.GROUND_RUN)


func _process_jump_anticipation(_delta: float) -> void:
	# Brief squat frame then launch
	if _state_timer >= 0.05:
		velocity.y = jump_force
		enter_state(PlayerState.JUMP_RISE)


func _process_jump_rise(delta: float) -> void:
	velocity.y -= gravity * delta
	if velocity.y <= 2.0:
		enter_state(PlayerState.JUMP_APEX)


func _process_jump_apex(delta: float) -> void:
	velocity.y -= gravity * delta * 0.6  # Floatier apex
	if velocity.y <= 0.0:
		enter_state(PlayerState.FALL)


func _process_fall(delta: float) -> void:
	velocity.y -= gravity * delta
	velocity.y = maxf(velocity.y, -40.0)  # Terminal velocity

	if is_on_floor():
		if velocity.y < -20.0:
			enter_state(PlayerState.HARD_LANDING)
		else:
			enter_state(PlayerState.LANDING)


func _process_landing(_delta: float) -> void:
	velocity.y = 0.0
	if _state_timer >= 0.1:
		enter_state(PlayerState.GROUND_RUN)


func _process_hard_landing(_delta: float) -> void:
	velocity.y = 0.0
	if _state_timer >= 0.35:
		enter_state(PlayerState.GROUND_RUN)


func _process_slide(delta: float) -> void:
	velocity.y = 0.0 if is_on_floor() else velocity.y - gravity * delta
	if _state_timer >= slide_duration:
		if is_on_floor():
			enter_state(PlayerState.GROUND_RUN)
		else:
			enter_state(PlayerState.FALL)


func _process_attack(_delta: float) -> void:
	if _state_timer >= 0.3:
		if is_on_floor():
			enter_state(PlayerState.GROUND_RUN)
		else:
			enter_state(PlayerState.FALL)


func _process_air_dash(delta: float) -> void:
	velocity.y = 0.0  # Float during air dash
	if _state_timer >= 0.25:
		enter_state(PlayerState.FALL)


func _process_perfect_dodge(_delta: float) -> void:
	if _state_timer >= dodge_window:
		is_invincible = false
		if is_on_floor():
			enter_state(PlayerState.GROUND_RUN)
		else:
			enter_state(PlayerState.FALL)


func _process_wall_run(delta: float) -> void:
	velocity.y = -1.0  # Slow slide down wall
	if _state_timer >= wall_run_duration:
		enter_state(PlayerState.FALL)


func _process_hit_reaction(_delta: float) -> void:
	if _state_timer >= 0.5:
		enter_state(PlayerState.STUMBLE_RECOVERY)


func _process_stumble_recovery(_delta: float) -> void:
	if _state_timer >= 0.3:
		if is_on_floor():
			enter_state(PlayerState.GROUND_RUN)
		else:
			enter_state(PlayerState.FALL)


func handle_obstacle_hit(area: Area3D) -> void:
	if is_invincible:
		return
	var requires_jump: bool = area.get_meta("requires_jump", false)
	var requires_slide: bool = area.get_meta("requires_slide", false)
	if requires_slide and current_state == PlayerState.SLIDE:
		GameState.add_flow(5.0)
		return
	if requires_jump and _is_airborne():
		GameState.add_flow(3.0)
		return
	if current_state == PlayerState.PERFECT_DODGE:
		return
	apply_hit(10)


func _process_filament_pull(delta: float) -> void:
	velocity.y = lerpf(velocity.y, jump_force * 0.9, delta * 8.0)
	if _state_timer >= 0.15 and _state_timer < 0.2:
		AudioManager.play_sfx("filament_attach")
	if _state_timer >= 0.35:
		enter_state(PlayerState.FILAMENT_SWING)


func _process_filament_swing(delta: float) -> void:
	velocity.y = lerpf(velocity.y, 2.0, delta * 6.0)
	if _state_timer >= 0.45:
		if is_on_floor():
			enter_state(PlayerState.GROUND_RUN)
		else:
			enter_state(PlayerState.FALL)


func _process_wall_jump(delta: float) -> void:
	velocity.y -= gravity * delta
	velocity.x = lerpf(velocity.x, float(target_lane) * lane_width - position.x, delta * 4.0)
	if _state_timer >= 0.3:
		enter_state(PlayerState.FALL)


func _process_vault(delta: float) -> void:
	velocity.y = lerpf(velocity.y, jump_force * 0.5, delta * 10.0)
	if _state_timer >= 0.4:
		enter_state(PlayerState.GROUND_RUN)


func _process_finisher(delta: float) -> void:
	velocity.y = 0.0
	if _state_timer >= 0.8:
		enter_state(PlayerState.VICTORY)


func _trigger_hitstop(duration: float) -> void:
	_hitstop_remaining = maxf(_hitstop_remaining, duration)


func _spawn_landing_vfx(hard: bool) -> void:
	if _vfx_root == null:
		return
	var parent := get_parent()
	if parent:
		parent.add_child(VFXManager.create_hit_effect(global_position, Color(0.0, 0.83, 1.0) if not hard else Color(1.0, 0.5, 0.2)))
	AudioManager.play_sfx("land_hard" if hard else "land_soft")


func _spawn_dodge_vfx() -> void:
	if get_parent():
		get_parent().add_child(VFXManager.create_dodge_effect(global_position))
	AudioManager.play_sfx("perfect_dodge")


func _spawn_filament_vfx() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var start := global_position + Vector3(0.35, 1.15, -0.1)
	var end := global_position + Vector3(float(target_lane) * 0.6, 5.2, -15.0)
	parent.add_child(VFXManager.create_filament_beam(start, end))
	AudioManager.play_sfx("filament_launch")


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
func _is_airborne() -> bool:
	return current_state in [
		PlayerState.JUMP_RISE,
		PlayerState.JUMP_APEX,
		PlayerState.FALL,
		PlayerState.AIR_DASH,
		PlayerState.WALL_JUMP,
	]
