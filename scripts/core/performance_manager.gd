## performance_manager.gd — Dynamic performance scaling singleton (Autoload)
## Monitors FPS history and auto-adjusts quality for smooth gameplay.
extends Node

# ---------------------------------------------------------------------------
# Enums
# ---------------------------------------------------------------------------
enum QualityLevel {
	LOW    = 0,
	MEDIUM = 1,
	HIGH   = 2,
}

# ---------------------------------------------------------------------------
# Signals
# ---------------------------------------------------------------------------
signal quality_changed(new_level: QualityLevel)

# ---------------------------------------------------------------------------
# Properties
# ---------------------------------------------------------------------------
var quality_level: QualityLevel = QualityLevel.MEDIUM

## Rolling frame-time samples (seconds).
var _frame_times: Array[float] = []
const SAMPLE_COUNT: int = 60
const LOW_FPS_THRESHOLD: float = 28.0
const HIGH_FPS_THRESHOLD: float = 55.0
const AUTO_ADJUST_INTERVAL: float = 3.0
var _adjust_timer: float = 0.0
var _auto_adjust_enabled: bool = true

## Cached FPS for external queries.
var current_fps: float = 60.0
var last_snapshot: Dictionary = {}
var _session_times_ms: Array[float] = []
var _second_fps: Array[float] = []
var _bucket_time := 0.0
var _bucket_frames := 0
var _session_elapsed := 0.0
var _snapshot_printed := false


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	# Track frame times
	_frame_times.append(delta)
	if _frame_times.size() > SAMPLE_COUNT:
		_frame_times.remove_at(0)

	current_fps = 1.0 / maxf(delta, 0.0001)
	if GameState.current_state == GameState.State.GAMEPLAY:
		_record_session_frame(delta)

	# Auto-adjust on interval
	if _auto_adjust_enabled:
		_adjust_timer += delta
		if _adjust_timer >= AUTO_ADJUST_INTERVAL:
			_adjust_timer = 0.0
			auto_adjust()


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------
func get_quality_level() -> QualityLevel:
	return quality_level


func set_quality_level(level: QualityLevel) -> void:
	if level == quality_level:
		return
	quality_level = level
	_apply_quality_settings()
	quality_changed.emit(quality_level)


func auto_adjust() -> void:
	# Do not promote quality during boot before real frame samples exist.
	if _frame_times.size() < 30:
		return
	var avg_fps := _average_fps()
	if avg_fps < LOW_FPS_THRESHOLD and quality_level > QualityLevel.LOW:
		set_quality_level((quality_level - 1) as QualityLevel)
	elif avg_fps > HIGH_FPS_THRESHOLD and quality_level < QualityLevel.HIGH:
		set_quality_level((quality_level + 1) as QualityLevel)


func get_particle_multiplier() -> float:
	match quality_level:
		QualityLevel.LOW:    return 0.25
		QualityLevel.MEDIUM: return 0.6
		QualityLevel.HIGH:   return 1.0
	return 1.0


func get_shadow_distance() -> float:
	match quality_level:
		QualityLevel.LOW:    return 20.0
		QualityLevel.MEDIUM: return 40.0
		QualityLevel.HIGH:   return 80.0
	return 40.0


func get_enemy_cap() -> int:
	match quality_level:
		QualityLevel.LOW:    return 4
		QualityLevel.MEDIUM: return 8
		QualityLevel.HIGH:   return 12
	return 8


func start_session() -> void:
	_session_times_ms.clear()
	_second_fps.clear()
	_bucket_time = 0.0
	_bucket_frames = 0
	_session_elapsed = 0.0
	_snapshot_printed = false
	last_snapshot = {}


func capture_snapshot() -> Dictionary:
	if _session_times_ms.is_empty():
		return {}
	var sorted := _session_times_ms.duplicate()
	sorted.sort()
	var sum_ms := 0.0
	var over_33 := 0
	var over_50 := 0
	for ms in _session_times_ms:
		sum_ms += ms
		if ms > 33.3: over_33 += 1
		if ms > 50.0: over_50 += 1
	var min_second_fps := current_fps
	for fps in _second_fps:
		min_second_fps = minf(min_second_fps, fps)
	last_snapshot = {
		"duration_s": snappedf(_session_elapsed, 0.01),
		"average_fps": snappedf(1000.0 / maxf(sum_ms / _session_times_ms.size(), 0.001), 0.1),
		"minimum_one_second_fps": snappedf(min_second_fps, 0.1),
		"median_frame_ms": snappedf(_percentile(sorted, 0.50), 0.01),
		"p95_frame_ms": snappedf(_percentile(sorted, 0.95), 0.01),
		"p99_frame_ms": snappedf(_percentile(sorted, 0.99), 0.01),
		"maximum_frame_ms": snappedf(sorted[-1], 0.01),
		"frames_over_33_3_ms": over_33,
		"frames_over_50_ms": over_50,
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"object_count": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"active_enemies": get_tree().get_nodes_in_group("active_enemies").size(),
		"memory_mb": snappedf(float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0, 0.01),
	}
	return last_snapshot.duplicate(true)


func _record_session_frame(delta: float) -> void:
	var ms := delta * 1000.0
	_session_times_ms.append(ms)
	if _session_times_ms.size() > 18000:
		_session_times_ms.remove_at(0)
	_bucket_time += delta
	_bucket_frames += 1
	_session_elapsed += delta
	if _bucket_time >= 1.0:
		_second_fps.append(float(_bucket_frames) / _bucket_time)
		_bucket_time = 0.0
		_bucket_frames = 0
	if _session_elapsed >= 60.0 and not _snapshot_printed:
		_snapshot_printed = true
		print("PERFORMANCE_SNAPSHOT ", JSON.stringify(capture_snapshot()))


func _percentile(sorted: Array[float], ratio: float) -> float:
	if sorted.is_empty():
		return 0.0
	return sorted[clampi(int(ceil((sorted.size() - 1) * ratio)), 0, sorted.size() - 1)]


# ---------------------------------------------------------------------------
# Internal
# ---------------------------------------------------------------------------
func _average_fps() -> float:
	if _frame_times.is_empty():
		return 60.0
	var total: float = 0.0
	for ft: float in _frame_times:
		total += ft
	return float(_frame_times.size()) / maxf(total, 0.0001)


func _apply_quality_settings() -> void:
	var vp := get_viewport()
	if vp == null:
		return

	match quality_level:
		QualityLevel.LOW:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		QualityLevel.MEDIUM:
			vp.msaa_3d = Viewport.MSAA_2X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		QualityLevel.HIGH:
			vp.msaa_3d = Viewport.MSAA_4X
			# FXAA is unsupported by the Compatibility renderer used by WebGL.
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
