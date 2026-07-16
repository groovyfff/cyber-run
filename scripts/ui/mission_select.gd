## Mission Select — Scrollable mission list with 12 campaign + 3 boss missions.
extends Control

signal mission_selected(mission_id: String)
signal back_pressed

const COL_BG       := Color("#0a0a1a")
const COL_PANEL    := Color("#1a1a2e")
const COL_ACCENT   := Color("#00d4ff")
const COL_SECONDARY := Color("#7c3aed")
const COL_TEXT     := Color("#e0e0e0")
const COL_DIM      := Color("#808080")
const COL_AMBER    := Color("#ffa726")
const COL_RED      := Color("#ff4444")
const COL_GREEN    := Color("#4caf50")
const COL_LOCKED   := Color("#333344")

const MissionDataScript := preload("res://scripts/gameplay/mission_data.gd")
var _missions: Array[Dictionary] = []

var _grid: GridContainer


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_load_missions()
	_build_ui()


func _load_missions() -> void:
	_missions.clear()
	var num := 0
	for m in MissionManager.missions:
		var is_boss: bool = m.get("is_boss", false)
		if not is_boss:
			num += 1
		_missions.append({
			"id": m.get("id", ""),
			"num": 0 if is_boss else num,
			"name": ("BOSS: " + m.get("name", "")) if is_boss else m.get("name", ""),
			"district": MissionDataScript.get_district_name(m.get("district", 0)),
			"difficulty": m.get("difficulty", 1),
			"boss": is_boss,
		})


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
	title.text = "   MISSIONS"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", COL_ACCENT)
	top.add_child(title)

	# Scroll container
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(PRESET_FULL_RECT)
	scroll.offset_top = 80
	scroll.offset_bottom = -16
	scroll.offset_left = 16
	scroll.offset_right = -16
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 16)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_grid)

	# Create mission entries
	for mission in _missions:
		_create_mission_entry(mission)


func _create_mission_entry(data: Dictionary) -> void:
	var completed: bool = _is_completed(data["id"])
	var unlocked: bool = _is_unlocked(data["id"])

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(380, 100)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = COL_PANEL if unlocked else COL_LOCKED
	card_style.corner_radius_top_left = 10
	card_style.corner_radius_top_right = 10
	card_style.corner_radius_bottom_left = 10
	card_style.corner_radius_bottom_right = 10
	card_style.content_margin_left = 16
	card_style.content_margin_right = 16
	card_style.content_margin_top = 12
	card_style.content_margin_bottom = 12
	if data["boss"]:
		card_style.border_color = COL_RED if unlocked else COL_DIM.darkened(0.5)
		card_style.border_width_left = 3
	elif completed:
		card_style.border_color = COL_GREEN
		card_style.border_width_left = 3
	card.add_theme_stylebox_override("panel", card_style)
	_grid.add_child(card)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	card.add_child(hbox)

	# Mission number / icon
	var num_panel := PanelContainer.new()
	num_panel.custom_minimum_size = Vector2(50, 50)
	var np_style := StyleBoxFlat.new()
	np_style.bg_color = COL_ACCENT.darkened(0.7) if unlocked else COL_DIM.darkened(0.5)
	np_style.corner_radius_top_left = 8
	np_style.corner_radius_top_right = 8
	np_style.corner_radius_bottom_left = 8
	np_style.corner_radius_bottom_right = 8
	num_panel.add_theme_stylebox_override("panel", np_style)
	hbox.add_child(num_panel)

	var num_label := Label.new()
	if data["boss"]:
		num_label.text = "⚔"
	elif not unlocked:
		num_label.text = "🔒"
	else:
		num_label.text = str(data["num"])
	num_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num_label.add_theme_font_size_override("font_size", 22)
	num_label.add_theme_color_override("font_color", COL_RED if data["boss"] else COL_ACCENT)
	num_panel.add_child(num_label)

	# Mission info
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	hbox.add_child(info)

	var name_label := Label.new()
	name_label.text = data["name"]
	name_label.add_theme_font_size_override("font_size", 18)
	name_label.add_theme_color_override("font_color", COL_TEXT if unlocked else COL_DIM)
	info.add_child(name_label)

	var district_label := Label.new()
	district_label.text = data["district"]
	district_label.add_theme_font_size_override("font_size", 13)
	district_label.add_theme_color_override("font_color", COL_DIM)
	info.add_child(district_label)

	# Difficulty stars
	var stars_label := Label.new()
	var star_text: String = ""
	for i in data["difficulty"]:
		star_text += "★"
	for i in (5 - data["difficulty"]):
		star_text += "☆"
	stars_label.text = star_text
	stars_label.add_theme_font_size_override("font_size", 14)
	stars_label.add_theme_color_override("font_color", COL_AMBER if unlocked else COL_DIM)
	info.add_child(stars_label)

	# Completion check or play button
	if completed:
		var check := Label.new()
		check.text = "✓"
		check.add_theme_font_size_override("font_size", 24)
		check.add_theme_color_override("font_color", COL_GREEN)
		check.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hbox.add_child(check)
	elif unlocked:
		var play_btn := Button.new()
		play_btn.text = "PLAY"
		play_btn.custom_minimum_size = Vector2(70, 36)
		_style_accent_btn(play_btn)
		play_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			mission_selected.emit(data["id"])
		)
		hbox.add_child(play_btn)


## ─── Helpers ─────────────────────────────────────────────────────
func _is_completed(mission_id: String) -> bool:
	if not SaveManager:
		return false
	var completed: Array = SaveManager.get_value("missions_completed", [])
	return mission_id in completed


func _is_unlocked(mission_id: String) -> bool:
	return MissionManager.is_mission_unlocked(mission_id)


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


func _style_accent_btn(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = COL_ACCENT.darkened(0.6)
	normal.corner_radius_top_left = 6
	normal.corner_radius_top_right = 6
	normal.corner_radius_bottom_left = 6
	normal.corner_radius_bottom_right = 6
	normal.border_color = COL_ACCENT
	normal.border_width_bottom = 2
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	btn.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = COL_ACCENT.darkened(0.4)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_font_size_override("font_size", 14)
