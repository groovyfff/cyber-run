extends SceneTree


func _initialize() -> void:
	var generator := NeonTrackGenerator.new()
	root.add_child(generator)
	var result := generator.validate_templates(50000, 7049)
	print("NEON_ROUTE_STRESS ", JSON.stringify(result))
	quit(0 if int(result.failures) == 0 and int(result.templates) == 35 else 1)
