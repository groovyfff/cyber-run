## Procedural audio bank — generates simple original SFX/music at runtime.
extends RefCounted
class_name ProceduralAudioBank

static var _cache: Dictionary = {}


static func get_stream(name: String) -> AudioStream:
	if _cache.has(name):
		return _cache[name]
	var stream: AudioStream = null
	match name:
		"ui_click", "ui_hover":
			stream = _tone(880.0, 0.05, 0.3)
		"collect":
			stream = _tone(1320.0, 0.08, 0.4)
		"attack", "attack_miss":
			stream = _tone(220.0, 0.06, 0.35)
		"hit":
			stream = _tone(110.0, 0.12, 0.5)
		"perfect_dodge":
			stream = _chord([660.0, 990.0], 0.1, 0.45)
		"jump":
			stream = _sweep(400.0, 900.0, 0.12, 0.35)
		"slide":
			stream = _sweep(300.0, 150.0, 0.15, 0.3)
		"land_soft":
			stream = _tone(180.0, 0.08, 0.25)
		"land_hard":
			stream = _chord([120.0, 90.0], 0.15, 0.4)
		"filament_launch", "filament_attach":
			stream = _sweep(600.0, 1200.0, 0.1, 0.35)
		"flow_up":
			stream = _chord([523.0, 659.0, 784.0], 0.2, 0.35)
		"mission_success":
			stream = _chord([440.0, 554.0, 659.0], 0.5, 0.45)
		"mission_fail":
			stream = _sweep(400.0, 120.0, 0.4, 0.4)
		"boss_phase":
			stream = _chord([220.0, 277.0, 330.0], 0.35, 0.5)
		"boss_defeat":
			stream = _chord([330.0, 440.0, 550.0], 0.4, 0.6)
		"district_1", "district_2", "district_3", "endless_run":
			stream = _music_loop(name)
		_:
			stream = _tone(440.0, 0.05, 0.2)
	_cache[name] = stream
	return stream


static func _tone(freq: float, duration: float, volume: float) -> AudioStreamWAV:
	var sample_rate := 22050
	var count := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / float(sample_rate)
		var env := 1.0 - (t / duration)
		var sample := sin(t * freq * TAU) * volume * env
		var s16 := int(clampf(sample * 32767.0, -32767.0, 32767.0))
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav


static func _sweep(freq_start: float, freq_end: float, duration: float, volume: float) -> AudioStreamWAV:
	var sample_rate := 22050
	var count := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / float(sample_rate)
		var f := lerpf(freq_start, freq_end, t / duration)
		var env := 1.0 - (t / duration)
		var sample := sin(t * f * TAU) * volume * env
		var s16 := int(clampf(sample * 32767.0, -32767.0, 32767.0))
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav


static func _chord(freqs: Array, duration: float, volume: float) -> AudioStreamWAV:
	var sample_rate := 22050
	var count := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / float(sample_rate)
		var env := 1.0 - (t / duration)
		var sample := 0.0
		for f in freqs:
			sample += sin(t * float(f) * TAU)
		sample = (sample / freqs.size()) * volume * env
		var s16 := int(clampf(sample * 32767.0, -32767.0, 32767.0))
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav


static func _music_loop(track: String) -> AudioStreamWAV:
	var base_freq := 220.0
	match track:
		"district_2": base_freq = 196.0
		"district_3": base_freq = 165.0
		"endless_run": base_freq = 246.94
	var sample_rate := 22050
	var duration := 4.0
	var count := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / float(sample_rate)
		var beat := fmod(t, 0.5)
		var kick := 1.0 if beat < 0.05 else 0.0
		var bass := sin(t * base_freq * TAU) * 0.25
		var lead := sin(t * base_freq * 2.0 * TAU + sin(t * 3.0)) * 0.12
		var sample := (bass + lead + kick * 0.4) * 0.7
		var s16 := int(clampf(sample * 32767.0, -32767.0, 32767.0))
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return wav
