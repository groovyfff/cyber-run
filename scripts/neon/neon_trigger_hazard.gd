extends Area3D
class_name NeonTriggerHazard

@export var amplitude := 1.3
@export var motion_speed := 1.5
var enabled := true
var _origin_x := 0.0
var _elapsed := 0.0


func _ready() -> void:
	_origin_x = position.x
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if not enabled:
		return
	_elapsed += delta
	position.x = _origin_x + sin(_elapsed * motion_speed) * amplitude


func _on_body_entered(body: Node3D) -> void:
	if body is NeonRunnerPlayer and body.position.y < 0.58:
		body.impact("cross_lane_laser")
