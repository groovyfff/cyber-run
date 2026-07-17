## CrazyGames Bridge — Autoload singleton for CrazyGames SDK v3 integration.
## All calls safely no-op when the SDK is unavailable.
extends Node

signal ad_started
signal ad_finished(reward_type: String)
signal ad_error(error: String)
signal mute_changed(is_muted: bool)
signal sdk_ready(available: bool)

var is_initialized: bool = false
var is_on_crazygames: bool = false
var sdk_environment: String = "disabled"

var _mute_check_timer: Timer
var _init_poll_count := 0
var _loading_started_requested := false
var _loading_stopped_requested := false
var _gameplay_desired := false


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
				if (window.__neonVelocitySdkState === 'ready') return 'ready';
				if (window.__neonVelocitySdkState === 'error') return 'error';
				if (window.__neonVelocitySdkState === 'initializing') return 'initializing';
				if (typeof window.CrazyGames !== 'undefined' && window.CrazyGames.SDK) {
					window.__neonVelocitySdkState = 'initializing';
					Promise.resolve(window.CrazyGames.SDK.init()).then(function() {
						window.__neonVelocitySdkState = 'ready';
					}).catch(function(error) {
						window.__neonVelocitySdkError = String(error && (error.message || error));
						window.__neonVelocitySdkState = 'error';
					});
					return 'initializing';
				}
				return 'unavailable';
			} catch(e) {
				return 'error';
			}
		})();
	""")

	if result == "ready":
		is_initialized = true
		is_on_crazygames = true
		sdk_environment = get_environment()
		print("CrazyGamesBridge: SDK initialized. Environment: %s" % sdk_environment)
		_start_mute_check()
		sdk_ready.emit(true)
		_flush_pending_lifecycle()
		if SaveManager.has_method("enable_crazy_data"):
			SaveManager.enable_crazy_data()
	elif result == "initializing":
		_init_poll_count += 1
		if _init_poll_count < 100:
			get_tree().create_timer(0.1).timeout.connect(init_sdk)
		else:
			sdk_environment = "timeout"
			sdk_ready.emit(false)
	else:
		print("CrazyGamesBridge: SDK not available (%s)." % str(result))
		sdk_environment = str(result)
		sdk_ready.emit(false)


## ─── Gameplay Events ─────────────────────────────────────────────
func gameplay_start() -> void:
	_gameplay_desired = true
	if not is_initialized:
		return
	_js_eval("""
		(function() {
			try { CrazyGames.SDK.game.gameplayStart(); } catch(e) {}
		})();
	""")


func gameplay_stop() -> void:
	_gameplay_desired = false
	if not is_initialized:
		return
	_js_eval("""
		(function() {
			try { CrazyGames.SDK.game.gameplayStop(); } catch(e) {}
		})();
	""")


## ─── Loading Events ─────────────────────────────────────────────
func loading_start() -> void:
	_loading_started_requested = true
	if not is_initialized:
		return
	_js_eval("""
		(function() {
			try { CrazyGames.SDK.game.loadingStart(); } catch(e) {}
		})();
	""")


func loading_stop() -> void:
	_loading_stopped_requested = true
	if not is_initialized:
		return
	_js_eval("""
		(function() {
			try { CrazyGames.SDK.game.loadingStop(); } catch(e) {}
		})();
	""")


func _flush_pending_lifecycle() -> void:
	if _loading_started_requested:
		_js_eval("try { CrazyGames.SDK.game.loadingStart(); } catch(e) {}")
	if _loading_stopped_requested:
		_js_eval("try { CrazyGames.SDK.game.loadingStop(); } catch(e) {}")
	if _gameplay_desired:
		_js_eval("try { CrazyGames.SDK.game.gameplayStart(); } catch(e) {}")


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
