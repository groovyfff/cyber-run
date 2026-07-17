extends SceneTree


func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/neon/neon_game.tscn")
	var game := scene.instantiate()
	root.add_child(game)
	await process_frame
	game.call("_start_run")
	await create_timer(4.5).timeout
	print("NEON_RUNTIME_PROBE state=",game.state," score=",game.score," player_z=",game.player.position.z)
	quit(0 if game.state == game.RunState.RUNNING and game.score >= 1 else 1)
