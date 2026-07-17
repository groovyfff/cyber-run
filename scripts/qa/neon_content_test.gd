extends SceneTree

const GENERATOR := preload("res://scripts/neon/neon_track_generator.gd")
const KINDS := ["energy_wall", "low_energy_beam", "high_sweeping_beam", "data_pylon", "rotating_gate", "pulse_mine", "moving_lane_block", "collapsing_panel", "compression_wall", "alternating_barrier", "cross_lane_laser", "digital_debris", "overhead_frame", "launch_ramp", "gravity_strip"]

func _initialize() -> void:
	var generator := GENERATOR.new()
	root.add_child(generator)
	await process_frame
	var rows := []
	var failures := []
	for kind in KINDS:
		var holder := Node3D.new()
		root.add_child(holder)
		generator._add_obstacle(holder, kind, 1, -6.0)
		await process_frame
		var meshes := _count_type(holder, "MeshInstance3D")
		var collisions := _count_type(holder, "CollisionShape3D")
		var physics := _count_physics(holder)
		rows.append({"kind": kind, "meshes": meshes, "collision_shapes": collisions, "physics_nodes": physics})
		if meshes < 1 or collisions < 1 or physics < 1:
			failures.append(kind)
		holder.queue_free()
	print("NEON_CONTENT_TEST ", JSON.stringify({"obstacle_types": KINDS.size(), "rows": rows, "failures": failures}))
	quit(0 if failures.is_empty() else 1)

func _count_type(node: Node, class_name_value: String) -> int:
	var count := 1 if node.is_class(class_name_value) else 0
	for child in node.get_children():
		count += _count_type(child, class_name_value)
	return count

func _count_physics(node: Node) -> int:
	var count := 1 if node is CollisionObject3D else 0
	for child in node.get_children():
		count += _count_physics(child)
	return count
