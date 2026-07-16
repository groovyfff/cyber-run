## Lightweight enemy runner using procedural models.
extends CharacterBody3D

signal defeated

@export var max_health: int = 30
var health: int = 30
@export var damage: int = 10
@export var speed: float = 3.0
var lane: int = 0
var is_active: bool = false
var _player: Node3D
var _danger: MeshInstance3D
var _telegraph_started := false


func _ready() -> void:
	health = max_health
	_danger = MeshInstance3D.new()
	_danger.name = "DangerTelegraph"
	_danger.mesh = EnemyRigBuilder._sphere(0.16)
	_danger.position = Vector3(0, 2.0, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#ff375f")
	mat.emission_enabled = true
	mat.emission = Color("#ff173f")
	mat.emission_energy_multiplier = 3.0
	_danger.material_override = mat
	_danger.visible = false
	add_child(_danger)


func _physics_process(delta: float) -> void:
	if not is_active:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player:
		var separation := global_position.distance_to(_player.global_position)
		if separation < 16.0 and not _telegraph_started:
			_telegraph_started = true
			_danger.visible = true
			var anim := get_node_or_null("@Node3D@2/EnemyAnimator")
			if anim == null and get_child_count() > 0:
				anim = get_child(0).get_node_or_null("EnemyAnimator")
			if anim and anim.has_method("play_attack"):
				anim.play_attack()
	# Enemies stay in lane, drift toward player Z
	velocity = Vector3(0, 0, speed * 0.5)
	position.x = lerpf(position.x, float(lane) * 3.0, delta * 4.0)
	move_and_slide()


func activate() -> void:
	is_active = true
	health = max_health
	_telegraph_started = false
	if _danger:
		_danger.visible = false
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
