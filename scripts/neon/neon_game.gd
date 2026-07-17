extends Node3D

enum RunState { MENU, COUNTDOWN, RUNNING, PAUSED, DYING, RESULTS }

@onready var player: NeonRunnerPlayer = $Player
@onready var track: NeonTrackGenerator = $TrackGenerator
@onready var camera: Camera3D = $Camera3D
@onready var environment: WorldEnvironment = $WorldEnvironment
@onready var key_light: DirectionalLight3D = $KeyLight
@onready var ui: CanvasLayer = $UI

var state := RunState.MENU
var elapsed := 0.0
var score := 0
var best := 0
var countdown := 3.0
var _countdown_started_ms := 0
var _count_value := 3
var _touch_start := Vector2.ZERO
var _touch_id := -1
var _camera_impulse := 0.0
var _footstep_clock := 0.0
var _music_tier := -1
var _telemetry_clock := 0.0
var _reduced_shake := false
var _reduced_flashes := false
var _reduced_motion := false

var menu_panel: Control
var hud: Control
var pause_panel: Control
var results_panel: Control
var settings_panel: Control
var credits_panel: Control
var rotation_prompt: Control
var countdown_label: Label
var score_label: Label
var best_label: Label
var speed_label: Label
var result_score: Label
var result_best: Label
var record_label: Label
var flash: ColorRect
var touch_pause: Button
var reset_best_button: Button
var _fragments: GPUParticles3D
var _trail_left: MeshInstance3D
var _trail_right: MeshInstance3D

const CYAN := Color("19f5e6")
const TEAL := Color("00a9b0")
const DANGER := Color("ff174f")
const VIOLET := Color("873dff")
const INK := Color("030711")
const PANEL := Color("0a1423e8")
const TEXT := Color("e9ffff")
const DIM := Color("7aa2ad")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)
	set_physics_process(true)
	track.player = player
	player.death_requested.connect(_on_player_death)
	track.phase_changed.connect(_on_phase_changed)
	best = int(SaveManager.get_value("neon_best", 0))
	print("NEON_BEST_LOADED ", best)
	_build_ui()
	_build_vfx()
	_load_settings()
	_show_menu()
	PlatformBridge.loading_stop()


func _process(delta: float) -> void:
	_telemetry_clock += delta
	_update_rotation_prompt()
	match state:
		RunState.COUNTDOWN:
			countdown = 3.05 - float(Time.get_ticks_msec() - _countdown_started_ms) / 1000.0
			var shown := maxi(1, int(ceil(countdown)))
			if shown != _count_value:
				_count_value = shown
				countdown_label.text = str(shown)
				AudioManager.play_sfx("countdown")
			if countdown <= 0.0:
				_begin_control()
		RunState.RUNNING:
			elapsed += delta
			track.elapsed = elapsed
			player.forward_speed = track.current_speed()
			var next_score := int(floor(elapsed))
			if next_score != score:
				score = next_score
				_update_hud()
				print("NEON_SCORE ", score)
			_footstep_clock += delta
			if _footstep_clock > clampf(.34 - player.forward_speed*.006, .16, .28) and player.is_on_floor() and not player.sliding:
				_footstep_clock = 0.0
				AudioManager.play_sfx("footstep")
			_update_music_intensity()
	_update_camera(delta)
	if OS.has_feature("web") and _telemetry_clock >= .2:
		_telemetry_clock = 0.0
		JavaScriptBridge.eval("window.__neonTelemetry=%s" % JSON.stringify({"state":RunState.keys()[state],"score":score,"best":best,"elapsed":snappedf(elapsed,.01),"lane":player.lane,"target_lane":player.target_lane,"lane_queue":player._lane_queue,"run_active":player.run_active,"impact_source":player.last_impact_source,"y":snappedf(player.position.y,.01),"sliding":player.sliding,"speed":snappedf(player.forward_speed,.1),"segments":track.active_segment_count(),"segments_generated":track.generated_count,"node_count":get_tree().get_node_count(),"object_count":int(Performance.get_monitor(Performance.OBJECT_COUNT)),"nearest_hazard":track.nearest_full_height_hazard(),"approaching":track.approaching_obstacles()}))


