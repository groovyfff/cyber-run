## Upgrade Screen — Character stat upgrades with shard costs.
extends Control

signal back_pressed
signal upgrade_purchased(stat_name: String, new_level: int)

const COL_BG       := Color("#0a0a1a")
const COL_PANEL    := Color("#1a1a2e")
const COL_ACCENT   := Color("#00d4ff")
const COL_SECONDARY := Color("#7c3aed")
const COL_TEXT     := Color("#e0e0e0")
const COL_DIM      := Color("#808080")
const COL_AMBER    := Color("#ffa726")
const COL_GREEN    := Color("#4caf50")

const MAX_LEVEL: int = 10
const UPGRADE_COSTS: Array[int] = [100, 200, 350, 500, 750, 1000, 1500, 2000, 3000, 5000]

var _character_id: String = "kestrel_9"
var _character_name: String = "KESTREL-9"
var _character_color: Color = COL_ACCENT

var _shards_label: Label
var _stats_container: VBoxContainer

## Stat definitions
var _stats: Array[Dictionary] = [
	{"id": "speed", "name": "SPEED", "desc": "Movement speed bonus", "icon": "→"},
	{"id": "jump", "name": "JUMP POWER", "desc": "Jump height bonus", "icon": "↑"},
	{"id": "ability", "name": "ABILITY", "desc": "Ability cooldown reduction", "icon": "★"},
]


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_build_ui()


## ─── Build UI ────────────────────────────────────────────────────
func _build_ui() -> void:
	# Background
	var bg := ColorRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.color = COL_BG
	add_child(bg)

	# Top bar
	var top := HBoxContainer.new()
	top.set_anchors_preset(PRESET_TOP_WIDE)
	top.position = Vector2(16, 16)
	top.custom_minimum_size = Vector2(0, 50)
	add_child(top)

	var back_btn := Button.new()
	back_btn.text = "← BACK"
	back_btn.custom_minimum_size = Vector2(100, 40)
	_style_btn(back_btn, COL_DIM)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		back_pressed.emit()
	)
	top.add_child(back_btn)

	var title := Label.new()
	title.text = "   UPGRADES"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", COL_ACCENT)
	top.add_child(title)

	# Shards display
	var shards_container := HBoxContainer.new()
	shards_container.set_anchors_preset(PRESET_TOP_RIGHT)
	shards_container.position = Vector2(-180, 24)
	add_child(shards_container)

	var shard_icon := ColorRect.new()
	shard_icon.color = COL_ACCENT
	shard_icon.custom_minimum_size = Vector2(16, 16)
	shards_container.add_child(shard_icon)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(8, 0)
	shards_container.add_child(spacer)

	_shards_label = Label.new()
	_shards_label.text = "0"
	_shards_label.add_theme_font_size_override("font_size", 22)
	_shards_label.add_theme_color_override("font_color", COL_ACCENT)
	shards_container.add_child(_shards_label)

	# Character info
	var char_panel := PanelContainer.new()
	char_panel.set_anchors_preset(PRESET_CENTER_TOP)
	char_panel.position = Vector2(-200, 80)
	char_panel.custom_minimum_size = Vector2(400, 80)
	var cp_style := StyleBoxFlat.new()
	cp_style.bg_color = COL_PANEL
	cp_style.corner_radius_top_left = 12
	cp_style.corner_radius_top_right = 12
	cp_style.corner_radius_bottom_left = 12
	cp_style.corner_radius_bottom_right = 12
	cp_style.border_color = _character_color
	cp_style.border_width_left = 3
	cp_style.content_margin_left = 20
	cp_style.content_margin_right = 20
	cp_style.content_margin_top = 16
	cp_style.content_margin_bottom = 16
	char_panel.add_theme_stylebox_override("panel", cp_style)
	add_child(char_panel)

	var char_hbox := HBoxContainer.new()
	char_hbox.add_theme_constant_override("separation", 16)
	char_panel.add_child(char_hbox)

	var color_preview := ColorRect.new()
	color_preview.custom_minimum_size = Vector2(48, 48)
	color_preview.color = _character_color
	char_hbox.add_child(color_preview)

	var char_name := Label.new()
	char_name.name = "CharName"
	char_name.text = _character_name
	char_name.add_theme_font_size_override("font_size", 24)
	char_name.add_theme_color_override("font_color", _character_color)
	char_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	char_hbox.add_child(char_name)

	# Stats container
	_stats_container = VBoxContainer.new()
	_stats_container.set_anchors_preset(PRESET_CENTER)
	_stats_container.position = Vector2(-220, -60)
	_stats_container.custom_minimum_size = Vector2(440, 0)
	_stats_container.add_theme_constant_override("separation", 16)
	add_child(_stats_container)

	_rebuild_stats()


func _rebuild_stats() -> void:
	for child in _stats_container.get_children():
		child.queue_free()

	var current_shards: int = 0
	if SaveManager:
		current_shards = SaveManager.get_value("aether_shards", 0)
	_shards_label.text = str(current_shards)

	for stat in _stats:
		_create_stat_row(stat, current_shards)


