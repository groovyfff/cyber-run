## game_state.gd — Global game state singleton (Autoload)
## Manages run state, scoring, currency, flow, speed, and mission tracking.
extends Node

# ---------------------------------------------------------------------------
# Enums
# ---------------------------------------------------------------------------
enum State {
	BOOT,
	MENU,
	GAMEPLAY,
	PAUSED,
	RESULTS,
	LOADING,
}

enum FlowTier {
	STABLE    = 0,
	CHARGED   = 1,
	OVERDRIVE = 2,
	RIFTSTATE = 3,
}

# ---------------------------------------------------------------------------
# Signals
# ---------------------------------------------------------------------------
signal state_changed(old_state: State, new_state: State)
signal score_changed(new_score: int)
signal shards_changed(new_amount: int)
signal tokens_changed(new_amount: int)
signal flow_changed(value: float, tier: FlowTier)
signal speed_changed(new_speed: float)
signal run_reset()

# ---------------------------------------------------------------------------
# State
# ---------------------------------------------------------------------------
var current_state: State = State.BOOT

## Currently loaded mission identifier (resource path or index).
var current_mission: int = -1

## Active character resource id.
var current_character: String = "kestrel_9"

# ---------------------------------------------------------------------------
# Scoring / Currency
# ---------------------------------------------------------------------------
var score: int = 0
var aether_shards: int = 0
var core_tokens: int = 0

# ---------------------------------------------------------------------------
# Flow System  (authoritative values mirrored from FlowSystem node)
# ---------------------------------------------------------------------------
var flow_tier: FlowTier = FlowTier.STABLE
var flow_value: float = 0.0

# ---------------------------------------------------------------------------
# Speed
# ---------------------------------------------------------------------------
var base_speed: float = 15.0
var max_speed: float = 30.0
var current_speed: float = 15.0

# ---------------------------------------------------------------------------
# Misc
# ---------------------------------------------------------------------------
var is_tutorial: bool = false
var distance_traveled: float = 0.0


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


# ---------------------------------------------------------------------------
# State Machine
# ---------------------------------------------------------------------------
func change_state(new_state: State) -> void:
	if new_state == current_state:
		return
	var old := current_state
	current_state = new_state
	state_changed.emit(old, new_state)

	match new_state:
		State.PAUSED:
			get_tree().paused = true
		State.GAMEPLAY:
			get_tree().paused = false
		_:
			get_tree().paused = false


# ---------------------------------------------------------------------------
# Scoring Helpers
# ---------------------------------------------------------------------------
func add_score(amount: int) -> void:
	score += amount
	score_changed.emit(score)


func add_shards(amount: int) -> void:
	aether_shards += amount
	shards_changed.emit(aether_shards)


func add_tokens(amount: int) -> void:
	core_tokens += amount
	tokens_changed.emit(core_tokens)


# ---------------------------------------------------------------------------
# Flow Helpers  (thin wrappers – FlowSystem owns the logic)
# ---------------------------------------------------------------------------
func add_flow(amount: float) -> void:
	flow_value = clampf(flow_value + amount, 0.0, 100.0)
	_update_flow_tier()
	flow_changed.emit(flow_value, flow_tier)


func reduce_flow(amount: float) -> void:
	flow_value = clampf(flow_value - amount, 0.0, 100.0)
	_update_flow_tier()
	flow_changed.emit(flow_value, flow_tier)


func _update_flow_tier() -> void:
	if flow_value >= 80.0:
		flow_tier = FlowTier.RIFTSTATE
	elif flow_value >= 50.0:
		flow_tier = FlowTier.OVERDRIVE
	elif flow_value >= 25.0:
		flow_tier = FlowTier.CHARGED
	else:
		flow_tier = FlowTier.STABLE


func get_flow_multiplier() -> float:
	match flow_tier:
		FlowTier.STABLE:    return 1.0
		FlowTier.CHARGED:   return 1.5
		FlowTier.OVERDRIVE: return 2.0
		FlowTier.RIFTSTATE: return 3.0
	return 1.0


# ---------------------------------------------------------------------------
# Speed
# ---------------------------------------------------------------------------
func set_speed(value: float) -> void:
	current_speed = clampf(value, 0.0, max_speed)
	speed_changed.emit(current_speed)


# ---------------------------------------------------------------------------
# Run Control
# ---------------------------------------------------------------------------
func reset_run() -> void:
	score = 0
	flow_value = 0.0
	flow_tier = FlowTier.STABLE
	current_speed = base_speed
	distance_traveled = 0.0
	is_tutorial = false
	run_reset.emit()