func _physics_process(_delta: float) -> void:
	if state == RunState.RUNNING and player.position.y < -2.5:
		player.impact("gap")


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("pause"):
			if state == RunState.RUNNING: _pause_game()
			elif state == RunState.PAUSED: _resume_game()
			get_viewport().set_input_as_handled()
			return
		if state == RunState.RUNNING:
			var code: int = int(event.keycode if event.keycode != 0 else event.physical_keycode)
			if event.is_action_pressed("move_left") or code in [KEY_A,KEY_LEFT]: player.queue_lane(-1)
			elif event.is_action_pressed("move_right") or code in [KEY_D,KEY_RIGHT]: player.queue_lane(1)
			elif event.is_action_pressed("jump") or code in [KEY_W,KEY_UP,KEY_SPACE]: player.queue_jump()
			elif event.is_action_pressed("slide") or code in [KEY_S,KEY_DOWN]: player.queue_slide()
			else: return
			get_viewport().set_input_as_handled()
		return
	if state != RunState.RUNNING:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_start = event.position
			_touch_id = event.index
		elif event.index == _touch_id:
			if _resolve_swipe(event.position):
				get_viewport().set_input_as_handled()
			_touch_id = -1
	elif event is InputEventScreenDrag and event.index == _touch_id:
		if event.position.distance_to(_touch_start) > 150.0:
			_resolve_swipe(event.position)
			_touch_id = -1
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_touch_id = -1
		if state == RunState.RUNNING:
			_pause_game()


func _resolve_swipe(end: Vector2) -> bool:
	var delta := end - _touch_start
	if delta.length() < 46.0: return false
	if absf(delta.x) > absf(delta.y): player.queue_lane(-1 if delta.x < 0 else 1)
	elif delta.y < 0: player.queue_jump()
	else: player.queue_slide()
	return true


func _start_run() -> void:
	print("NEON_STATE COUNTDOWN")
	set_process(true)
	get_tree().paused = false
	state = RunState.COUNTDOWN
	elapsed = 0.0; score = 0; countdown = 3.05; _count_value = 3; _music_tier = -1; _countdown_started_ms = Time.get_ticks_msec()
	track.reset_track(); track.set_run(false)
	player.reset_runner(); player.visible = true
	_trail_left.visible = not _reduced_motion; _trail_right.visible = not _reduced_motion
	_hide_all_panels(); hud.visible = true; countdown_label.visible = true; countdown_label.text = "3"
	_update_hud()
	AudioManager.play_sfx("start")
	AudioManager.play_music("run_early_grid")
	PlatformBridge.gameplay_stop()


func _begin_control() -> void:
	state = RunState.RUNNING
	GameState.change_state(GameState.State.GAMEPLAY)
	PerformanceManager.start_session()
	print("NEON_STATE RUNNING")
	countdown_label.text = "GO"
	AudioManager.play_sfx("countdown_go")
	var tween := create_tween(); tween.tween_property(countdown_label,"modulate:a",0.0,.45); tween.tween_callback(func(): countdown_label.visible=false; countdown_label.modulate.a=1.0)
	player.set_run_enabled(true); track.set_run(true)
	PlatformBridge.gameplay_start()


func _on_player_death(kind: String) -> void:
	if state != RunState.RUNNING: return
	state = RunState.DYING
	GameState.change_state(GameState.State.RESULTS)
	print("NEON_STATE DYING kind=", kind, " score=", score)
	track.set_run(false)
	PlatformBridge.gameplay_stop()
	AudioManager.play_sfx("collision")
	_camera_impulse = 1.0 if not _reduced_shake else .2
	_trail_left.visible = false; _trail_right.visible = false
	if not _reduced_flashes:
		flash.color = Color(DANGER.r,DANGER.g,DANGER.b,.72); flash.visible=true
		var tw = create_tween()
		tw.tween_property(flash,"modulate:a",0.0,.2)
		tw.tween_callback(func(): flash.visible=false; flash.modulate.a=1.0)
	_fragments.global_position = player.global_position + Vector3(0,.8,0)
	_fragments.restart(); _fragments.emitting = true
	player.play_death()
	_death_sequence(kind)


