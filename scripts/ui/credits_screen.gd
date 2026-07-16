## Credits Screen — Scrolling credits with back button.
extends Control

signal back_pressed

const COL_BG     := Color("#0a0a1a")
const COL_ACCENT := Color("#00d4ff")
const COL_SECONDARY := Color("#7c3aed")
const COL_TEXT   := Color("#e0e0e0")
const COL_DIM    := Color("#808080")

var _scroll_container: ScrollContainer
var _credits_label: RichTextLabel
var _scroll_speed: float = 30.0
var _auto_scroll: bool = true


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_build_ui()


func _process(delta: float) -> void:
	if _auto_scroll and _scroll_container:
		_scroll_container.scroll_vertical += int(_scroll_speed * delta)
		var max_scroll: int = _credits_label.size.y as int - _scroll_container.size.y as int
		if _scroll_container.scroll_vertical >= max_scroll:
			_auto_scroll = false


## ─── Build UI ────────────────────────────────────────────────────
func _build_ui() -> void:
	# Background
	var bg := ColorRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.color = COL_BG
	add_child(bg)

	# Back button (top-left)
	var back_btn := Button.new()
	back_btn.text = "← BACK"
	back_btn.set_anchors_preset(PRESET_TOP_LEFT)
	back_btn.position = Vector2(16, 16)
	back_btn.custom_minimum_size = Vector2(100, 40)
	_style_btn(back_btn, COL_DIM)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		back_pressed.emit()
	)
	add_child(back_btn)

	# Scroll container
	_scroll_container = ScrollContainer.new()
	_scroll_container.set_anchors_preset(PRESET_FULL_RECT)
	_scroll_container.offset_top = 70
	_scroll_container.offset_bottom = -20
	_scroll_container.offset_left = 100
	_scroll_container.offset_right = -100
	_scroll_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll_container)

	# Stop auto-scroll on user interaction
	_scroll_container.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton or event is InputEventScreenTouch:
			_auto_scroll = false
	)

	_credits_label = RichTextLabel.new()
	_credits_label.bbcode_enabled = true
	_credits_label.fit_content = true
	_credits_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_credits_label.custom_minimum_size = Vector2(400, 0)
	_credits_label.add_theme_color_override("default_color", COL_TEXT)
	_credits_label.add_theme_font_size_override("normal_font_size", 18)

	_credits_label.text = _get_credits_text()
	_scroll_container.add_child(_credits_label)


func _get_credits_text() -> String:
	return """
[center][font_size=42][color=#00d4ff]AETHERLINE[/color][/font_size]
[font_size=24][color=#7c3aed]SKYLINE RIFT[/color][/font_size]

[font_size=12] [/font_size]

[font_size=22][color=#00d4ff]— GAME DESIGN —[/color][/font_size]
[color=#e0e0e0]Game Design & Development[/color]
[color=#808080]AETHERLINE Studios[/color]

[font_size=12] [/font_size]

[font_size=22][color=#00d4ff]— PROGRAMMING —[/color][/font_size]
[color=#e0e0e0]Engine & Systems[/color]
[color=#808080]Core Team[/color]

[font_size=12] [/font_size]

[font_size=22][color=#00d4ff]— ART & VISUAL DESIGN —[/color][/font_size]
[color=#e0e0e0]Art Direction[/color]
[color=#808080]Visual Team[/color]

[font_size=12] [/font_size]

[font_size=22][color=#00d4ff]— AUDIO —[/color][/font_size]
[color=#e0e0e0]Music & Sound Design[/color]
[color=#808080]Audio Team[/color]

[font_size=12] [/font_size]

[font_size=22][color=#00d4ff]— TOOLS & ENGINE —[/color][/font_size]
[color=#e0e0e0]Created with[/color]
[font_size=24][color=#478cbf]Godot Engine 4.7[/color][/font_size]
[color=#808080]https://godotengine.org[/color]

[font_size=12] [/font_size]

[font_size=16][color=#808080]Godot Engine is provided under the MIT License.[/color][/font_size]
[font_size=14][color=#606060]Copyright (c) 2014-present Godot Engine contributors.
Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.[/color][/font_size]

[font_size=12] [/font_size]

[font_size=22][color=#00d4ff]— SPECIAL THANKS —[/color][/font_size]
[color=#e0e0e0]The Godot Community[/color]
[color=#e0e0e0]All beta testers and players[/color]
[color=#ffa726]And you, for playing![/color]

[font_size=12] [/font_size]
[font_size=12] [/font_size]

[font_size=14][color=#606060]© 2026 AETHERLINE Studios. All rights reserved.[/color][/font_size]

[font_size=12] [/font_size]
[font_size=12] [/font_size]
[font_size=12] [/font_size][/center]
"""


func reset_scroll() -> void:
	_auto_scroll = true
	if _scroll_container:
		_scroll_container.scroll_vertical = 0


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
