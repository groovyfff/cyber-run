## character_data.gd — Resource defining a playable character's stats and visuals.
@tool
extends Resource

class_name CharacterData

# ---------------------------------------------------------------------------
# Identity
# ---------------------------------------------------------------------------
@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""

# ---------------------------------------------------------------------------
# Visuals
# ---------------------------------------------------------------------------
@export var color_primary: Color = Color.WHITE
@export var color_secondary: Color = Color.GRAY
@export var color_accent: Color = Color.CYAN

# ---------------------------------------------------------------------------
# Stats
# ---------------------------------------------------------------------------
@export var base_speed_modifier: float = 1.0
@export var jump_modifier: float = 1.0

# ---------------------------------------------------------------------------
# Abilities
# ---------------------------------------------------------------------------
@export var passive_ability_name: String = ""
@export_multiline var passive_description: String = ""
@export var active_ability_name: String = ""
@export_multiline var active_description: String = ""

# ---------------------------------------------------------------------------
# Progression
# ---------------------------------------------------------------------------
@export var unlock_cost: int = 0
@export var is_unlocked: bool = false
@export var level: int = 1

# ---------------------------------------------------------------------------
# Methods
# ---------------------------------------------------------------------------

## Returns a scaling factor for abilities based on character level.
func get_ability_strength() -> float:
	return 1.0 + float(level - 1) * 0.1