func _death_sequence(_kind: String) -> void:
	Engine.time_scale = .18
	await get_tree().create_timer(.38, true, false, true).timeout
	Engine.time_scale = 1.0
	AudioManager.play_sfx("energy_failure")
	await get_tree().create_timer(.72, true, false, true).timeout
	_show_results()


func _show_results() -> void:
	Engine.time_scale = 1.0
	state = RunState.RESULTS
	var previous := best
	var new_record := score > best
	if new_record:
		best = score
		SaveManager.set_value("neon_best", best)
		AudioManager.play_sfx("new_record")
		player.play_record_pose()
	else:
		AudioManager.play_sfx("results")
	result_score.text = "%03d" % score
	result_best.text = "PREVIOUS BEST  %03d" % previous if new_record else "PERSONAL BEST  %03d" % best
	record_label.visible = new_record
	hud.visible = false; results_panel.visible = true
	print("NEON_STATE RESULTS score=%d best=%d new_record=%s" % [score,best,str(new_record)])


func _pause_game() -> void:
	if state != RunState.RUNNING: return
	state = RunState.PAUSED
	player.set_run_enabled(false)
	track.set_run(false)
	GameState.change_state(GameState.State.PAUSED)
	pause_panel.visible = true
	PlatformBridge.gameplay_stop()
	AudioManager.play_sfx("pause")


func _resume_game() -> void:
	if state != RunState.PAUSED: return
	GameState.change_state(GameState.State.GAMEPLAY)
	state = RunState.RUNNING
	player.set_run_enabled(true)
	track.set_run(true)
	pause_panel.visible = false
	PlatformBridge.gameplay_start()
	AudioManager.play_sfx("resume")


func _show_menu() -> void:
	Engine.time_scale = 1.0; get_tree().paused = false
	state = RunState.MENU
	GameState.change_state(GameState.State.MENU)
	player.reset_runner(); player.visible = true
	track.reset_track(); track.set_run(false)
	_hide_all_panels(); menu_panel.visible = true
	var menu_best := menu_panel.find_child("MenuBest", true, false) as Label
	if menu_best: menu_best.text = "PERSONAL BEST  %03d" % best
	AudioManager.play_music("menu_null_pulse")
	PlatformBridge.gameplay_stop()


func _update_hud() -> void:
	score_label.text = "%03d" % score
	best_label.text = "BEST  %03d" % best
	speed_label.text = "%02d  M/S   //   TIER %d" % [int(player.forward_speed), track.difficulty_tier()+1]


func _update_music_intensity() -> void:
	var tier := 0 if elapsed < 45 else (1 if elapsed < 90 else 2)
	if tier == _music_tier: return
	_music_tier = tier
	AudioManager.play_music(["run_early_grid","run_medium_tunnel","run_high_reactor"][tier])
	if tier > 0: AudioManager.play_sfx("speed_up")


func _update_camera(delta: float) -> void:
	var target := player.global_position + Vector3(player.position.x*.08, 3.25, 7.6)
	if state == RunState.MENU: target = Vector3(4.2,2.7,6.0)
	if _camera_impulse > .001:
		_camera_impulse = move_toward(_camera_impulse,0.0,delta*3.5)
		target += Vector3(sin(Time.get_ticks_msec()*.12),cos(Time.get_ticks_msec()*.09),0)*_camera_impulse*.12
	camera.global_position = camera.global_position.lerp(target, 1.0-exp(-delta*6.5))
	var look := player.global_position + Vector3(0,1.0,-5.5)
	camera.look_at(look,Vector3.UP)
	var target_fov := 63.0 if _reduced_motion else lerpf(64.0,76.0,clampf((player.forward_speed-14.0)/14.0,0,1))
	camera.fov = lerpf(camera.fov,target_fov,1.0-exp(-delta*2.5))


func _on_phase_changed(phase: int) -> void:
	var env := environment.environment
	var colors := [Color("020914"),Color("030511"),Color("10030b"),Color("080213")]
	env.background_color = colors[phase]
	env.ambient_light_color = [Color("145a66"),Color("12314d"),Color("69172e"),Color("38116b")][phase]
	key_light.light_color = [CYAN,Color("6fb8ff"),Color("ff496e"),Color("9c63ff")][phase]


