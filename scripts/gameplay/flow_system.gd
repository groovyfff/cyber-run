## flow_system.gd — Flow meter / combo system
## Attach as child of the Player node or alongside it.
extends Node

class_name FlowSystem

# ---------------------------------------------------------------------------
# Enums (mirrors GameState.FlowTier)
# ---------------------------------------------------------------------------
enum FlowTier {
	STABLE    = 0,
	CHARGED   = 1,
	OVERDRIVE = 2,
	RIFTSTATE = 3,
}

# ---------------------------------------------------------------------------
# Signals
# ---------------------------------------------------------------------------
signal flow_changed(value: float, tier: FlowTier)
signal tier_changed(new_tier: FlowTier)

# ---------------------------------------------------------------------------
# Properties
# ---------------------------------------------------------------------------
@export var flow_value: float = 0.0
var flow_tier: FlowTier = FlowTier.STABLE

## Thresholds for each tier (index = tier ordinal).
var tier_thresholds: Array[float] = [0.0, 25.0, 50.0, 80.0]

## Flow decays over time to keep the player active.
@export var decay_rate: float = 2.0

## Bonus multiplier applied when actions chain together.
@export var combo_bonus: float = 1.0

var _combo_timer: float = 0.0
const COMBO_WINDOW: float = 2.0


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	if GameState.current_state != GameState.State.GAMEPLAY:
		return

	# Decay
	if flow_value > 0.0:
		var effective_decay := decay_rate
		# Decay faster at lower tiers so players feel urgency
		if flow_tier == FlowTier.STABLE:
			effective_decay *= 0.5
		reduce_flow(effective_decay * delta)

	# Combo timeout
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			combo_bonus = 1.0

	# Sync to GameState
	GameState.flow_value = flow_value
	GameState.flow_tier = flow_tier as GameState.FlowTier


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------
func add_flow(amount: float, reason: String = "") -> void:
	var actual := amount * combo_bonus
	flow_value = clampf(flow_value + actual, 0.0, 100.0)
	_combo_timer = COMBO_WINDOW
	combo_bonus = minf(combo_bonus + 0.1, 3.0)

	update_tier()
	flow_changed.emit(flow_value, flow_tier)

	# Sync
	GameState.flow_value = flow_value


func reduce_flow(amount: float) -> void:
	flow_value = clampf(flow_value - amount, 0.0, 100.0)
	update_tier()
	flow_changed.emit(flow_value, flow_tier)


func get_multiplier() -> float:
	match flow_tier:
		FlowTier.STABLE:    return 1.0
		FlowTier.CHARGED:   return 1.5
		FlowTier.OVERDRIVE: return 2.0
		FlowTier.RIFTSTATE: return 3.0
	return 1.0


func update_tier() -> void:
	var new_tier := FlowTier.STABLE
	if flow_value >= tier_thresholds[3]:
		new_tier = FlowTier.RIFTSTATE
	elif flow_value >= tier_thresholds[2]:
		new_tier = FlowTier.OVERDRIVE
	elif flow_value >= tier_thresholds[1]:
		new_tier = FlowTier.CHARGED

	if new_tier != flow_tier:
		flow_tier = new_tier
		tier_changed.emit(flow_tier)

		# Adjust game speed based on tier
		var speed_bonus := get_speed_bonus()
		GameState.set_speed(GameState.base_speed + speed_bonus)


func get_speed_bonus() -> float:
	match flow_tier:
		FlowTier.STABLE:    return 0.0
		FlowTier.CHARGED:   return 2.0
		FlowTier.OVERDRIVE: return 4.0
		FlowTier.RIFTSTATE: return 6.0
	return 0.0