func _create_stat_row(stat: Dictionary, available_shards: int) -> void:
	var level: int = _get_stat_level(stat["id"])

	var panel := PanelContainer.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = COL_PANEL
	ps.corner_radius_top_left = 10
	ps.corner_radius_top_right = 10
	ps.corner_radius_bottom_left = 10
	ps.corner_radius_bottom_right = 10
	ps.content_margin_left = 20
	ps.content_margin_right = 20
	ps.content_margin_top = 16
	ps.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", ps)
	_stats_container.add_child(panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)
	panel.add_child(hbox)

	# Icon
	var icon_label := Label.new()
	icon_label.text = stat["icon"]
	icon_label.add_theme_font_size_override("font_size", 28)
	icon_label.add_theme_color_override("font_color", COL_ACCENT)
	icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hbox.add_child(icon_label)

	# Info
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	hbox.add_child(info)

	var name_label := Label.new()
	name_label.text = "%s  (Lv.%d)" % [stat["name"], level]
	name_label.add_theme_font_size_override("font_size", 18)
	name_label.add_theme_color_override("font_color", COL_TEXT)
	info.add_child(name_label)

	var desc_label := Label.new()
	desc_label.text = stat["desc"]
	desc_label.add_theme_font_size_override("font_size", 13)
	desc_label.add_theme_color_override("font_color", COL_DIM)
	info.add_child(desc_label)

	# Level pips
	var pips := HBoxContainer.new()
	pips.add_theme_constant_override("separation", 3)
	info.add_child(pips)
	for i in MAX_LEVEL:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(16, 6)
		pip.color = COL_GREEN if i < level else COL_DIM.darkened(0.5)
		pips.add_child(pip)

	# Upgrade button or maxed
	if level >= MAX_LEVEL:
		var maxed := Label.new()
		maxed.text = "MAX"
		maxed.add_theme_font_size_override("font_size", 18)
		maxed.add_theme_color_override("font_color", COL_GREEN)
		maxed.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hbox.add_child(maxed)
	else:
		var cost: int = UPGRADE_COSTS[level] if level < UPGRADE_COSTS.size() else 9999
		var can_afford: bool = available_shards >= cost

		var upgrade_vbox := VBoxContainer.new()
		upgrade_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		hbox.add_child(upgrade_vbox)

		var cost_label := Label.new()
		cost_label.text = "%d" % cost
		cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cost_label.add_theme_font_size_override("font_size", 14)
		cost_label.add_theme_color_override("font_color", COL_AMBER if can_afford else COL_RED)
		upgrade_vbox.add_child(cost_label)

		var upgrade_btn := Button.new()
		upgrade_btn.text = "UPGRADE"
		upgrade_btn.custom_minimum_size = Vector2(100, 36)
		upgrade_btn.disabled = not can_afford
		if can_afford:
			_style_accent_btn(upgrade_btn)
		else:
			_style_btn(upgrade_btn, COL_DIM)
		var stat_id: String = stat["id"]
		upgrade_btn.pressed.connect(func() -> void:
			_purchase_upgrade(stat_id, cost)
		)
		upgrade_vbox.add_child(upgrade_btn)


func _purchase_upgrade(stat_id: String, cost: int) -> void:
	if not SaveManager:
		return
	var shards: int = SaveManager.get_value("aether_shards", 0)
	if shards < cost:
		return
	SaveManager.set_value("aether_shards", shards - cost)

	var levels: Dictionary = SaveManager.get_value("character_levels", {})
	var key: String = "%s_%s" % [_character_id, stat_id]
	var current: int = levels.get(key, 0)
	levels[key] = current + 1
	SaveManager.set_value("character_levels", levels)
	SaveManager.save_game()

	AudioManager.play_sfx("ui_click")
	upgrade_purchased.emit(stat_id, current + 1)
	_rebuild_stats()


## ─── Helpers ─────────────────────────────────────────────────────
func set_character(char_id: String, char_name: String, color: Color) -> void:
	_character_id = char_id
	_character_name = char_name
	_character_color = color
	var char_lbl := find_child("CharName") as Label
	if char_lbl:
		char_lbl.text = char_name
		char_lbl.add_theme_color_override("font_color", color)
	_rebuild_stats()


func _get_stat_level(stat_id: String) -> int:
	if not SaveManager:
		return 0
	var levels: Dictionary = SaveManager.get_value("character_levels", {})
	var key: String = "%s_%s" % [_character_id, stat_id]
	return levels.get(key, 0)


func _style_btn(btn: Button, color: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(color.r, color.g, color.b, 0.15)
	normal.corner_radius_top_left = 6
	normal.corner_radius_top_right = 6
	normal.corner_radius_bottom_left = 6
	normal.corner_radius_bottom_right = 6
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	btn.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color(color.r, color.g, color.b, 0.3)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_color_override("font_color", color)
	btn.add_theme_font_size_override("font_size", 14)


func _style_accent_btn(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = COL_ACCENT.darkened(0.6)
	normal.corner_radius_top_left = 6
	normal.corner_radius_top_right = 6
	normal.corner_radius_bottom_left = 6
	normal.corner_radius_bottom_right = 6
	normal.border_color = COL_ACCENT
	normal.border_width_bottom = 2
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	btn.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = COL_ACCENT.darkened(0.4)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_font_size_override("font_size", 14)
