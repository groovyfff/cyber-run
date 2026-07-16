## Character Select — Horizontal scroll of 6 character cards with unlock status.
extends Control

signal character_selected(character_id: String)
signal back_pressed

const COL_BG       := Color("#0a0a1a")
const COL_PANEL    := Color("#1a1a2e")
const COL_ACCENT   := Color("#00d4ff")
const COL_SECONDARY := Color("#7c3aed")
const COL_TEXT     := Color("#e0e0e0")
const COL_DIM      := Color("#808080")
const COL_AMBER    := Color("#ffa726")
const COL_LOCKED   := Color("#333344")

## Character data from CharacterRegistry
var _characters: Array[Dictionary] = []
var _registry := CharacterRegistry.new()

var _scroll_container: ScrollContainer
var _cards_container: HBoxContainer
var _selected_id: String = "kestrel_9"
var _preview_roots: Array[Node3D] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_selected_id = SaveManager.get_value("selected_character", "kestrel_9")
	_load_characters()
	_build_ui()


func _process(delta: float) -> void:
	for preview in _preview_roots:
		if is_instance_valid(preview):
			preview.rotation.y += delta * 0.35


func _load_characters() -> void:
	_characters.clear()
	for cd in _registry.get_all_characters():
		_characters.append({
			"id": cd.id,
			"name": cd.display_name.to_upper(),
			"color": cd.color_primary,
			"passive": cd.passive_ability_name + ": " + cd.passive_description,
			"active": cd.active_ability_name + ": " + cd.active_description,
			"cost": cd.unlock_cost,
			"level": SaveManager.get_value("character_levels", {}).get(cd.id, 1),
		})


## ─── Build UI ────────────────────────────────────────────────────
func _build_ui() -> void:
	# Background
	var bg := ColorRect.new()
	bg.color = COL_BG
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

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
	title.text = "   SELECT CHARACTER"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", COL_ACCENT)
	top.add_child(title)

	# Scroll container for cards
	_scroll_container = ScrollContainer.new()
	_scroll_container.offset_top = 80
	_scroll_container.offset_bottom = -20
	_scroll_container.offset_left = 20
	_scroll_container.offset_right = -20
	_scroll_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll_container.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll_container)
	_scroll_container.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_scroll_container.offset_top = 80
	_scroll_container.offset_bottom = -20
	_scroll_container.offset_left = 20
	_scroll_container.offset_right = -20

	_cards_container = HBoxContainer.new()
	_cards_container.add_theme_constant_override("separation", 20)
	_cards_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll_container.add_child(_cards_container)

	# Create character cards
	for char_data in _characters:
		_create_card(char_data)


func _create_card(data: Dictionary) -> void:
	var unlocked: bool = _is_unlocked(data["id"])

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(220, 380)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = COL_PANEL if unlocked else COL_LOCKED
	card_style.corner_radius_top_left = 12
	card_style.corner_radius_top_right = 12
	card_style.corner_radius_bottom_left = 12
	card_style.corner_radius_bottom_right = 12
	card_style.border_color = data["color"] if unlocked else COL_DIM.darkened(0.5)
	card_style.border_width_top = 2
	card_style.border_width_bottom = 2
	card_style.border_width_left = 1
	card_style.border_width_right = 1
	card_style.content_margin_left = 16
	card_style.content_margin_right = 16
	card_style.content_margin_top = 16
	card_style.content_margin_bottom = 16
	card.add_theme_stylebox_override("panel", card_style)
	_cards_container.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	var preview := _create_preview(str(data["id"]), unlocked)
	vbox.add_child(preview)

	# Character name
	var name_label := Label.new()
	name_label.text = data["name"]
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 20)
	name_label.add_theme_color_override("font_color", data["color"] if unlocked else COL_DIM)
	vbox.add_child(name_label)

	var level_label := Label.new()
	level_label.text = "LEVEL %d%s" % [int(data["level"]), "  /  SELECTED" if data["id"] == _selected_id else ""]
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_label.add_theme_font_size_override("font_size", 11)
	level_label.add_theme_color_override("font_color", COL_ACCENT if data["id"] == _selected_id else COL_DIM)
	vbox.add_child(level_label)

	# Passive ability
	var passive_header := Label.new()
	passive_header.text = "PASSIVE"
	passive_header.add_theme_font_size_override("font_size", 11)
	passive_header.add_theme_color_override("font_color", COL_DIM)
	vbox.add_child(passive_header)

	var passive_label := Label.new()
	passive_label.text = data["passive"]
	passive_label.add_theme_font_size_override("font_size", 13)
	passive_label.add_theme_color_override("font_color", COL_TEXT if unlocked else COL_DIM)
	passive_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(passive_label)

	# Active ability
	var active_header := Label.new()
	active_header.text = "ACTIVE"
	active_header.add_theme_font_size_override("font_size", 11)
	active_header.add_theme_color_override("font_color", COL_DIM)
	vbox.add_child(active_header)

	var active_label := Label.new()
	active_label.text = data["active"]
	active_label.add_theme_font_size_override("font_size", 13)
	active_label.add_theme_color_override("font_color", COL_TEXT if unlocked else COL_DIM)
	active_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(active_label)

	# Spacer
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	# Action button or lock status
	if unlocked:
		var select_btn := Button.new()
		select_btn.text = "SELECTED" if data["id"] == _selected_id else "SELECT"
		select_btn.disabled = data["id"] == _selected_id
		select_btn.custom_minimum_size = Vector2(180, 40)
		_style_accent_btn(select_btn, data["color"])
		select_btn.pressed.connect(func() -> void:
			_selected_id = data["id"]
			AudioManager.play_sfx("ui_click")
			character_selected.emit(data["id"])
			refresh_cards()
		)
		vbox.add_child(select_btn)
	else:
		var unlock_btn := Button.new()
		unlock_btn.text = "UNLOCK  %d SHARDS" % data["cost"]
		unlock_btn.disabled = int(SaveManager.get_value("aether_shards", 0)) < int(data["cost"])
		unlock_btn.custom_minimum_size = Vector2(180, 40)
		_style_accent_btn(unlock_btn, COL_AMBER)
		unlock_btn.pressed.connect(_unlock_character.bind(str(data["id"]), int(data["cost"])))
		vbox.add_child(unlock_btn)