func _build_vfx() -> void:
	var trail_mat:=StandardMaterial3D.new(); trail_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; trail_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; trail_mat.albedo_color=Color(0,.95,.88,.5); trail_mat.emission_enabled=true; trail_mat.emission=CYAN; trail_mat.emission_energy_multiplier=4.0
	for x in [-.2,.2]:
		var trail:=MeshInstance3D.new(); var mesh:=BoxMesh.new(); mesh.size=Vector3(.035,.035,2.8); trail.mesh=mesh; trail.material_override=trail_mat; trail.position=Vector3(x,-.25,1.65); player.add_child(trail)
		if x<0: _trail_left=trail
		else: _trail_right=trail
	_fragments=GPUParticles3D.new(); _fragments.amount=52; _fragments.lifetime=1.25; _fragments.one_shot=true; _fragments.emitting=false
	var pm:=ParticleProcessMaterial.new(); pm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius=.45; pm.initial_velocity_min=4; pm.initial_velocity_max=10; pm.gravity=Vector3(0,-7,0); pm.scale_min=.04; pm.scale_max=.13; pm.color=CYAN; _fragments.process_material=pm
	var box:=BoxMesh.new(); box.size=Vector3(.08,.08,.08); box.material=trail_mat; _fragments.draw_pass_1=box; add_child(_fragments)


func _build_ui() -> void:
	flash=ColorRect.new(); flash.mouse_filter=Control.MOUSE_FILTER_IGNORE; flash.visible=false; ui.add_child(flash); flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_panel=_make_full_panel(); ui.add_child(menu_panel); menu_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _build_menu(menu_panel)
	hud=_make_full_panel(false); ui.add_child(hud); hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _build_hud(hud)
	pause_panel=_make_full_panel(); pause_panel.process_mode=Node.PROCESS_MODE_WHEN_PAUSED; ui.add_child(pause_panel); pause_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _build_pause(pause_panel)
	results_panel=_make_full_panel(); ui.add_child(results_panel); results_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _build_results(results_panel)
	settings_panel=_make_full_panel(); settings_panel.process_mode=Node.PROCESS_MODE_ALWAYS; ui.add_child(settings_panel); settings_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _build_settings(settings_panel)
	credits_panel=_make_full_panel(); ui.add_child(credits_panel); credits_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _build_credits(credits_panel)
	rotation_prompt=_make_full_panel(); ui.add_child(rotation_prompt); rotation_prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _build_rotation(rotation_prompt)


func _make_full_panel(darken:=true) -> Control:
	var c:=Control.new()
	if darken:
		var bg:=ColorRect.new(); bg.color=Color(INK.r,INK.g,INK.b,.84); bg.mouse_filter=Control.MOUSE_FILTER_IGNORE; c.add_child(bg); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


func _build_menu(root: Control) -> void:
	var column:=VBoxContainer.new(); column.alignment=BoxContainer.ALIGNMENT_CENTER; column.add_theme_constant_override("separation",14); root.add_child(column); column.set_anchors_preset(Control.PRESET_CENTER); column.offset_left=-250; column.offset_right=250; column.offset_top=-220; column.offset_bottom=220
	var eyebrow:=_label("SYSTEM // VELOCITY PROTOCOL",16,TEAL); column.add_child(eyebrow)
	var title:=_label("NEON VELOCITY",54,TEXT); column.add_child(title)
	var subtitle:=_label("N U L L   R U N",23,CYAN); column.add_child(subtitle)
	var rule:=ColorRect.new(); rule.color=CYAN; rule.custom_minimum_size=Vector2(500,2); column.add_child(rule)
	var best_menu:=_label("PERSONAL BEST  %03d"%best,18,DIM); best_menu.name="MenuBest"; column.add_child(best_menu)
	column.add_child(_button("START RUN",_start_run,true))
	column.add_child(_button("SETTINGS",func():_open_subpanel(settings_panel)))
	column.add_child(_button("CREDITS",func():_open_subpanel(credits_panel)))


