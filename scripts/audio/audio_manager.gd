## Audio Manager — Autoload singleton for all game audio.
## Manages Master, Music, SFX, UI buses and dynamic AudioStreamPlayer nodes.
extends Node

signal music_changed(track_name: String)
signal volume_changed(bus_name: String, volume: float)

const MAX_SFX_PLAYERS: int = 16
const MUSIC_FADE_DURATION: float = 0.5

## Current volume levels (0.0–1.0 linear)
var master_volume: float = 1.0:
	set(v):
		master_volume = clampf(v, 0.0, 1.0)
		_apply_bus_volume("Master", master_volume)
		volume_changed.emit("Master", master_volume)

var music_volume: float = 0.8:
	set(v):
		music_volume = clampf(v, 0.0, 1.0)
		_apply_bus_volume("Music", music_volume)
		volume_changed.emit("Music", music_volume)

var sfx_volume: float = 1.0:
	set(v):
		sfx_volume = clampf(v, 0.0, 1.0)
		_apply_bus_volume("SFX", sfx_volume)
		_apply_bus_volume("UI", sfx_volume)
		volume_changed.emit("SFX", sfx_volume)

var is_muted: bool = false
var platform_mute_override: bool = false

var _music_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0
var _current_music_track: String = ""
var _fade_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	_create_music_player()
	_create_sfx_pool()


## ─── Bus management ───────────────────────────────────────────────
func _ensure_audio_buses() -> void:
	var required_buses: Array[String] = ["Master", "Music", "SFX", "UI"]
	for bus_name in required_buses:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx: int = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			if bus_name != "Master":
				AudioServer.set_bus_send(idx, "Master")
	# Apply initial volumes
	_apply_bus_volume("Master", master_volume)
	_apply_bus_volume("Music", music_volume)
	_apply_bus_volume("SFX", sfx_volume)
	_apply_bus_volume("UI", sfx_volume)


func _apply_bus_volume(bus_name: String, linear: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	if is_muted or platform_mute_override:
		AudioServer.set_bus_mute(idx, true)
	else:
		AudioServer.set_bus_mute(idx, false)
		var db: float = linear_to_db(linear) if linear > 0.0 else -80.0
		AudioServer.set_bus_volume_db(idx, db)


## ─── Music ────────────────────────────────────────────────────────
func _create_music_player() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = "Music"
	_music_player.volume_db = 0.0
	add_child(_music_player)


func play_music(track_name: String) -> void:
	if track_name == _current_music_track and _music_player.playing:
		return
	_current_music_track = track_name

	var path: String = "res://assets/audio/music/%s.ogg" % track_name
	if not ResourceLoader.exists(path):
		path = "res://assets/audio/music/%s.mp3" % track_name
	if not ResourceLoader.exists(path):
		path = "res://assets/audio/music/%s.wav" % track_name
	if ResourceLoader.exists(path):
		if _music_player.playing:
			_fade_out_then_play(path)
		else:
			_music_player.stream = load(path)
			if _music_player.stream is AudioStreamOggVorbis:
				(_music_player.stream as AudioStreamOggVorbis).loop = true
			_music_player.volume_db = 0.0
			_music_player.play()
	else:
		push_warning("Missing production music asset: %s" % track_name)
		return

	music_changed.emit(track_name)


func _fade_out_then_play(new_path: String) -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_music_player, "volume_db", -40.0, MUSIC_FADE_DURATION)
	_fade_tween.tween_callback(func() -> void:
		_music_player.stream = load(new_path)
		if _music_player.stream is AudioStreamOggVorbis:
			(_music_player.stream as AudioStreamOggVorbis).loop = true
		_music_player.volume_db = 0.0
		_music_player.play()
	)


func stop_music() -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_music_player, "volume_db", -40.0, MUSIC_FADE_DURATION)
	_fade_tween.tween_callback(_music_player.stop)
	_current_music_track = ""


## ─── SFX ──────────────────────────────────────────────────────────
func _create_sfx_pool() -> void:
	for i in MAX_SFX_PLAYERS:
		var player := AudioStreamPlayer.new()
		player.name = "SFX_%d" % i
		player.bus = "SFX"
		add_child(player)
		_sfx_pool.append(player)


func play_sfx(sfx_name: String, bus_override: String = "SFX") -> void:
	var path: String = "res://assets/audio/sfx/%s.ogg" % sfx_name
	if not ResourceLoader.exists(path):
		path = "res://assets/audio/sfx/%s.wav" % sfx_name
	if not ResourceLoader.exists(path):
		path = "res://assets/audio/sfx/%s.mp3" % sfx_name

	if not ResourceLoader.exists(path):
		push_warning("Missing production SFX asset: %s" % sfx_name)
		return
	var player: AudioStreamPlayer = _get_available_sfx_player()
	player.bus = bus_override
	player.stream = load(path)
	player.play()


func _get_available_sfx_player() -> AudioStreamPlayer:
	# Try to find a non-playing player
	for i in MAX_SFX_PLAYERS:
		var idx: int = (_sfx_index + i) % MAX_SFX_PLAYERS
		if not _sfx_pool[idx].playing:
			_sfx_index = (idx + 1) % MAX_SFX_PLAYERS
			return _sfx_pool[idx]
	# All busy — steal the oldest
	var player: AudioStreamPlayer = _sfx_pool[_sfx_index]
	player.stop()
	_sfx_index = (_sfx_index + 1) % MAX_SFX_PLAYERS
	return player


## ─── Volume controls ──────────────────────────────────────────────
func set_master_volume(v: float) -> void:
	master_volume = v

func set_music_volume(v: float) -> void:
	music_volume = v

func set_sfx_volume(v: float) -> void:
	sfx_volume = v

func mute_all() -> void:
	is_muted = true
	_refresh_all_buses()

func unmute_all() -> void:
	is_muted = false
	_refresh_all_buses()

func respect_platform_mute(muted: bool) -> void:
	platform_mute_override = muted
	_refresh_all_buses()

func _refresh_all_buses() -> void:
	_apply_bus_volume("Master", master_volume)
	_apply_bus_volume("Music", music_volume)
	_apply_bus_volume("SFX", sfx_volume)
	_apply_bus_volume("UI", sfx_volume)