func _create_preview(character_id: String, unlocked: bool) -> SubViewportContainer:
	var container := SubViewportContainer.new()
	container.custom_minimum_size = Vector2(188, 140)
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.modulate = Color.WHITE if unlocked else Color(0.7, 0.72, 0.78, 0.82)

	var viewport := SubViewport.new()
	viewport.size = Vector2i(376, 280)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)

	var world := Node3D.new()
	viewport.add_child(world)
	var rig := ModularHeroBuilder.build(character_id)
	rig.rotation.y = 0.15
	world.add_child(rig)
	_preview_roots.append(rig)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, -25, 0)
	light.light_energy = 1.4
	world.add_child(light)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-1.5, 1.4, 2.0)
	fill.light_color = Color(0.2, 0.75, 1.0)
	fill.omni_range = 6.0
	fill.light_energy = 2.0
	world.add_child(fill)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 1.05, 2.65)
	camera.look_at_from_position(camera.position, Vector3(0, 0.92, 0), Vector3.UP)
	camera.current = true
	world.add_child(camera)
	return container


func _unlock_character(character_id: String, cost: int) -> void:
	var shards := int(SaveManager.get_value("aether_shards", 0))
	if shards < cost:
		return
	var unlocked: Array = SaveManager.get_value("characters_unlocked", ["kestrel_9"])
	if character_id not in unlocked:
		unlocked.append(character_id)
	SaveManager.set_value("aether_shards", shards - cost)
	SaveManager.set_value("characters_unlocked", unlocked)
	_selected_id = character_id
	GameState.current_character = character_id
	SaveManager.set_value("selected_character", character_id)
	AudioManager.play_sfx("mission_select")
	character_selected.emit(character_id)
	refresh_cards()


## ─── Helpers ─────────────────────────────────────────────────────
func _is_unlocked(character_id: String) -> bool:
	if not SaveManager:
		return character_id == "kestrel_9"
	var unlocked: Array = SaveManager.get_value("characters_unlocked", ["kestrel_9"])
	return character_id in unlocked


func _style_btn(btn: Button, color: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(color.r, color.g, color.b, 0.15)
	normal.corner_radius_top_left = 6
	normal.corner_radius_top_right = 6
	normal.corner_radius_bottom_left = 6
	normal.corner_radius_bottom_right = 6
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	btn.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color(color.r, color.g, color.b, 0.3)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_color_override("font_color", color)
	btn.add_theme_color_override("font_hover_color", color.lightened(0.3))
	btn.add_theme_font_size_override("font_size", 16)


func _style_accent_btn(btn: Button, color: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = color.darkened(0.6)
	normal.corner_radius_top_left = 8
	normal.corner_radius_top_right = 8
	normal.corner_radius_bottom_left = 8
	normal.corner_radius_bottom_right = 8
	normal.border_color = color
	normal.border_width_bottom = 2
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	btn.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = color.darkened(0.4)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_font_size_override("font_size", 16)


func refresh_cards() -> void:
	_preview_roots.clear()
	for child in _cards_container.get_children():
		child.queue_free()
	for char_data in _characters:
		_create_card(char_data)
