## Theme Builder — Creates the full game UI theme programmatically.
## Called once at startup; the resulting Theme is applied to the scene tree root.
class_name ThemeBuilder
extends RefCounted

# ─── Palette ──────────────────────────────────────────────────────
const COL_BG        := Color("#0a0a1a")
const COL_PANEL     := Color("#1a1a2e")
const COL_ACCENT    := Color("#00d4ff")
const COL_SECONDARY := Color("#7c3aed")
const COL_TEXT      := Color("#e0e0e0")
const COL_TEXT_DIM  := Color("#808080")
const COL_AMBER     := Color("#ffa726")
const COL_RED       := Color("#ff4444")
const COL_GREEN     := Color("#4caf50")
const COL_DARK      := Color("#0d0d1f")
const COL_BTN_BG    := Color("#1e1e3a")
const COL_BTN_HOVER := Color("#2a2a50")
const COL_BTN_PRESS := Color("#0e0e28")
const CORNER_RADIUS := 8


static func build() -> Theme:
	var theme := Theme.new()
	_setup_fonts(theme)
	_setup_buttons(theme)
	_setup_panels(theme)
	_setup_labels(theme)
	_setup_sliders(theme)
	_setup_checkbutton(theme)
	_setup_option_button(theme)
	_setup_progress_bar(theme)
	_setup_scrollbar(theme)
	return theme


## ─── Fonts ───────────────────────────────────────────────────────
static func _setup_fonts(theme: Theme) -> void:
	theme.set_default_font_size(18)
	# Use default font — Godot 4's built-in Noto Sans
	theme.set_color("font_color", "Label", COL_TEXT)
	theme.set_color("font_color", "Button", COL_TEXT)
	theme.set_color("font_color", "LineEdit", COL_TEXT)
	theme.set_color("font_color", "RichTextLabel", COL_TEXT)


## ─── Buttons ─────────────────────────────────────────────────────
static func _setup_buttons(theme: Theme) -> void:
	# Normal
	var normal := _make_stylebox(COL_BTN_BG, CORNER_RADIUS, 16, 12)
	normal.border_color = COL_ACCENT.darkened(0.5)
	normal.border_width_bottom = 2
	normal.border_width_top = 0
	normal.border_width_left = 0
	normal.border_width_right = 0
	theme.set_stylebox("normal", "Button", normal)

	# Hover
	var hover := _make_stylebox(COL_BTN_HOVER, CORNER_RADIUS, 16, 12)
	hover.border_color = COL_ACCENT
	hover.border_width_bottom = 2
	hover.border_width_top = 0
	hover.border_width_left = 1
	hover.border_width_right = 1
	theme.set_stylebox("hover", "Button", hover)

	# Pressed
	var pressed := _make_stylebox(COL_BTN_PRESS, CORNER_RADIUS, 16, 14)
	pressed.border_color = COL_ACCENT
	pressed.border_width_bottom = 1
	pressed.border_width_top = 1
	pressed.border_width_left = 1
	pressed.border_width_right = 1
	theme.set_stylebox("pressed", "Button", pressed)

	# Disabled
	var disabled := _make_stylebox(COL_PANEL.darkened(0.3), CORNER_RADIUS, 16, 12)
	theme.set_stylebox("disabled", "Button", disabled)

	# Focus
	var focus := _make_stylebox(Color.TRANSPARENT, CORNER_RADIUS, 0, 0)
	focus.border_color = COL_ACCENT
	focus.border_width_bottom = 2
	focus.border_width_top = 2
	focus.border_width_left = 2
	focus.border_width_right = 2
	theme.set_stylebox("focus", "Button", focus)

	# Colors
	theme.set_color("font_color", "Button", COL_TEXT)
	theme.set_color("font_hover_color", "Button", COL_ACCENT)
	theme.set_color("font_pressed_color", "Button", COL_ACCENT.lightened(0.2))
	theme.set_color("font_disabled_color", "Button", COL_TEXT_DIM)
	theme.set_font_size("font_size", "Button", 20)


## ─── Panels ──────────────────────────────────────────────────────
static func _setup_panels(theme: Theme) -> void:
	var panel := _make_stylebox(COL_PANEL, 12, 20, 20)
	panel.border_color = COL_ACCENT.darkened(0.6)
	panel.border_width_bottom = 1
	panel.border_width_top = 1
	panel.border_width_left = 1
	panel.border_width_right = 1
	theme.set_stylebox("panel", "PanelContainer", panel)
	theme.set_stylebox("panel", "Panel", panel)

	# Popup panel
	var popup := _make_stylebox(COL_DARK, 12, 16, 16)
	popup.border_color = COL_SECONDARY
	popup.border_width_bottom = 2
	popup.border_width_top = 2
	popup.border_width_left = 2
	popup.border_width_right = 2
	popup.shadow_color = Color(0, 0, 0, 0.5)
	popup.shadow_size = 8
	theme.set_stylebox("panel", "PopupPanel", popup)


