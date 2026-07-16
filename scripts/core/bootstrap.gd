## bootstrap.gd — Entry point: initialises services and transitions to menu.
extends Node

# ---------------------------------------------------------------------------
# Properties
# ---------------------------------------------------------------------------
@export var menu_scene_path: String = "res://scenes/menus/menu_root.tscn"
var _load_progress: float = 0.0
var _init_complete: bool = false


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------
func _ready() -> void:
	# Set state to BOOT
	GameState.change_state(GameState.State.BOOT)
	_initialise_services()


func _process(_delta: float) -> void:
	if _init_complete:
		set_process(false)
		_transition_to_menu()


# ---------------------------------------------------------------------------
# Service Initialisation
# ---------------------------------------------------------------------------
func _initialise_services() -> void:
	# All autoloads are already loaded by Godot.
	# Perform any additional setup here.

	# Performance: detect hardware and set initial quality
	PerformanceManager.auto_adjust()

	# Pre-warm commonly used pools
	# ObjectPool.preload_pool("res://scenes/enemies/sentinel.tscn", 4)

	# Mark initialisation as complete
	_init_complete = true
	_load_progress = 1.0


# ---------------------------------------------------------------------------
# Transition
# ---------------------------------------------------------------------------
func _transition_to_menu() -> void:
	GameState.change_state(GameState.State.LOADING)

	if ResourceLoader.exists(menu_scene_path):
		var err := get_tree().change_scene_to_file(menu_scene_path)
		if err != OK:
			push_error("Bootstrap: failed to load menu scene (%s)" % error_string(err))
			# Fallback: go straight to gameplay
			_fallback_to_gameplay()
	else:
		push_warning("Bootstrap: menu scene not found at '%s', falling back to gameplay." % menu_scene_path)
		_fallback_to_gameplay()


func _fallback_to_gameplay() -> void:
	var gameplay_path := "res://scenes/gameplay/gameplay.tscn"
	if ResourceLoader.exists(gameplay_path):
		get_tree().change_scene_to_file(gameplay_path)
	else:
		push_error("Bootstrap: no scenes available to load!")