func _build_hud(root: Control) -> void:
	score_label=_label("000",42,TEXT); score_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; score_label.position=Vector2(540,20); score_label.size=Vector2(200,56); root.add_child(score_label)
	var tag:=_label("RUN SCORE",12,CYAN); tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; tag.position=Vector2(540,70); tag.size=Vector2(200,22); root.add_child(tag)
	best_label=_label("BEST  000",18,CYAN); best_label.position=Vector2(1050,24); best_label.size=Vector2(190,34); best_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT; root.add_child(best_label)
	speed_label=_label("14 M/S // TIER 1",13,DIM); speed_label.position=Vector2(28,674); speed_label.size=Vector2(300,24); root.add_child(speed_label)
	touch_pause=_button("PAUSE",_pause_game); touch_pause.position=Vector2(1142,70); touch_pause.size=Vector2(108,58); touch_pause.custom_minimum_size=Vector2(108,58); root.add_child(touch_pause)
	countdown_label=_label("3",112,CYAN); countdown_label.position=Vector2(440,250); countdown_label.size=Vector2(400,160); countdown_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; root.add_child(countdown_label)


func _build_pause(root: Control) -> void:
	var c:=_center_column(root,"RUN SUSPENDED")
	c.add_child(_button("RESUME",_resume_game,true)); c.add_child(_button("RESTART",func(): get_tree().paused=false; _start_run())); c.add_child(_button("SETTINGS",func(): settings_panel.visible=true)); c.add_child(_button("MAIN MENU",func(): get_tree().paused=false; _show_menu()))


func _build_results(root: Control) -> void:
	var c:=_center_column(root,"RUN TERMINATED")
	record_label=_label("NEW RECORD",22,CYAN); record_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; c.add_child(record_label)
	result_score=_label("000",70,TEXT); result_score.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; c.add_child(result_score)
	result_best=_label("PERSONAL BEST 000",16,DIM); result_best.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; c.add_child(result_best)
	c.add_child(_button("RESTART",_start_run,true)); c.add_child(_button("MAIN MENU",_show_menu))


func _build_settings(root: Control) -> void:
	var c:=_center_column(root,"SYSTEM SETTINGS"); c.offset_left=-260; c.offset_right=260; c.offset_top=-300; c.offset_bottom=300
	for spec in [["MASTER VOLUME","master_vol",1.0],["MUSIC VOLUME","music_vol",.8],["EFFECTS VOLUME","sfx_vol",1.0]]:
		c.add_child(_label(spec[0],14,DIM)); var slider:=HSlider.new(); slider.min_value=0; slider.max_value=1; slider.step=.05; slider.value=float(SaveManager.get_setting(spec[1],spec[2])); slider.custom_minimum_size=Vector2(420,32); c.add_child(slider); slider.value_changed.connect(func(v): SaveManager.set_setting(spec[1],v); _apply_audio_settings())
	for spec in [["REDUCED CAMERA SHAKE","reduced_shake"],["REDUCED FLASHES","reduced_flashes"],["REDUCED MOTION","reduced_motion"]]:
		var check:=CheckButton.new(); check.text=spec[0]; check.button_pressed=bool(SaveManager.get_setting(spec[1],false)); check.add_theme_color_override("font_color",TEXT); check.toggled.connect(func(v): SaveManager.set_setting(spec[1],v); _load_settings()); c.add_child(check)
	var quality:=OptionButton.new(); quality.add_item("LOW GRAPHICS",0); quality.add_item("MEDIUM GRAPHICS",1); quality.add_item("HIGH GRAPHICS",2); quality.select(int(SaveManager.get_setting("quality",1))); quality.item_selected.connect(func(i): SaveManager.set_setting("quality",i); PerformanceManager.set_quality_level(i as PerformanceManager.QualityLevel)); c.add_child(quality)
	reset_best_button=_button("RESET BEST SCORE",_reset_best_pressed); c.add_child(reset_best_button)
	c.add_child(_button("BACK",func(): _close_settings()))


