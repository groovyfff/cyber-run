## Lightweight enemy runner using procedural models.
extends CharacterBody3D

signal defeated

@export var max_health: int = 30
var health: int = 30
@export var damage: int = 10
@export var speed: float = 3.0
var lane: int = 0
var is_active: bool = false


func _ready() -> void:
	health = max_health


func _physics_process(delta: float) -> void:
	if not is_active:
		return
	# Enemies stay in lane, drift toward player Z
	velocity = Vector3(0, 0, speed * 0.5)
	position.x = lerpf(position.x, float(lane) * 3.0, delta * 4.0)
	move_and_slide()


func activate() -> void:
	is_active = true
	health = max_health
	visible = true


func take_damage(amount: int) -> void:
	if not is_active:
		return
	health -= amount
	_flash_hit()
	if health <= 0:
		defeat()


func is_defeated() -> bool:
	return health <= 0


func defeat() -> void:
	is_active = false
	defeated.emit(self)
	if get_parent():
		var parent := get_parent().get_parent()
		if parent:
			parent.add_child(VFXManager.create_defeat_dissolve(global_position, Color(0.5, 0.0, 1.0)))
	_dissolve()


func get_damage() -> int:
	return damage


func _dissolve() -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(0.1, 0.1, 0.1), 0.35)
	tw.tween_callback(queue_free)


func _flash_hit() -> void:
	for child in get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if mi.material_override is StandardMaterial3D:
				var mat := mi.material_override as StandardMaterial3D
				var orig := mat.albedo_color
				mat.albedo_color = Color.WHITE
				var tw := create_tween()
				tw.tween_property(mat, "albedo_color", orig, 0.12)
