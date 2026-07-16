## HUD — In-game heads-up display.
## Shows score, shards, flow meter, speed, combo counter, objectives, and pause.
extends CanvasLayer

signal pause_requested

# ─── Flow tier colors ─────────────────────────────────────────────
const FLOW_STABLE    := Color("#4a9eff")
const FLOW_CHARGED   := Color("#ffa726")
const FLOW_OVERDRIVE := Color("#e040fb")
const FLOW_RIFTSTATE := Color("#00e5ff")

const COL_BG     := Color("#0a0a1a")
const COL_PANEL  := Color("#1a1a2e")
const COL_ACCENT := Color("#00d4ff")
const COL_TEXT   := Color("#e0e0e0")
const COL_DIM    := Color("#808080")
const COL_AMBER  := Color("#ffa726")

# ─── Node references ─────────────────────────────────────────────
var _score_label: Label
var _shards_label: Label
var _health_label: Label
var _flow_bar: ColorRect
var _flow_bg: ColorRect
var _flow_tier_label: Label
var _speed_label: Label
var _combo_label: Label
var _objective_label: Label
var _pause_btn: Button
var _boss_panel: PanelContainer
var _boss_name: Label
var _boss_phase: Label
var _boss_health: ProgressBar
var _ability_label: Label

# State
var _displayed_score: int = 0
var _target_score: int = 0
var _score_tween: Tween

var _current_flow: float = 0.0
var _flow_tier: int = 0  # 0=Stable, 1=Charged, 2=Overdrive, 3=Riftstate


func _ready() -> void:
	layer = 10
	_build_ui()


func _process(delta: float) -> void:
	# Smooth score counter
	if _displayed_score != _target_score:
		var diff: int = _target_score - _displayed_score
		var step: int = maxi(1, int(abs(diff) * delta * 8.0))
		if diff > 0:
			_displayed_score = mini(_displayed_score + step, _target_score)
		else:
			_displayed_score = maxi(_displayed_score - step, _target_score)
		_score_label.text = _format_score(_displayed_score)


## ─── Build UI ────────────────────────────────────────────────────
func _build_ui() -> void:
	var root := Control.new()
	root.name = "HUDRoot"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_build_top_bar(root)
	_build_flow_meter(root)
	_build_speed_indicator(root)
	_build_combo_counter(root)
	_build_objective(root)
	_build_boss_meter(root)
	_build_ability_notice(root)


func _build_ability_notice(parent: Control) -> void:
	_ability_label = Label.new()
	_ability_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ability_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_ability_label.position = Vector2(-220, -110)
	_ability_label.custom_minimum_size = Vector2(440, 42)
	_ability_label.add_theme_font_size_override("font_size", 24)
	_ability_label.add_theme_color_override("font_color", COL_AMBER)
	_ability_label.modulate.a = 0.0
	parent.add_child(_ability_label)