func _build_credits(root: Control) -> void:
	var c:=_center_column(root,"CREDITS // LICENSES"); c.add_child(_label("DESIGN, CODE, 3D, MUSIC + SOUND\nOriginal project assets created for Neon Velocity: Null Run.\nEngine: Godot 4 — MIT License\nPlatform: CrazyGames SDK v3\nNo third-party game art or audio is bundled.",15,DIM)); c.add_child(_button("BACK",func():credits_panel.visible=false; menu_panel.visible=true))


func _build_rotation(root: Control) -> void:
	var c:=_center_column(root,"ROTATE DEVICE"); c.add_child(_label("NULL RUN REQUIRES LANDSCAPE",18,CYAN)); rotation_prompt.visible=false


func _reset_best_pressed() -> void:
	if reset_best_button.text == "CONFIRM RESET":
		SaveManager.set_value("neon_best", 0)
		best = 0
		reset_best_button.text = "RESET BEST SCORE"
	else:
		reset_best_button.text = "CONFIRM RESET"


func _close_settings() -> void:
	settings_panel.visible = false
	if state == RunState.MENU:
		menu_panel.visible = true


func _center_column(root: Control, title_text: String) -> VBoxContainer:
	var c:=VBoxContainer.new(); c.alignment=BoxContainer.ALIGNMENT_CENTER; c.add_theme_constant_override("separation",13); root.add_child(c); c.set_anchors_preset(Control.PRESET_CENTER); c.offset_left=-230; c.offset_right=230; c.offset_top=-230; c.offset_bottom=230; var title:=_label(title_text,32,CYAN); title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; c.add_child(title); return c


func _label(text_value:String,size_value:int,color:Color=TEXT)->Label:
	var l:=Label.new(); l.text=text_value; l.add_theme_font_size_override("font_size",size_value); l.add_theme_color_override("font_color",color); l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER; return l


func _button(text_value:String,callback:Callable,accent:=false)->Button:
	var b:=Button.new(); b.text=text_value; b.custom_minimum_size=Vector2(420,58); b.add_theme_font_size_override("font_size",18); b.add_theme_color_override("font_color",TEXT); b.add_theme_color_override("font_hover_color",CYAN); b.add_theme_stylebox_override("normal",_box(PANEL,CYAN if accent else Color("203547"),2)); b.add_theme_stylebox_override("hover",_box(Color("10293a"),CYAN,2)); b.add_theme_stylebox_override("pressed",_box(Color("071b27"),TEAL,2)); b.pressed.connect(func():AudioManager.play_sfx("ui_click","UI"); callback.call()); b.mouse_entered.connect(func():AudioManager.play_sfx("ui_hover","UI")); return b


func _box(color:Color,border:Color,width:int)->StyleBoxFlat:
	var s:=StyleBoxFlat.new(); s.bg_color=color; s.border_color=border; s.set_border_width_all(width); s.corner_radius_top_left=4;s.corner_radius_top_right=4;s.corner_radius_bottom_left=4;s.corner_radius_bottom_right=4; s.content_margin_left=16;s.content_margin_right=16; return s


func _hide_all_panels() -> void:
	for p in [menu_panel,hud,pause_panel,results_panel,settings_panel,credits_panel]: p.visible=false


func _open_subpanel(panel: Control) -> void:
	menu_panel.visible=false; panel.visible=true


func _load_settings() -> void:
	_reduced_shake=bool(SaveManager.get_setting("reduced_shake",false)); _reduced_flashes=bool(SaveManager.get_setting("reduced_flashes",false)); _reduced_motion=bool(SaveManager.get_setting("reduced_motion",false)); PerformanceManager.set_quality_level(int(SaveManager.get_setting("quality",1)) as PerformanceManager.QualityLevel); _apply_audio_settings()


func _apply_audio_settings() -> void:
	AudioManager.set_master_volume(float(SaveManager.get_setting("master_vol",1.0))); AudioManager.set_music_volume(float(SaveManager.get_setting("music_vol",.8))); AudioManager.set_sfx_volume(float(SaveManager.get_setting("sfx_vol",1.0)))


func _update_rotation_prompt() -> void:
	var portrait:=get_viewport().get_visible_rect().size.y>get_viewport().get_visible_rect().size.x
	rotation_prompt.visible=portrait
