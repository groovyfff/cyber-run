## Ad Service — Autoload singleton wrapping CrazyGamesBridge ad calls.
## Handles pausing, muting, input blocking, and reward granting.
extends Node

signal reward_granted(reward_type: String)
signal ad_flow_completed

var is_ad_playing: bool = false
var pending_reward_type: String = ""
var previous_game_state: Dictionary = {}

var _reward_processed: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Connect to PlatformBridge signals (deferred so bridge is ready)
	call_deferred("_connect_signals")


func _connect_signals() -> void:
	if PlatformBridge:
		PlatformBridge.ad_started.connect(on_ad_started)
		PlatformBridge.ad_finished.connect(on_ad_finished)
		PlatformBridge.ad_error.connect(on_ad_error)
		PlatformBridge.mute_changed.connect(_on_mute_changed)


## ─── Ad Requests ─────────────────────────────────────────────────
func request_midgame_ad() -> void:
	if is_ad_playing:
		return
	pending_reward_type = ""
	_reward_processed = false
	PlatformBridge.show_midgame_ad()


func request_rewarded_ad(reward_type: String) -> void:
	if is_ad_playing:
		return
	pending_reward_type = reward_type
	_reward_processed = false
	PlatformBridge.show_rewarded_ad(reward_type)


## ─── Ad Lifecycle ────────────────────────────────────────────────
func on_ad_started() -> void:
	is_ad_playing = true
	# Save game state
	previous_game_state = {
		"paused": get_tree().paused,
		"music_volume": AudioManager.music_volume,
	}
	# Pause and mute
	get_tree().paused = true
	AudioManager.mute_all()
	# Block input
	set_process_input(false)


func on_ad_finished(reward_type: String) -> void:
	if _reward_processed:
		return
	_reward_processed = true

	# Grant reward if this was a rewarded ad
	if reward_type != "" and pending_reward_type != "":
		reward_granted.emit(reward_type)

	_restore_game_state()


func on_ad_error(error: String) -> void:
	push_warning("AdService: Ad error — %s" % error)
	_restore_game_state()


func _restore_game_state() -> void:
	is_ad_playing = false
	pending_reward_type = ""

	# Restore paused state
	if previous_game_state.has("paused"):
		get_tree().paused = previous_game_state["paused"]
	else:
		get_tree().paused = false

	# Unmute audio
	AudioManager.unmute_all()

	# Re-enable input
	set_process_input(true)
	ad_flow_completed.emit()


func _on_mute_changed(muted: bool) -> void:
	AudioManager.respect_platform_mute(muted)
