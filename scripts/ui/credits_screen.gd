## Credits and licenses — all shipped content is original/code-generated.
extends Control

signal back_pressed

const BG := Color("#090b1d")
const CYAN := Color("#00d4ff")
const TEXT := Color("#e8ecff")
const DIM := Color("#8a93ad")


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = BG
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 70)
	margin.add_theme_constant_override("margin_right", 70)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)
	var top := HBoxContainer.new()
	column.add_child(top)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(112, 48)
	back.pressed.connect(func(): back_pressed.emit())
	top.add_child(back)
	var title := Label.new()
	title.text = "   CREDITS & LICENSES"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", CYAN)
	top.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	text.add_theme_font_size_override("normal_font_size", 18)
	text.add_theme_color_override("default_color", TEXT)
	text.text = _content()
	scroll.add_child(text)


func _content() -> String:
	return """[center][font_size=42][color=#00d4ff]AETHERLINE: SKYLINE RIFT[/color][/font_size]
[color=#8a93ad]Original 3D action runner set in Veyra City[/color]

[font_size=24][color=#00d4ff]DESIGN, CODE, ART & AUDIO[/color][/font_size]
All game-specific names, characters, silhouettes, route layouts, procedural meshes,
materials, shaders, effects, music synthesis and sound synthesis were created for this project.
No third-party character, animation, texture, music or sound asset is shipped.

[font_size=24][color=#00d4ff]ENGINE[/color][/font_size]
Godot Engine 4.7 — MIT License
Copyright 2007-present Juan Linietsky, Ariel Manzur and Godot contributors.
Full engine license: https://godotengine.org/license

[font_size=24][color=#00d4ff]PLATFORM SDK[/color][/font_size]
CrazyGames HTML5 SDK v3 — loaded from the official CrazyGames CDN at runtime.
The SDK is not redistributed inside this archive.

[font_size=24][color=#00d4ff]FONTS & UI[/color][/font_size]
Godot default dynamic font and original code-authored interface geometry.

[color=#8a93ad]No Marvel, Spider-Man, Gameloft, or competitor assets or branding are used.
Build 1.0.0 — 2026[/color][/center]"""
