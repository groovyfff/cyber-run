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
