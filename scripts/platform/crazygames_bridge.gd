## CrazyGames Bridge — Autoload singleton for CrazyGames SDK v3 integration.
## All calls safely no-op when the SDK is unavailable.
extends Node

signal ad_started
signal ad_finished(reward_type: String)
signal ad_error(error: String)
signal mute_changed(is_muted: bool)

var is_initialized: bool = false
var is_on_crazygames: bool = false
var sdk_environment: String = "disabled"

var _mute_check_timer: Timer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		call_deferred("init_sdk")


## ─── Initialization ──────────────────────────────────────────────
func init_sdk() -> void:
	if not OS.has_feature("web"):
		print("CrazyGamesBridge: Not on web, SDK disabled.")
		return

	var result: Variant = _js_eval("""
		(function() {
			try {
				if (typeof window.CrazyGames !== 'undefined' && typeof window.CrazyGames.SDK !== 'undefined') {
					return 'available';
				}
				return 'unavailable';
			} catch(e) {
				return 'error';
			}
		})();
	""")

	if result == "available":
		is_initialized = true
		is_on_crazygames = true
		sdk_environment = get_environment()
		print("CrazyGamesBridge: SDK initialized. Environment: %s" % sdk_environment)
		_start_mute_check()
	else:
		print("CrazyGamesBridge: SDK not available (%s)." % str(result))


## ─── Gameplay Events ─────────────────────────────────────────────
func gameplay_start() -> void:
	if not is_initialized:
		return
	_js_eval("""
		(function() {
			try { CrazyGames.SDK.game.gameplayStart(); } catch(e) {}
		})();
	""")


func gameplay_stop() -> void:
	if not is_initialized:
		return
	_js_eval("""
		(function() {
			try { CrazyGames.SDK.game.gameplayStop(); } catch(e) {}
		})();
	""")


## ─── Loading Events ─────────────────────────────────────────────
func loading_start() -> void:
	if not is_initialized:
		return
	_js_eval("""
		(function() {
			try { CrazyGames.SDK.game.sdkGameLoadingStart(); } catch(e) {}
		})();
	""")


func loading_stop() -> void:
	if not is_initialized:
		return
	_js_eval("""
		(function() {
			try { CrazyGames.SDK.game.sdkGameLoadingStop(); } catch(e) {}
		})();
	""")


## ─── Ads ─────────────────────────────────────────────────────────
func show_midgame_ad() -> void:
	if not is_initialized:
		ad_error.emit("SDK not initialized")
		return
	_js_eval("""
		(function() {
			try {
				CrazyGames.SDK.ad.requestAd('midgame', {
					adStarted: function() {
						window._cgAdCallback = 'started';
					},
					adFinished: function() {
						window._cgAdCallback = 'finished';
					},
					adError: function(err) {
						window._cgAdCallback = 'error:' + (err || 'unknown');
					}
				});
			} catch(e) {
				window._cgAdCallback = 'error:' + e.message;
			}
		})();
	""")
	ad_started.emit()
	_poll_ad_result("")


func show_rewarded_ad(reward_type: String) -> void:
	if not is_initialized:
		ad_error.emit("SDK not initialized")
		return
	_js_eval("""
		(function() {
			window._cgAdCallback = null;
			try {
				CrazyGames.SDK.ad.requestAd('rewarded', {
					adStarted: function() {
						window._cgAdCallback = 'started';
					},
					adFinished: function() {
						window._cgAdCallback = 'rewarded';
					},
					adError: function(err) {
						window._cgAdCallback = 'error:' + (err || 'unknown');
					}
				});
			} catch(e) {
				window._cgAdCallback = 'error:' + e.message;
			}
		})();
	""")
	ad_started.emit()
	_poll_ad_result(reward_type)


func _poll_ad_result(reward_type: String) -> void:
	# Use a timer to poll for the JS callback result
	var poll_timer := Timer.new()
	poll_timer.wait_time = 0.25
	poll_timer.one_shot = false
	add_child(poll_timer)

	var attempts: int = 0
	var max_attempts: int = 120  # 30 seconds max

	poll_timer.timeout.connect(func() -> void:
		attempts += 1
		var result: Variant = _js_eval("window._cgAdCallback")

		if result == null or result == "started":
			if attempts >= max_attempts:
				poll_timer.stop()
				poll_timer.queue_free()
				ad_error.emit("timeout")
			return

		poll_timer.stop()
		poll_timer.queue_free()
		_js_eval("window._cgAdCallback = null;")

		var result_str: String = str(result)
		if result_str == "finished" or result_str == "rewarded":
			ad_finished.emit(reward_type)
		elif result_str.begins_with("error:"):
			ad_error.emit(result_str.substr(6))
		else:
			ad_error.emit("unknown: %s" % result_str)
	)
	poll_timer.start()


## ─── Environment ─────────────────────────────────────────────────
func get_environment() -> String:
	if not is_initialized:
		return "disabled"
	var result: Variant = _js_eval("""
		(function() {
			try { return CrazyGames.SDK.environment; } catch(e) { return 'unknown'; }
		})();
	""")
	return str(result) if result != null else "unknown"


## ─── Mute Check ──────────────────────────────────────────────────
func _start_mute_check() -> void:
	_mute_check_timer = Timer.new()
	_mute_check_timer.wait_time = 1.0
	_mute_check_timer.one_shot = false
	add_child(_mute_check_timer)
	_mute_check_timer.timeout.connect(check_mute_audio)
	_mute_check_timer.start()


func check_mute_audio() -> void:
	if not is_initialized:
		return
	var result: Variant = _js_eval("""
		(function() {
			try {
				if (CrazyGames.SDK.game && CrazyGames.SDK.game.settings && CrazyGames.SDK.game.settings.muteAudio) {
					return 'muted';
				}
				if (typeof CrazyGames.SDK.isAudioMuted === 'function') {
					return CrazyGames.SDK.isAudioMuted() ? 'muted' : 'unmuted';
				}
				return 'unmuted';
			} catch(e) { return 'unmuted'; }
		})();
	""")
	var muted: bool = (result == "muted")
	if muted != AudioManager.platform_mute_override:
		AudioManager.respect_platform_mute(muted)
	mute_changed.emit(muted)


## ─── Utility ─────────────────────────────────────────────────────
func _js_eval(code: String) -> Variant:
	if not OS.has_feature("web"):
		return null
	return JavaScriptBridge.eval(code)
