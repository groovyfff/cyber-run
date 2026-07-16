## reward_service.gd — Calculates and grants post-run rewards
extends Node

class_name RewardService

# ---------------------------------------------------------------------------
# Signals
# ---------------------------------------------------------------------------
signal reward_granted(type: String, amount: int)
signal character_unlocked(character_id: String)
signal character_upgraded(character_id: String, upgrade_type: String)

# ---------------------------------------------------------------------------
# Reward Calculation
# ---------------------------------------------------------------------------

## Returns a Dictionary with reward breakdown:
## { "shards": int, "tokens": int, "xp": int, "total_score": int }
func calculate_mission_rewards(score: int, flow_tier: int, objectives_completed: int) -> Dictionary:
	var base_shards := int(float(score) / 100.0)
	var flow_bonus := 1.0 + float(flow_tier) * 0.25
	var objective_bonus := 1.0 + float(objectives_completed) * 0.1

	var final_shards := int(float(base_shards) * flow_bonus * objective_bonus)
	var tokens := int(float(objectives_completed) * 2.0 * flow_bonus)
	var xp := int(float(score) * 0.5 * objective_bonus)

	return {
		"shards": final_shards,
		"tokens": tokens,
		"xp": xp,
		"total_score": score,
	}


## Actually grant a reward (add to GameState).
func grant_reward(type: String, amount: int) -> void:
	match type:
		"shards":
			GameState.add_shards(amount)
		"tokens":
			GameState.add_tokens(amount)
		"score":
			GameState.add_score(amount)
		_:
			push_warning("RewardService: unknown reward type '%s'" % type)
	reward_granted.emit(type, amount)


## Grant all rewards from a result dictionary.
func grant_all(rewards: Dictionary) -> void:
	if rewards.has("shards"):
		grant_reward("shards", rewards["shards"])
	if rewards.has("tokens"):
		grant_reward("tokens", rewards["tokens"])


# ---------------------------------------------------------------------------
# Character Unlocks
# ---------------------------------------------------------------------------
func can_unlock_character(character_id: String) -> bool:
	var registry := CharacterRegistry.new()
	var data := registry.get_character(character_id)
	if data == null:
		return false
	return not data.is_unlocked and GameState.aether_shards >= data.unlock_cost


func unlock_character(character_id: String) -> bool:
	if not can_unlock_character(character_id):
		return false

	var registry := CharacterRegistry.new()
	var data := registry.get_character(character_id)
	if data == null:
		return false

	GameState.add_shards(-data.unlock_cost)
	data.is_unlocked = true
	character_unlocked.emit(character_id)
	return true


func upgrade_character(character_id: String, upgrade_type: String) -> bool:
	var registry := CharacterRegistry.new()
	var data := registry.get_character(character_id)
	if data == null or not data.is_unlocked:
		return false

	# Simple level-based upgrade
	data.level += 1
	character_upgraded.emit(character_id, upgrade_type)
	return true
