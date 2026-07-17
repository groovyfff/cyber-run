extends SceneTree


func _initialize() -> void:
	var scene: PackedScene = load("res://assets/models/player/neon_runner.glb")
	var root_node := scene.instantiate()
	root.add_child(root_node)
	var animations: Array[String] = []
	var meshes := 0
	var skeleton_bones := 0
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is AnimationPlayer:
			for name in node.get_animation_list(): animations.append(str(name))
		if node is MeshInstance3D: meshes += 1
		if node is Skeleton3D: skeleton_bones = node.get_bone_count()
		for child in node.get_children(): stack.append(child)
	print("NEON_PLAYER_ASSET ", JSON.stringify({"animations":animations,"animation_count":animations.size(),"mesh_instances":meshes,"skeleton_bones":skeleton_bones}))
	quit(0 if animations.size() >= 19 and skeleton_bones >= 18 and meshes == 1 else 1)
