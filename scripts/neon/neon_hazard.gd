extends AnimatableBody3D
class_name NeonMovingHazard

@export_enum("sweep", "shift", "rotate", "rise", "alternate") var motion_type := "shift"
@export var amplitude := 2.05
@export var motion_speed := 1.5
var enabled := true
var _origin: Vector3
var _elapsed := 0.0


func _ready() -> void:
	_origin = position
	set_meta("lethal", true)


func _physics_process(delta: float) -> void:
	if not enabled:
		return
	_elapsed += delta
	match motion_type:
		"shift":
			position.x = _origin.x + sin(_elapsed * motion_speed) * amplitude
		"sweep":
			rotation.z = sin(_elapsed * motion_speed) * .65
		"rotate":
			rotation.z = _elapsed * motion_speed
		"rise":
			position.y = _origin.y - 1.5 + (sin(_elapsed * motion_speed - PI*.5)*.5+.5)*1.5
		"alternate":
			position.x = _origin.x + signf(sin(_elapsed * motion_speed)) * amplitude