## ─── Labels ──────────────────────────────────────────────────────
static func _setup_labels(theme: Theme) -> void:
	theme.set_color("font_color", "Label", COL_TEXT)
	theme.set_font_size("font_size", "Label", 18)


## ─── Sliders ─────────────────────────────────────────────────────
static func _setup_sliders(theme: Theme) -> void:
	# Track
	var slider_bg := StyleBoxFlat.new()
	slider_bg.bg_color = COL_PANEL
	slider_bg.corner_radius_top_left = 4
	slider_bg.corner_radius_top_right = 4
	slider_bg.corner_radius_bottom_left = 4
	slider_bg.corner_radius_bottom_right = 4
	slider_bg.content_margin_top = 4
	slider_bg.content_margin_bottom = 4
	theme.set_stylebox("slider", "HSlider", slider_bg)

	# Grabber area
	var grabber_area := StyleBoxFlat.new()
	grabber_area.bg_color = COL_ACCENT.darkened(0.3)
	grabber_area.corner_radius_top_left = 4
	grabber_area.corner_radius_top_right = 4
	grabber_area.corner_radius_bottom_left = 4
	grabber_area.corner_radius_bottom_right = 4
	theme.set_stylebox("grabber_area", "HSlider", grabber_area)
	theme.set_stylebox("grabber_area_highlight", "HSlider", grabber_area)


## ─── CheckButton ─────────────────────────────────────────────────
static func _setup_checkbutton(theme: Theme) -> void:
	theme.set_color("font_color", "CheckButton", COL_TEXT)
	theme.set_color("font_hover_color", "CheckButton", COL_ACCENT)
	theme.set_font_size("font_size", "CheckButton", 18)


## ─── OptionButton ────────────────────────────────────────────────
static func _setup_option_button(theme: Theme) -> void:
	var normal := _make_stylebox(COL_BTN_BG, CORNER_RADIUS, 12, 8)
	normal.border_color = COL_ACCENT.darkened(0.5)
	normal.border_width_bottom = 1
	normal.border_width_top = 1
	normal.border_width_left = 1
	normal.border_width_right = 1
	theme.set_stylebox("normal", "OptionButton", normal)

	var hover := _make_stylebox(COL_BTN_HOVER, CORNER_RADIUS, 12, 8)
	hover.border_color = COL_ACCENT
	hover.border_width_bottom = 1
	hover.border_width_top = 1
	hover.border_width_left = 1
	hover.border_width_right = 1
	theme.set_stylebox("hover", "OptionButton", hover)

	theme.set_color("font_color", "OptionButton", COL_TEXT)
	theme.set_color("font_hover_color", "OptionButton", COL_ACCENT)


## ─── ProgressBar ─────────────────────────────────────────────────
static func _setup_progress_bar(theme: Theme) -> void:
	var bg := _make_stylebox(COL_PANEL, 6, 0, 0)
	bg.border_color = COL_TEXT_DIM.darkened(0.5)
	bg.border_width_bottom = 1
	bg.border_width_top = 1
	bg.border_width_left = 1
	bg.border_width_right = 1
	theme.set_stylebox("background", "ProgressBar", bg)

	var fill := _make_stylebox(COL_ACCENT, 6, 0, 0)
	theme.set_stylebox("fill", "ProgressBar", fill)


## ─── ScrollBar ───────────────────────────────────────────────────
static func _setup_scrollbar(theme: Theme) -> void:
	var scroll := StyleBoxFlat.new()
	scroll.bg_color = COL_PANEL
	scroll.content_margin_left = 4
	scroll.content_margin_right = 4
	theme.set_stylebox("scroll", "VScrollBar", scroll)

	var grabber := StyleBoxFlat.new()
	grabber.bg_color = COL_ACCENT.darkened(0.4)
	grabber.corner_radius_top_left = 4
	grabber.corner_radius_top_right = 4
	grabber.corner_radius_bottom_left = 4
	grabber.corner_radius_bottom_right = 4
	theme.set_stylebox("grabber", "VScrollBar", grabber)

	var grabber_hl := grabber.duplicate()
	grabber_hl.bg_color = COL_ACCENT.darkened(0.2)
	theme.set_stylebox("grabber_highlight", "VScrollBar", grabber_hl)


## ─── Utility ─────────────────────────────────────────────────────
static func _make_stylebox(color: Color, radius: int, h_margin: int, v_margin: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = h_margin
	sb.content_margin_right = h_margin
	sb.content_margin_top = v_margin
	sb.content_margin_bottom = v_margin
	return sb


## Convenience: make a stylebox for specific accent colors.
static func make_accent_button_style(accent_color: Color) -> StyleBoxFlat:
	var sb := _make_stylebox(accent_color.darkened(0.6), CORNER_RADIUS, 20, 14)
	sb.border_color = accent_color
	sb.border_width_bottom = 2
	sb.border_width_top = 0
	sb.border_width_left = 1
	sb.border_width_right = 1
	return sb