func _build_top_bar(parent: Control) -> void:
	# ─── Score (top-center) ───
	_score_label = Label.new()
	_score_label.text = "0"
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_score_label.position = Vector2(-100, 12)
	_score_label.custom_minimum_size = Vector2(200, 40)
	_score_label.add_theme_font_size_override("font_size", 32)
	_score_label.add_theme_color_override("font_color", COL_TEXT)
	parent.add_child(_score_label)

	# ─── Shards (top-left) ───
	var shards_container := HBoxContainer.new()
	shards_container.set_anchors_preset(Control.PRESET_TOP_LEFT)
	shards_container.position = Vector2(16, 12)
	parent.add_child(shards_container)

	var shard_icon := ColorRect.new()
	shard_icon.color = COL_ACCENT
	shard_icon.custom_minimum_size = Vector2(20, 20)
	shards_container.add_child(shard_icon)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(8, 0)
	shards_container.add_child(spacer)

	_shards_label = Label.new()
	_shards_label.text = "0"
	_shards_label.add_theme_font_size_override("font_size", 22)
	_shards_label.add_theme_color_override("font_color", COL_ACCENT)
	shards_container.add_child(_shards_label)
	var health_space := Control.new()
	health_space.custom_minimum_size.x = 18
	shards_container.add_child(health_space)
	_health_label = Label.new()
	_health_label.text = "INTEGRITY 5/5"
	_health_label.add_theme_font_size_override("font_size", 16)
	_health_label.add_theme_color_override("font_color", Color("#52e391"))
	shards_container.add_child(_health_label)

	# ─── Pause button (top-right) ───
	_pause_btn = Button.new()
	_pause_btn.text = "PAUSE"
	_pause_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_pause_btn.position = Vector2(-60, 8)
	_pause_btn.custom_minimum_size = Vector2(48, 48)
	_pause_btn.add_theme_font_size_override("font_size", 20)
	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = COL_PANEL
	btn_style.bg_color.a = 0.7
	btn_style.corner_radius_top_left = 8
	btn_style.corner_radius_top_right = 8
	btn_style.corner_radius_bottom_left = 8
	btn_style.corner_radius_bottom_right = 8
	_pause_btn.add_theme_stylebox_override("normal", btn_style)
	var btn_hover := btn_style.duplicate()
	btn_hover.bg_color = COL_ACCENT.darkened(0.5)
	_pause_btn.add_theme_stylebox_override("hover", btn_hover)
	_pause_btn.pressed.connect(func() -> void: pause_requested.emit())
	parent.add_child(_pause_btn)


func _build_flow_meter(parent: Control) -> void:
	# Background bar on left side
	_flow_bg = ColorRect.new()
	_flow_bg.color = COL_PANEL
	_flow_bg.color.a = 0.6
	_flow_bg.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_flow_bg.position = Vector2(16, -100)
	_flow_bg.size = Vector2(24, 200)
	parent.add_child(_flow_bg)

	# Filled portion (bottom-aligned inside bg)
	_flow_bar = ColorRect.new()
	_flow_bar.color = FLOW_STABLE
	_flow_bar.position = Vector2(0, 200)
	_flow_bar.size = Vector2(24, 0)
	_flow_bg.add_child(_flow_bar)

	# Tier label
	_flow_tier_label = Label.new()
	_flow_tier_label.text = "STABLE"
	_flow_tier_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_flow_tier_label.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_flow_tier_label.position = Vector2(48, 80)
	_flow_tier_label.add_theme_font_size_override("font_size", 14)
	_flow_tier_label.add_theme_color_override("font_color", FLOW_STABLE)
	parent.add_child(_flow_tier_label)


func _build_speed_indicator(parent: Control) -> void:
	_speed_label = Label.new()
	_speed_label.text = "0 km/h"
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_speed_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_speed_label.position = Vector2(-140, -50)
	_speed_label.custom_minimum_size = Vector2(120, 30)
	_speed_label.add_theme_font_size_override("font_size", 18)
	_speed_label.add_theme_color_override("font_color", COL_DIM)
	parent.add_child(_speed_label)


func _build_combo_counter(parent: Control) -> void:
	_combo_label = Label.new()
	_combo_label.text = ""
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_label.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_combo_label.position = Vector2(-140, -20)
	_combo_label.custom_minimum_size = Vector2(120, 40)
	_combo_label.add_theme_font_size_override("font_size", 28)
	_combo_label.add_theme_color_override("font_color", COL_AMBER)
	parent.add_child(_combo_label)


func _build_objective(parent: Control) -> void:
	_objective_label = Label.new()
	_objective_label.text = ""
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_objective_label.position = Vector2(-200, 56)
	_objective_label.custom_minimum_size = Vector2(400, 30)
	_objective_label.add_theme_font_size_override("font_size", 16)
	_objective_label.add_theme_color_override("font_color", COL_DIM)
	parent.add_child(_objective_label)


