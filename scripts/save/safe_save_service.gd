## Safe Save Service — Autoload singleton for persistent game data.
## Uses localStorage via JavaScriptBridge with in-memory fallback.
extends Node

signal save_completed(success: bool)
signal load_completed(success: bool)

const SAVE_KEY: String = "neon_velocity_save_v2"

enum StorageMethod { CRAZYGAMES, LOCALSTORAGE, MEMORY }

var save_version: int = 2
var save_data: Dictionary = {}
var storage_method: StorageMethod = StorageMethod.MEMORY

var _default_save: Dictionary = {
	"version": 2,
	"neon_best": 0,
	"settings": {
		"master_vol": 1.0,
		"music_vol": 0.8,
		"sfx_vol": 1.0,
		"quality": 1,
		"reduced_shake": false,
		"reduced_flashes": false,
		"reduced_motion": false,
		"left_handed": false,
	},
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_detect_storage_method()
	load_game()


## ─── Storage Detection ───────────────────────────────────────────
func _detect_storage_method() -> void:
	if OS.has_feature("web"):
		# Test if localStorage is accessible
		var test_result: Variant = _js_eval("""
			(function() {
				try {
					localStorage.setItem('__test__', '1');
					localStorage.removeItem('__test__');
					return 'ok';
				} catch(e) {
					return 'fail';
				}
			})();
		""")
		if test_result == "ok":
			storage_method = StorageMethod.LOCALSTORAGE
			print("SaveService: Using localStorage")
		else:
			storage_method = StorageMethod.MEMORY
			print("SaveService: localStorage unavailable, using memory fallback")
	else:
		storage_method = StorageMethod.MEMORY
		print("SaveService: Non-web platform, using memory storage")


## ─── Core Save/Load ──────────────────────────────────────────────
func save_game() -> bool:
	save_data["version"] = save_version

	match storage_method:
		StorageMethod.CRAZYGAMES:
			return _save_to_crazy_data()
		StorageMethod.LOCALSTORAGE:
			return _save_to_localstorage()
		StorageMethod.MEMORY:
			save_completed.emit(true)
			return true

	return false


func load_game() -> bool:
	match storage_method:
		StorageMethod.CRAZYGAMES:
			return _load_from_crazy_data()
		StorageMethod.LOCALSTORAGE:
			return _load_from_localstorage()
		StorageMethod.MEMORY:
			if save_data.is_empty():
				save_data = _default_save.duplicate(true)
			load_completed.emit(true)
			return true

	return false


func _save_to_localstorage() -> bool:
	var json_string: String = JSON.stringify(save_data)
	var escaped: String = json_string.replace("\\", "\\\\").replace("'", "\\'")
	var result: Variant = _js_eval("""
		(function() {
			try {
				localStorage.setItem('%s', '%s');
				return 'ok';
			} catch(e) {
				return 'fail: ' + e.message;
			}
		})();
	""" % [SAVE_KEY, escaped])

	var success: bool = (result == "ok")
	if not success:
		push_warning("SaveService: localStorage save failed — %s" % str(result))
		storage_method = StorageMethod.MEMORY
	save_completed.emit(success)
	return success


func enable_crazy_data() -> void:
	if not OS.has_feature("web") or not PlatformBridge.is_initialized:
		return
	# The SDK also initializes on localhost with environment="local". Cloud
	# data there is an ephemeral test shim, so localStorage must remain the
	# authoritative persistent backend outside the actual portal.
	if PlatformBridge.sdk_environment != "crazygames":
		return
	# The SDK data module handles both signed-in cloud sync and CrazyGames guest
	# storage. Preserve the local fallback when this is the first SDK launch.
	var remote: Variant = _js_eval("""
		(function() {
			try { return window.CrazyGames.SDK.data.getItem('%s'); }
			catch(e) { return '__error__'; }
		})();
	""" % SAVE_KEY)
	if remote == "__error__":
		return
	storage_method = StorageMethod.CRAZYGAMES
	if remote == null or str(remote).is_empty():
		_save_to_crazy_data()
	else:
		_apply_json_save(str(remote))


func _save_to_crazy_data() -> bool:
	var payload := JSON.stringify(save_data)
	var escaped := payload.replace("\\", "\\\\").replace("'", "\\'")
	var result: Variant = _js_eval("""
		(function() {
			try { window.CrazyGames.SDK.data.setItem('%s', '%s'); return 'ok'; }
			catch(e) { return 'fail'; }
		})();
	""" % [SAVE_KEY, escaped])
	var success: bool = result == "ok"
	if not success:
		storage_method = StorageMethod.LOCALSTORAGE
		return _save_to_localstorage()
	save_completed.emit(true)
	return true


func _load_from_crazy_data() -> bool:
	var result: Variant = _js_eval("""
		(function() {
			try { return window.CrazyGames.SDK.data.getItem('%s'); }
			catch(e) { return '__error__'; }
		})();
	""" % SAVE_KEY)
	if result == "__error__" or result == null:
		storage_method = StorageMethod.LOCALSTORAGE
		return _load_from_localstorage()
	return _apply_json_save(str(result))


func _apply_json_save(payload: String) -> bool:
	var json := JSON.new()
	if json.parse(payload) != OK or not (json.data is Dictionary):
		push_warning("SaveService: invalid SDK save; retaining safe local progress.")
		return false
	save_data = json.data
	_ensure_defaults()
	load_completed.emit(true)
	return true


func _load_from_localstorage() -> bool:
	var result: Variant = _js_eval("""
		(function() {
			try {
				var d = localStorage.getItem('%s');
				return d !== null ? d : '__empty__';
			} catch(e) {
				return '__error__';
			}
		})();
	""" % SAVE_KEY)

	if result == "__error__":
		push_warning("SaveService: localStorage read failed, falling back to memory.")
		storage_method = StorageMethod.MEMORY
		save_data = _default_save.duplicate(true)
		load_completed.emit(false)
		return false

	if result == "__empty__" or result == null:
		save_data = _default_save.duplicate(true)
		save_game()
		load_completed.emit(true)
		return true

	var json := JSON.new()
	var err: Error = json.parse(str(result))
	if err != OK:
		push_warning("SaveService: JSON parse error, resetting save.")
		save_data = _default_save.duplicate(true)
		save_game()
		load_completed.emit(false)
		return false

	save_data = json.data as Dictionary
	if save_data == null:
		save_data = _default_save.duplicate(true)
		load_completed.emit(false)
		return false

	# Migrate if needed
	var stored_version: int = save_data.get("version", 0)
	if stored_version < save_version:
		migrate_save(stored_version)

	# Ensure all default keys exist
	_ensure_defaults()
	load_completed.emit(true)
	return true


## ─── Key-Value API ────────────────────────────────────────────────
func get_value(key: String, default: Variant = null) -> Variant:
	return save_data.get(key, default)

func set_value(key: String, value: Variant) -> void:
	save_data[key] = value
	save_game()

func has_key(key: String) -> bool:
	return save_data.has(key)

func delete_key(key: String) -> void:
	save_data.erase(key)

func reset_all() -> void:
	save_data = _default_save.duplicate(true)
	save_game()


## ─── Settings shortcuts ──────────────────────────────────────────
func get_setting(key: String, default: Variant = null) -> Variant:
	var settings: Dictionary = save_data.get("settings", {})
	return settings.get(key, default)

func set_setting(key: String, value: Variant) -> void:
	if not save_data.has("settings"):
		save_data["settings"] = {}
	save_data["settings"][key] = value
	save_game()


## ─── Migration ────────────────────────────────────────────────────
func migrate_save(old_version: int) -> void:
	print("SaveService: Migrating save from v%d to v%d" % [old_version, save_version])
	# Future migrations go here
	# if old_version < 2: ...
	save_data["version"] = save_version
	save_game()


## ─── Helpers ──────────────────────────────────────────────────────
func _ensure_defaults() -> void:
	for key in _default_save:
		if not save_data.has(key):
			save_data[key] = _default_save[key]
	# Ensure nested settings keys
	if save_data.has("settings") and _default_save.has("settings"):
		for skey in _default_save["settings"]:
			if not save_data["settings"].has(skey):
				save_data["settings"][skey] = _default_save["settings"][skey]


func _js_eval(code: String) -> Variant:
	if not OS.has_feature("web"):
		return null
	return JavaScriptBridge.eval(code)
