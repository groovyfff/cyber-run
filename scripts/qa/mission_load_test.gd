extends SceneTree

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await create_timer(0.1).timeout
	for idx in [0, 5, 9, 14]:
		MissionManager.start_mission(idx)
		print("Starting mission idx=", idx, " id=", MissionManager.get_current_mission().get("id", ""))
		var err := change_scene_to_file("res://scenes/gameplay/gameplay.tscn")
		print("  change_scene err=", err)
		var loaded := false
		for _i in range(120):
			await create_timer(0.1).timeout
			if current_scene and current_scene.name == "Gameplay":
				print("  loaded Gameplay OK")
				loaded = true
				break
		if not loaded:
			print("  TIMEOUT scene=", current_scene.name if current_scene else "null")
		await create_timer(0.2).timeout
		change_scene_to_file("res://scenes/menus/menu_root.tscn")
		for _j in range(30):
			await create_timer(0.1).timeout
			if current_scene and current_scene.name == "MenuRoot":
				break
	quit()
