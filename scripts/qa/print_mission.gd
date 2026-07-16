extends SceneTree

func _initialize() -> void:
	var mm: Node = load("res://scripts/gameplay/mission_manager.gd").new()
	mm._ready()
	for i in [4, 5, 9, 14]:
		var m: Dictionary = mm.missions[i]
		print("idx=%d id=%s boss=%s district=%d" % [i, m.get("id"), m.get("boss_id"), m.get("district")])
	quit()