func _build_boss_meter(parent: Control) -> void:
	_boss_panel = PanelContainer.new()
	_boss_panel.visible = false
	_boss_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_panel.position = Vector2(-240, 92)
	_boss_panel.custom_minimum_size = Vector2(480, 66)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.04, 0.1, 0.9)
	style.border_color = Color("#ff526b")
	style.border_width_bottom = 2
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	_boss_panel.add_theme_stylebox_override("panel", style)
	parent.add_child(_boss_panel)
	var column := VBoxContainer.new()
	_boss_panel.add_child(column)
	var row := HBoxContainer.new()
	column.add_child(row)
	_boss_name = Label.new()
	_boss_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_name.add_theme_font_size_override("font_size", 17)
	_boss_name.add_theme_color_override("font_color", Color("#ff8292"))
	row.add_child(_boss_name)
	_boss_phase = Label.new()
	_boss_phase.add_theme_font_size_override("font_size", 14)
	_boss_phase.add_theme_color_override("font_color", COL_DIM)
	row.add_child(_boss_phase)
	_boss_health = ProgressBar.new()
	_boss_health.show_percentage = false
	_boss_health.custom_minimum_size = Vector2(0, 13)
	column.add_child(_boss_health)


## ─── Public API ──────────────────────────────────────────────────
func update_score(score: int) -> void:
	_target_score = score


func update_shards(count: int) -> void:
	_shards_label.text = str(count)


func update_health(current: int, maximum: int) -> void:
	_health_label.text = "INTEGRITY %d/%d" % [current, maximum]
	_health_label.add_theme_color_override("font_color", Color("#52e391") if current > 2 else Color("#ff526b"))


func update_flow(value: float, tier: int) -> void:
	_current_flow = clampf(value, 0.0, 1.0)
	_flow_tier = tier

	# Resize bar (grows upward)
	var bar_height: float = _flow_bg.size.y * _current_flow
	_flow_bar.size.y = bar_height
	_flow_bar.position.y = _flow_bg.size.y - bar_height

	# Color by tier
	var tier_color: Color
	var tier_name: String
	match tier:
		0:
			tier_color = FLOW_STABLE
			tier_name = "STABLE"
		1:
			tier_color = FLOW_CHARGED
			tier_name = "CHARGED"
		2:
			tier_color = FLOW_OVERDRIVE
			tier_name = "OVERDRIVE"
		3:
			tier_color = FLOW_RIFTSTATE
			tier_name = "RIFTSTATE"
		_:
			tier_color = FLOW_STABLE
			tier_name = "STABLE"

	_flow_bar.color = tier_color
	_flow_tier_label.text = tier_name
	_flow_tier_label.add_theme_color_override("font_color", tier_color)


func update_speed(speed: float) -> void:
	_speed_label.text = "%d km/h" % int(speed)


func update_combo(count: int) -> void:
	if count <= 1:
		_combo_label.text = ""
	else:
		_combo_label.text = "x%d" % count
		# Quick pop animation
		var tw := create_tween()
		_combo_label.scale = Vector2(1.3, 1.3)
		tw.tween_property(_combo_label, "scale", Vector2.ONE, 0.2).set_ease(Tween.EASE_OUT)


func update_objective(text: String) -> void:
	_objective_label.text = text


func show_boss(name: String, maximum: float) -> void:
	_boss_panel.visible = true
	_boss_name.text = name.to_upper()
	_boss_phase.text = "APPROACH"
	_boss_health.max_value = maximum
	_boss_health.value = maximum


func update_boss_health(current: float, maximum: float) -> void:
	_boss_health.max_value = maximum
	_boss_health.value = current


func update_boss_phase(phase: int) -> void:
	_boss_phase.text = "PHASE %d / 3" % clampi(phase, 1, 3)


func hide_boss() -> void:
	_boss_panel.visible = false


func show_ability(ability_name: String) -> void:
	_ability_label.text = "ABILITY  /  " + ability_name
	_ability_label.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(1.0)
	tween.tween_property(_ability_label, "modulate:a", 0.0, 0.45)


func _format_score(score: int) -> String:
	var s: String = str(score)
	var result: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			result = "," + result
		result = s[i] + result
		count += 1
	return result
