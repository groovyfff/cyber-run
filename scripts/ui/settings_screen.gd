## Settings — audio, graphics, accessibility and safe progress reset.
extends Control

signal back_pressed
signal settings_changed

const BG := Color("#090b1d")
const PANEL := Color("#171a32")
const CYAN := Color("#00d4ff")
const TEXT := Color("#e8ecff")
const DIM := Color("#8a93ad")
const RED := Color("#ff526b")

var _master: HSlider
var _music: HSlider
var _sfx: HSlider
var _shake: CheckButton
var _motion: CheckButton
var _left: CheckButton
var _quality: OptionButton


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build()
	_load_values()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_%s" % side, 50)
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
	back.pressed.connect(_save_and_back)
	top.add_child(back)
	var title := Label.new()
	title.text = "   SETTINGS"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", CYAN)
	top.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)
	_header(body, "AUDIO")
	_master = _slider(body, "Master volume")
	_music = _slider(body, "Music volume")
	_sfx = _slider(body, "Effects volume")
	_header(body, "ACCESSIBILITY")
	_shake = _toggle(body, "Reduced camera shake")
	_motion = _toggle(body, "Reduced motion and flashes")
	_left = _toggle(body, "Left-handed touch layout")
	_header(body, "GRAPHICS")
	var qrow := HBoxContainer.new()
	body.add_child(qrow)
	var qlabel := Label.new()
	qlabel.text = "Rendering quality"
	qlabel.size_flags_horizontal = SIZE_EXPAND_FILL
	qlabel.add_theme_font_size_override("font_size", 18)
	qrow.add_child(qlabel)
	_quality = OptionButton.new()
	for value in ["LOW", "MEDIUM", "HIGH"]:
		_quality.add_item(value)
	_quality.custom_minimum_size = Vector2(180, 44)
	qrow.add_child(_quality)
	_header(body, "LOCAL DATA")
	var reset := Button.new()
	reset.text = "RESET ALL PROGRESS"
	reset.custom_minimum_size = Vector2(280, 48)
	reset.add_theme_color_override("font_color", RED)
	reset.pressed.connect(func(): SaveManager.reset_all(); _load_values())
	body.add_child(reset)


func _header(parent: Control, value: String) -> void:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", CYAN)
	label.custom_minimum_size.y = 32
	parent.add_child(label)


func _slider(parent: Control, value: String) -> HSlider:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 42
	parent.add_child(row)
	var label := Label.new()
	label.text = value
	label.custom_minimum_size.x = 250
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", TEXT)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(slider)
	return slider


func _toggle(parent: Control, value: String) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = value
	toggle.custom_minimum_size.y = 42
	toggle.add_theme_font_size_override("font_size", 18)
	parent.add_child(toggle)
	return toggle


func _load_values() -> void:
	_master.value = float(SaveManager.get_setting("master_vol", 1.0))
	_music.value = float(SaveManager.get_setting("music_vol", 0.8))
	_sfx.value = float(SaveManager.get_setting("sfx_vol", 1.0))
	_shake.button_pressed = bool(SaveManager.get_setting("reduced_shake", false))
	_motion.button_pressed = bool(SaveManager.get_setting("reduced_motion", false))
	_left.button_pressed = bool(SaveManager.get_setting("left_handed", false))
	_quality.selected = clampi(int(SaveManager.get_setting("quality", 1)), 0, 2)


func _save_and_back() -> void:
	SaveManager.set_setting("master_vol", _master.value)
	SaveManager.set_setting("music_vol", _music.value)
	SaveManager.set_setting("sfx_vol", _sfx.value)
	SaveManager.set_setting("reduced_shake", _shake.button_pressed)
	SaveManager.set_setting("reduced_motion", _motion.button_pressed)
	SaveManager.set_setting("left_handed", _left.button_pressed)
	SaveManager.set_setting("quality", _quality.selected)
	AudioManager.set_master_volume(_master.value)
	AudioManager.set_music_volume(_music.value)
	AudioManager.set_sfx_volume(_sfx.value)
	PerformanceManager.set_quality_level(_quality.selected as PerformanceManager.QualityLevel)
	settings_changed.emit()
	back_pressed.emit()
