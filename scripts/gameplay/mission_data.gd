## Mission data definitions
## Defines all 12 campaign missions + 3 boss missions
extends RefCounted
class_name MissionData

enum District { MERIDIAN_HEIGHTS, FOUNDRY_ARC, NULL_VERGE }
enum MissionType { CAMPAIGN, BOSS, TUTORIAL, ENDLESS }

var id: String
var display_name: String
var description: String
var district: District
var mission_type: MissionType
var difficulty: int  # 1-5 stars
var target_score: int
var target_distance: float
var objectives: Array = []  # [{type, target, description}]
var unlock_requirement: String  # id of mission that must be completed first
var boss_id: String  # for boss missions
var reward_shards: int
var reward_tokens: int
var is_completed: bool = false

func _init(p_id: String = "", p_name: String = "", p_desc: String = "",
		p_district: District = District.MERIDIAN_HEIGHTS,
		p_type: MissionType = MissionType.CAMPAIGN,
		p_difficulty: int = 1) -> void:
	id = p_id
	display_name = p_name
	description = p_desc
	district = p_district
	mission_type = p_type
	difficulty = p_difficulty

static func get_all_missions() -> Array:
	var missions: Array = []
	var MD := load("res://scripts/gameplay/mission_data.gd")
	
	# --- DISTRICT 1: MERIDIAN HEIGHTS ---
	
	# Mission 1 - Tutorial
	var m1 = MD.new("m01", "First Light", 
		"Your first run across the rooftops of Meridian Heights. Learn the basics.",
		District.MERIDIAN_HEIGHTS, MissionType.TUTORIAL, 1)
	m1.target_distance = 300.0
	m1.target_score = 500
	m1.objectives = [
		{"type": "distance", "target": 300, "description": "Run 300m"},
		{"type": "lane_change", "target": 5, "description": "Change lanes 5 times"},
		{"type": "jump", "target": 3, "description": "Jump 3 times"},
	]
	m1.unlock_requirement = ""
	m1.reward_shards = 50
	m1.reward_tokens = 1
	missions.append(m1)
	
	# Mission 2
	var m2 = MD.new("m02", "Signal Rush",
		"Aetherline sensors detect Fracture activity in the upper towers.",
		District.MERIDIAN_HEIGHTS, MissionType.CAMPAIGN, 1)
	m2.target_distance = 500.0
	m2.target_score = 1000
	m2.objectives = [
		{"type": "distance", "target": 500, "description": "Run 500m"},
		{"type": "shards", "target": 20, "description": "Collect 20 shards"},
		{"type": "slide", "target": 5, "description": "Slide under 5 obstacles"},
	]
	m2.unlock_requirement = "m01"
	m2.reward_shards = 75
	m2.reward_tokens = 1
	missions.append(m2)
	
	# Mission 3
	var m3 = MD.new("m03", "Skyway Pursuit",
		"A rogue drone swarm has been spotted near the solar arrays.",
		District.MERIDIAN_HEIGHTS, MissionType.CAMPAIGN, 2)
	m3.target_distance = 700.0
	m3.target_score = 1500
	m3.objectives = [
		{"type": "distance", "target": 700, "description": "Run 700m"},
		{"type": "enemies", "target": 8, "description": "Defeat 8 enemies"},
		{"type": "flow_tier", "target": 2, "description": "Reach Overdrive flow"},
	]
	m3.unlock_requirement = "m02"
	m3.reward_shards = 100
	m3.reward_tokens = 2
	missions.append(m3)
	
	# Mission 4
	var m4 = MD.new("m04", "Tower Breach",
		"Fracture constructs are swarming the communication towers.",
		District.MERIDIAN_HEIGHTS, MissionType.CAMPAIGN, 2)
	m4.target_distance = 900.0
	m4.target_score = 2000
	m4.objectives = [
		{"type": "distance", "target": 900, "description": "Run 900m"},
		{"type": "filament", "target": 3, "description": "Use filament 3 times"},
		{"type": "no_hit", "target": 1, "description": "Complete without getting hit"},
	]
	m4.unlock_requirement = "m03"
	m4.reward_shards = 125
	m4.reward_tokens = 2
	missions.append(m4)
	
	# Boss 1
	var b1 = MD.new("b01", "Coil Warden",
		"A massive security automaton guards the Meridian tower core.",
		District.MERIDIAN_HEIGHTS, MissionType.BOSS, 3)
	b1.target_distance = 600.0
	b1.target_score = 3000
	b1.objectives = [
		{"type": "boss_defeat", "target": 1, "description": "Defeat the Coil Warden"},
	]
	b1.unlock_requirement = "m04"
	b1.boss_id = "coil_warden"
	b1.reward_shards = 200
	b1.reward_tokens = 5
	missions.append(b1)
	
	# --- DISTRICT 2: FOUNDRY ARC ---
	
	# Mission 5
	var m5 = MD.new("m05", "Heat Trail",
		"The Foundry Arc's industrial sector burns with Fracture energy.",
		District.FOUNDRY_ARC, MissionType.CAMPAIGN, 2)
	m5.target_distance = 800.0
	m5.target_score = 2500
	m5.objectives = [
		{"type": "distance", "target": 800, "description": "Run 800m"},
		{"type": "dodge", "target": 5, "description": "Perfect dodge 5 times"},
		{"type": "combo", "target": 10, "description": "Reach 10x combo"},
	]
	m5.unlock_requirement = "b01"
	m5.reward_shards = 150
	m5.reward_tokens = 2
	missions.append(m5)
	
	# Mission 6
	var m6 = MD.new("m06", "Pipe Runner",
		"Navigate the dangerous energy pipe corridors.",
		District.FOUNDRY_ARC, MissionType.CAMPAIGN, 3)
	m6.target_distance = 1000.0
	m6.target_score = 3000
	m6.objectives = [
		{"type": "distance", "target": 1000, "description": "Run 1000m"},
		{"type": "wall_run", "target": 3, "description": "Wall run 3 times"},
		{"type": "shards", "target": 40, "description": "Collect 40 shards"},
	]
	m6.unlock_requirement = "m05"
	m6.reward_shards = 175
	m6.reward_tokens = 3
	missions.append(m6)
	
	# Mission 7
	var m7 = MD.new("m07", "Furnace Cross",
		"The foundry's core reactor is destabilizing.",
		District.FOUNDRY_ARC, MissionType.CAMPAIGN, 3)
	m7.target_distance = 1100.0
	m7.target_score = 3500
	m7.objectives = [
		{"type": "distance", "target": 1100, "description": "Run 1100m"},
		{"type": "enemies", "target": 15, "description": "Defeat 15 enemies"},
		{"type": "flow_tier", "target": 3, "description": "Reach Riftstate flow"},
	]
	m7.unlock_requirement = "m06"
	m7.reward_shards = 200
	m7.reward_tokens = 3
	missions.append(m7)
	
	# Mission 8
	var m8 = MD.new("m08", "Melt Circuit",
		"Chase down a rogue charging unit through the smelting district.",
		District.FOUNDRY_ARC, MissionType.CAMPAIGN, 3)
	m8.target_distance = 1200.0
	m8.target_score = 4000
	m8.objectives = [
		{"type": "distance", "target": 1200, "description": "Run 1200m"},
		{"type": "finisher", "target": 2, "description": "Use 2 finishers"},
		{"type": "no_hit", "target": 1, "description": "Complete without getting hit"},
	]
	m8.unlock_requirement = "m07"
	m8.reward_shards = 225
	m8.reward_tokens = 3
	missions.append(m8)
	
	# Boss 2
	var b2 = MD.new("b02", "Glass Mantis",
		"A terrifying synthetic hunter stalks the Foundry rooftops.",
		District.FOUNDRY_ARC, MissionType.BOSS, 4)
	b2.target_distance = 800.0
	b2.target_score = 5000
	b2.objectives = [
		{"type": "boss_defeat", "target": 1, "description": "Defeat the Glass Mantis"},
	]
	b2.unlock_requirement = "m08"
	b2.boss_id = "glass_mantis"
	b2.reward_shards = 300
	b2.reward_tokens = 5
	missions.append(b2)
	
	# --- DISTRICT 3: NULL VERGE ---
	
	# Mission 9
	var m9 = MD.new("m09", "Void Entry",
		"Enter the Null Verge where reality fractures completely.",
		District.NULL_VERGE, MissionType.CAMPAIGN, 3)
	m9.target_distance = 1000.0
	m9.target_score = 4500
	m9.objectives = [
		{"type": "distance", "target": 1000, "description": "Run 1000m"},
		{"type": "dodge", "target": 8, "description": "Perfect dodge 8 times"},
		{"type": "shards", "target": 50, "description": "Collect 50 shards"},
	]
	m9.unlock_requirement = "b02"
	m9.reward_shards = 250
	m9.reward_tokens = 3
	missions.append(m9)
	
	# Mission 10
	var m10 = MD.new("m10", "Gravity Fault",
		"Gravity anomalies make traversal unpredictable.",
		District.NULL_VERGE, MissionType.CAMPAIGN, 4)
	m10.target_distance = 1200.0
	m10.target_score = 5000
	m10.objectives = [
		{"type": "distance", "target": 1200, "description": "Run 1200m"},
		{"type": "filament", "target": 5, "description": "Use filament 5 times"},
		{"type": "combo", "target": 15, "description": "Reach 15x combo"},
	]
	m10.unlock_requirement = "m09"
	m10.reward_shards = 275
	m10.reward_tokens = 4
	missions.append(m10)
	
	# Mission 11
	var m11 = MD.new("m11", "Shattered Path",
		"The city itself is breaking apart. Navigate the floating ruins.",
		District.NULL_VERGE, MissionType.CAMPAIGN, 4)
	m11.target_distance = 1400.0
	m11.target_score = 6000
	m11.objectives = [
		{"type": "distance", "target": 1400, "description": "Run 1400m"},
		{"type": "enemies", "target": 20, "description": "Defeat 20 enemies"},
		{"type": "flow_tier", "target": 3, "description": "Maintain Riftstate for 10s"},
	]
	m11.unlock_requirement = "m10"
	m11.reward_shards = 300
	m11.reward_tokens = 4
	missions.append(m11)
	
	# Mission 12
	var m12 = MD.new("m12", "Convergence Point",
		"All fractures lead to one point. Reach it before the city falls.",
		District.NULL_VERGE, MissionType.CAMPAIGN, 5)
	m12.target_distance = 1600.0
	m12.target_score = 8000
	m12.objectives = [
		{"type": "distance", "target": 1600, "description": "Run 1600m"},
		{"type": "enemies", "target": 25, "description": "Defeat 25 enemies"},
		{"type": "no_hit", "target": 1, "description": "Complete without getting hit"},
		{"type": "flow_tier", "target": 3, "description": "Reach Riftstate"},
	]
	m12.unlock_requirement = "m11"
	m12.reward_shards = 400
	m12.reward_tokens = 5
	missions.append(m12)
	
	# Boss 3
	var b3 = MD.new("b03", "Null Architect",
		"The entity controlling the Fractures reveals itself.",
		District.NULL_VERGE, MissionType.BOSS, 5)
	b3.target_distance = 1000.0
	b3.target_score = 10000
	b3.objectives = [
		{"type": "boss_defeat", "target": 1, "description": "Defeat the Null Architect"},
	]
	b3.unlock_requirement = "m12"
	b3.boss_id = "null_architect"
	b3.reward_shards = 500
	b3.reward_tokens = 10
	missions.append(b3)
	
	return missions

static func get_district_name(district: District) -> String:
	match district:
		District.MERIDIAN_HEIGHTS: return "Meridian Heights"
		District.FOUNDRY_ARC: return "Foundry Arc"
		District.NULL_VERGE: return "Null Verge"
		_: return "Unknown"
