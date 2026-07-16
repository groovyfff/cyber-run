## Character upgrades — responsive production menu.
extends Control

signal back_pressed
signal upgrade_purchased(stat_name: String, new_level: int)

const BG := Color("#090b1d")
const PANEL := Color("#171a32")
const CYAN := Color("#00d4ff")
const TEXT := Color("#e8ecff")
const DIM := Color("#8a93ad")
const AMBER := Color("#ffbd45")
const GREEN := Color("#52e391")
const MAX_LEVEL := 10
const COSTS: Array[int] = [50, 100, 175, 275, 400, 575, 800, 1100, 1500, 2000]
const STATS: Array[Dictionary] = [
	{"id": "speed", "name": "KINETIC DRIVE", "desc": "Higher running speed and faster lane response."},
	{"id": "jump", "name": "AERIAL CONTROL", "desc": "Stronger jump impulse and safer landings."},
	{"id": "ability", "name": "FILAMENT CORE", "desc": "Shorter active-ability recovery."},
]

var _character_id := "kestrel_9"
var _shards: Label
var _rows: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_character_id = str(SaveManager.get_value("selected_character", "kestrel_9"))
	_build()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	margin.add_child(column)

	var top := HBoxContainer.new()
	column.add_child(top)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(112, 48)
	back.pressed.connect(func(): back_pressed.emit())
	top.add_child(back)
	var title := Label.new()
	title.text = "   AETHERLINE UPGRADES"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", CYAN)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(title)
	_shards = Label.new()
	_shards.add_theme_font_size_override("font_size", 22)
	_shards.add_theme_color_override("font_color", AMBER)
	top.add_child(_shards)

	var registry := CharacterRegistry.new()
	var data := registry.get_character(_character_id)
	var hero_name: String = data.display_name if data else _character_id.capitalize()
	var hero := Label.new()
	hero.text = "%s  /  SHARED FIELD KIT" % hero_name.to_upper()
	hero.add_theme_font_size_override("font_size", 20)
	hero.add_theme_color_override("font_color", TEXT)
	hero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hero)

	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 14)
	_rows.size_flags_vertical = SIZE_EXPAND_FILL
	column.add_child(_rows)
	_rebuild()


func _rebuild() -> void:
	for child in _rows.get_children():
		child.queue_free()
	var shards := int(SaveManager.get_value("aether_shards", 0))
	_shards.text = "%d SHARDS" % shards
	for stat in STATS:
		_add_row(stat, shards)


func _add_row(stat: Dictionary, available: int) -> void:
	var levels: Dictionary = SaveManager.get_value("character_levels", {})
	var key := "%s_%s" % [_character_id, stat.id]
	var level := int(levels.get(key, 0))
	var panel := PanelContainer.new()
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.set_corner_radius_all(12)
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", style)
	_rows.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	panel.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(info)
	var name := Label.new()
	name.text = "%s  /  LEVEL %d" % [stat.name, level]
	name.add_theme_font_size_override("font_size", 20)
	name.add_theme_color_override("font_color", TEXT)
	info.add_child(name)
	var desc := Label.new()
	desc.text = stat.desc
	desc.add_theme_font_size_override("font_size", 15)
	desc.add_theme_color_override("font_color", DIM)
	info.add_child(desc)
	var pips := HBoxContainer.new()
	pips.add_theme_constant_override("separation", 5)
	info.add_child(pips)
	for i in MAX_LEVEL:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(24, 7)
		pip.color = GREEN if i < level else DIM.darkened(0.6)
		pips.add_child(pip)
	var action := Button.new()
	action.custom_minimum_size = Vector2(160, 54)
	if level >= MAX_LEVEL:
		action.text = "MAX LEVEL"
		action.disabled = true
	else:
		var cost := COSTS[level]
		action.text = "UPGRADE  %d" % cost
		action.disabled = available < cost
		action.pressed.connect(_purchase.bind(str(stat.id), cost))
	row.add_child(action)


func _purchase(stat_id: String, cost: int) -> void:
	var shards := int(SaveManager.get_value("aether_shards", 0))
	if shards < cost:
		return
	var levels: Dictionary = SaveManager.get_value("character_levels", {})
	var key := "%s_%s" % [_character_id, stat_id]
	var level := int(levels.get(key, 0)) + 1
	levels[key] = level
	SaveManager.set_value("aether_shards", shards - cost)
	SaveManager.set_value("character_levels", levels)
	upgrade_purchased.emit(stat_id, level)
	_rebuild()
