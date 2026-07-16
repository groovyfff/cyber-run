## Visual effects manager
## Creates and manages particle effects, speed lines, hit effects, etc.
extends Node
class_name VFXManager

static func create_hit_effect(pos: Vector3, color: Color = Color(1.0, 0.5, 0.0)) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.position = pos
	particles.emitting = true
	particles.amount = 12
	particles.lifetime = 0.5
	particles.one_shot = true
	particles.explosiveness = 0.9
	
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 60.0
	mat.initial_velocity_min = 3.0
	mat.initial_velocity_max = 8.0
	mat.gravity = Vector3(0, -10, 0)
	mat.scale_min = 0.1
	mat.scale_max = 0.3
	mat.color = color
	particles.process_material = mat
	
	var mesh := SphereMesh.new()
	mesh.radius = 0.1
	mesh.height = 0.2
	particles.draw_pass_1 = mesh
	
	# Auto-cleanup
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.one_shot = true
	timer.autostart = true
	timer.timeout.connect(particles.queue_free)
	particles.add_child(timer)
	
	return particles


static func create_dodge_effect(pos: Vector3) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.position = pos
	particles.emitting = true
	particles.amount = 20
	particles.lifetime = 0.4
	particles.one_shot = true
	particles.explosiveness = 1.0
	
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 0, 1)
	mat.spread = 30.0
	mat.initial_velocity_min = 5.0
	mat.initial_velocity_max = 12.0
	mat.gravity = Vector3.ZERO
	mat.scale_min = 0.05
	mat.scale_max = 0.15
	mat.color = Color(0.0, 0.83, 1.0)
	particles.process_material = mat
	
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.05, 0.05, 0.2)
	particles.draw_pass_1 = mesh
	
	var timer := Timer.new()
	timer.wait_time = 0.8
	timer.one_shot = true
	timer.autostart = true
	timer.timeout.connect(particles.queue_free)
	particles.add_child(timer)
	
	return particles


static func create_shard_collect_effect(pos: Vector3) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.position = pos
	particles.emitting = true
	particles.amount = 8
	particles.lifetime = 0.6
	particles.one_shot = true
	particles.explosiveness = 0.8
	
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 45.0
	mat.initial_velocity_min = 2.0
	mat.initial_velocity_max = 5.0
	mat.gravity = Vector3(0, -5, 0)
	mat.scale_min = 0.05
	mat.scale_max = 0.15
	mat.color = Color(0.0, 0.83, 1.0)
	particles.process_material = mat
	
	var mesh := PrismMesh.new()
	mesh.size = Vector3(0.1, 0.15, 0.1)
	particles.draw_pass_1 = mesh
	
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.one_shot = true
	timer.autostart = true
	timer.timeout.connect(particles.queue_free)
	particles.add_child(timer)
	
	return particles


static func create_defeat_dissolve(pos: Vector3, color: Color = Color(0.8, 0.2, 0.1)) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.position = pos
	particles.emitting = true
	particles.amount = 30
	particles.lifetime = 1.0
	particles.one_shot = true
	particles.explosiveness = 0.7
	
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 90.0
	mat.initial_velocity_min = 1.0
	mat.initial_velocity_max = 4.0
	mat.gravity = Vector3(0, -2, 0)
	mat.scale_min = 0.1
	mat.scale_max = 0.4
	mat.color = color
	particles.process_material = mat
	
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.15, 0.15, 0.15)
	particles.draw_pass_1 = mesh
	
	var timer := Timer.new()
	timer.wait_time = 1.5
	timer.one_shot = true
	timer.autostart = true
	timer.timeout.connect(particles.queue_free)
	particles.add_child(timer)
	
	return particles


static func create_filament_beam(start: Vector3, end: Vector3) -> MeshInstance3D:
	var beam := MeshInstance3D.new()
	
	var direction := end - start
	var length := direction.length()
	
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := length * 0.5
	# Two crossed, tapered ribbons read as tensile light rather than a web.
	for quad in [
		[Vector3(-0.055, 0, -half), Vector3(0.055, 0, -half), Vector3(0.025, 0, half), Vector3(-0.025, 0, half)],
		[Vector3(0, -0.035, -half), Vector3(0, 0.035, -half), Vector3(0, 0.018, half), Vector3(0, -0.018, half)],
	]:
		for ids in [[0, 1, 2], [0, 2, 3]]:
			for id in ids:
				st.add_vertex(quad[id])
	beam.mesh = st.commit()
	
	beam.position = (start + end) * 0.5
	beam.look_at_from_position(beam.position, end)
	
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.0, 0.83, 1.0, 0.8)
	mat.emission_enabled = true
	mat.emission = Color(0.0, 0.83, 1.0)
	mat.emission_energy_multiplier = 3.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	beam.material_override = mat
	var timer := Timer.new()
	timer.wait_time = 0.48
	timer.one_shot = true
	timer.autostart = true
	timer.timeout.connect(beam.queue_free)
	beam.add_child(timer)
	
	return beam


static func create_speed_lines(player_pos: Vector3, count: int = 6) -> Node3D:
	var root := Node3D.new()
	root.name = "SpeedLines"
	
	for i in range(count):
		var line := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.02, 0.02, randf_range(2.0, 5.0))
		line.mesh = box
		
		var angle := randf() * TAU
		var radius := randf_range(1.5, 4.0)
		line.position = player_pos + Vector3(
			cos(angle) * radius,
			sin(angle) * radius * 0.5 + 1.0,
			randf_range(-3.0, -8.0)
		)
		
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 1.0, 1.0, randf_range(0.2, 0.5))
		mat.emission_enabled = true
		mat.emission = Color(0.0, 0.83, 1.0)
		mat.emission_energy_multiplier = 0.5
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.no_depth_test = true
		line.material_override = mat
		root.add_child(line)
	
	# Auto-cleanup
	var timer := Timer.new()
	timer.wait_time = 0.3
	timer.one_shot = true
	timer.autostart = true
	timer.timeout.connect(root.queue_free)
	root.add_child(timer)
	
	return root


static func create_flow_aura(tier: int) -> Node3D:
	"""Creates a visual aura around the player based on flow tier"""
	var root := Node3D.new()
	root.name = "FlowAura"
	
	var colors := [
		Color(0.29, 0.62, 1.0),   # STABLE - blue
		Color(1.0, 0.65, 0.15),   # CHARGED - amber
		Color(0.88, 0.25, 0.98),  # OVERDRIVE - pink/purple
		Color(0.0, 0.9, 1.0),    # RIFTSTATE - bright cyan
	]
	
	var color: Color = colors[clampi(tier, 0, 3)]
	
	if tier >= 1:
		# Ground glow
		var glow := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(1.5, 1.5)
		glow.mesh = plane
		glow.position = Vector3(0, 0.05, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color.r, color.g, color.b, 0.3)
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.0 + float(tier) * 0.5
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.no_depth_test = true
		glow.material_override = mat
		root.add_child(glow)
	
	if tier >= 2:
		# Ring effect
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.6
		torus.outer_radius = 0.7
		ring.mesh = torus
		ring.position = Vector3(0, 0.5, 0)
		var r_mat := StandardMaterial3D.new()
		r_mat.albedo_color = Color(color.r, color.g, color.b, 0.4)
		r_mat.emission_enabled = true
		r_mat.emission = color
		r_mat.emission_energy_multiplier = 2.0
		r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring.material_override = r_mat
		root.add_child(ring)
	
	return root
