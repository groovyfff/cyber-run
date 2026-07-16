## character_registry.gd — Static registry of all playable characters
## Instantiate to access character data; each call returns fresh CharacterData resources.
extends RefCounted

class_name CharacterRegistry

# ---------------------------------------------------------------------------
# Registry
# ---------------------------------------------------------------------------
var _characters: Dictionary = {}

func _init() -> void:
	_register_all()


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------
func get_character(character_id: String) -> CharacterData:
	if _characters.has(character_id):
		return _characters[character_id]
	return null


func get_all_characters() -> Array[CharacterData]:
	var result: Array[CharacterData] = []
	for key: String in _characters.keys():
		result.append(_characters[key])
	return result


func get_unlocked_characters() -> Array[CharacterData]:
	var result: Array[CharacterData] = []
	for key: String in _characters.keys():
		var cd: CharacterData = _characters[key]
		if cd.is_unlocked:
			result.append(cd)
	return result


# ---------------------------------------------------------------------------
# Character Definitions
# ---------------------------------------------------------------------------
func _register_all() -> void:
	_characters["kestrel_9"] = _make_kestrel_9()
	_characters["ember_relay"] = _make_ember_relay()
	_characters["halcyon"] = _make_halcyon()
	_characters["pulse_warden"] = _make_pulse_warden()
	_characters["drift_echo"] = _make_drift_echo()
	_characters["vector_crown"] = _make_vector_crown()


func _make_kestrel_9() -> CharacterData:
	var c := CharacterData.new()
	c.id = "kestrel_9"
	c.display_name = "Kestrel-9"
	c.description = "A former sky-courier with unmatched agility. Speed is her language, the skyline her sentence."
	c.color_primary = Color(0.0, 0.85, 0.95)   # Cyan
	c.color_secondary = Color(0.1, 0.12, 0.2)  # Dark blue-grey
	c.color_accent = Color(1.0, 0.95, 0.3)     # Gold
	c.base_speed_modifier = 1.1
	c.jump_modifier = 1.0
	c.passive_ability_name = "Slipstream"
	c.passive_description = "Flow decay is 20% slower while in motion."
	c.active_ability_name = "Rift Dash"
	c.active_description = "Phase through obstacles for 1.5 seconds. Cooldown 12s."
	c.unlock_cost = 0
	c.is_unlocked = true  # Starter character
	c.level = 1
	return c


func _make_ember_relay() -> CharacterData:
	var c := CharacterData.new()
	c.id = "ember_relay"
	c.display_name = "Ember Relay"
	c.description = "A volatile signal-hacker who turns the city's energy grid into a weapon."
	c.color_primary = Color(1.0, 0.35, 0.1)    # Orange-red
	c.color_secondary = Color(0.15, 0.05, 0.05) # Dark red
	c.color_accent = Color(1.0, 0.8, 0.0)      # Amber
	c.base_speed_modifier = 1.0
	c.jump_modifier = 0.95
	c.passive_ability_name = "Thermal Surge"
	c.passive_description = "Defeating enemies grants 25% more Flow."
	c.active_ability_name = "Ignition Pulse"
	c.active_description = "AoE burst dealing 30 damage to all nearby enemies. Cooldown 15s."
	c.unlock_cost = 500
	c.is_unlocked = false
	c.level = 1
	return c


func _make_halcyon() -> CharacterData:
	var c := CharacterData.new()
	c.id = "halcyon"
	c.display_name = "Halcyon"
	c.description = "An ex-enforcer whose shields are as legendary as his calm under fire."
	c.color_primary = Color(0.3, 0.7, 1.0)     # Sky blue
	c.color_secondary = Color(0.8, 0.85, 0.9)  # Silver
	c.color_accent = Color(0.2, 0.4, 1.0)      # Deep blue
	c.base_speed_modifier = 0.95
	c.jump_modifier = 1.05
	c.passive_ability_name = "Aegis Protocol"
	c.passive_description = "Absorb one hit every 30 seconds without losing Flow."
	c.active_ability_name = "Barrier Cascade"
	c.active_description = "Project a shield that blocks projectiles for 3 seconds. Cooldown 18s."
	c.unlock_cost = 500
	c.is_unlocked = false
	c.level = 1
	return c


func _make_pulse_warden() -> CharacterData:
	var c := CharacterData.new()
	c.id = "pulse_warden"
	c.display_name = "Pulse Warden"
	c.description = "Military-grade precision meets street-level instinct. Every step is calculated."
	c.color_primary = Color(0.1, 0.8, 0.3)     # Green
	c.color_secondary = Color(0.05, 0.15, 0.1) # Dark green
	c.color_accent = Color(0.6, 1.0, 0.4)      # Lime
	c.base_speed_modifier = 1.0
	c.jump_modifier = 1.1
	c.passive_ability_name = "Tactical Scan"
	c.passive_description = "Obstacles are highlighted 20% further ahead."
	c.active_ability_name = "EMP Strike"
	c.active_description = "Stun all enemies on screen for 2 seconds. Cooldown 20s."
	c.unlock_cost = 750
	c.is_unlocked = false
	c.level = 1
	return c


func _make_drift_echo() -> CharacterData:
	var c := CharacterData.new()
	c.id = "drift_echo"
	c.display_name = "Drift Echo"
	c.description = "A digital ghost who exists in the space between data packets. She is the lag you feel."
	c.color_primary = Color(0.7, 0.3, 1.0)     # Purple
	c.color_secondary = Color(0.1, 0.05, 0.2)  # Dark violet
	c.color_accent = Color(1.0, 0.5, 0.9)      # Pink
	c.base_speed_modifier = 1.05
	c.jump_modifier = 1.0
	c.passive_ability_name = "Phase Shift"
	c.passive_description = "Dodge window is 30% wider."
	c.active_ability_name = "Echo Split"
	c.active_description = "Create a decoy that draws enemy attacks for 4 seconds. Cooldown 16s."
	c.unlock_cost = 1000
	c.is_unlocked = false
	c.level = 1
	return c


func _make_vector_crown() -> CharacterData:
	var c := CharacterData.new()
	c.id = "vector_crown"
	c.display_name = "Vector Crown"
	c.description = "The last architect of the old skyline. His will reshapes geometry itself."
	c.color_primary = Color(1.0, 0.85, 0.0)    # Gold
	c.color_secondary = Color(0.2, 0.15, 0.05) # Dark bronze
	c.color_accent = Color(1.0, 1.0, 1.0)      # White
	c.base_speed_modifier = 0.9
	c.jump_modifier = 1.15
	c.passive_ability_name = "Architect's Eye"
	c.passive_description = "Score multiplier is permanently 10% higher."
	c.active_ability_name = "Geometry Warp"
	c.active_description = "Rearrange nearby obstacles into a clear path for 3 seconds. Cooldown 25s."
	c.unlock_cost = 1500
	c.is_unlocked = false
	c.level = 1
	return c
