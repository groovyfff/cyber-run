## Level segment builder - creates procedural rooftop segments
## Generates modular city geometry using CSG and MeshInstance3D
extends Node
class_name SegmentBuilder

const LANE_WIDTH := 3.0
const SEGMENT_LENGTH := 50.0
const BUILDING_MIN_HEIGHT := 5.0
const BUILDING_MAX_HEIGHT := 40.0

# District color palettes
const DISTRICT_COLORS := {
	0: { # Meridian Heights - bright, daytime
		"primary": Color(0.62, 0.76, 0.86),
		"secondary": Color(0.24, 0.42, 0.58),
		"accent": Color(0.0, 0.83, 1.0),
		"ground": Color(0.16, 0.23, 0.32),
		"glass": Color(0.3, 0.6, 0.9, 0.5),
	},
	1: { # Foundry Arc - industrial, dusk
		"primary": Color(0.5, 0.35, 0.25),
		"secondary": Color(0.4, 0.3, 0.25),
		"accent": Color(1.0, 0.65, 0.15),
		"ground": Color(0.35, 0.3, 0.28),
		"glass": Color(0.8, 0.4, 0.1, 0.5),
	},
	2: { # Null Verge - fractured, night
		"primary": Color(0.15, 0.1, 0.25),
		"secondary": Color(0.1, 0.08, 0.2),
		"accent": Color(0.5, 0.0, 1.0),
		"ground": Color(0.12, 0.1, 0.18),
		"glass": Color(0.4, 0.0, 0.8, 0.5),
	},
}

static func create_rooftop_platform(length: float, district: int) -> Node3D:
	var root := Node3D.new()
	root.name = "RooftopPlatform"

	var colors: Dictionary = DISTRICT_COLORS.get(district, DISTRICT_COLORS[0])
	
	# Authored chamfered roof deck — a custom ArrayMesh rather than a visible
	# debug BoxMesh. Collision remains a cheap invisible box.
	var surface := MeshInstance3D.new()
	surface.mesh = _deck_mesh(LANE_WIDTH * 3.0 + 1.0, length, 0.5)
	surface.position = Vector3(0, 0, 0)
	
	var surface_mat := StandardMaterial3D.new()
	surface_mat.albedo_color = colors["ground"]
	surface_mat.roughness = 0.8
	surface_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.material_override = surface_mat
	root.add_child(surface)

	# Three inset runway plates break up the surface and visually lock each lane.
	for lane in [-1, 0, 1]:
		var plate := MeshInstance3D.new()
		plate.mesh = _chamfered_panel_mesh(2.62, length - 1.2, 0.035)
		plate.position = Vector3(float(lane) * LANE_WIDTH, 0.018, -0.6)
		var pm := StandardMaterial3D.new()
		pm.albedo_color = colors["ground"].lightened(0.07 if lane == 0 else 0.035)
		pm.metallic = 0.25
		pm.roughness = 0.65
		pm.cull_mode = BaseMaterial3D.CULL_DISABLED
		plate.material_override = pm
		root.add_child(plate)
	
	# Collision for running surface
	var static_body := StaticBody3D.new()
	static_body.position = Vector3(0, -0.25, -length * 0.5)
	static_body.collision_layer = 64 # layer 7 = ground
	var col_shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(LANE_WIDTH * 3.0 + 1.0, 0.5, length)
	col_shape.shape = box_shape
	static_body.add_child(col_shape)
	root.add_child(static_body)
	
	# Lane markings
	for lane in [-1, 1]:
		var divider_pos := float(lane) * LANE_WIDTH * 0.5
		var divider := MeshInstance3D.new()
		divider.mesh = _chamfered_panel_mesh(0.055, length - 1.0, 0.025)
		divider.position = Vector3(divider_pos, 0.045, -0.5)
		var div_mat := StandardMaterial3D.new()
		div_mat.albedo_color = colors["accent"] * 0.5
		div_mat.emission_enabled = true
		div_mat.emission = colors["accent"]
		div_mat.emission_energy_multiplier = 2.0
		div_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		divider.material_override = div_mat
		root.add_child(divider)

	# Rhythmic navigation dashes reinforce speed and make lane depth readable.
	var dash_mat := StandardMaterial3D.new()
	dash_mat.albedo_color = colors["accent"]
	dash_mat.emission_enabled = true
	dash_mat.emission = colors["accent"]
	dash_mat.emission_energy_multiplier = 2.4
	dash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for z in range(3, int(length), 7):
		for x in [-1.5, 1.5]:
			var dash := MeshInstance3D.new()
			dash.mesh = _chamfered_panel_mesh(0.11, 2.2, 0.02)
			dash.position = Vector3(x, 0.065, -float(z))
			dash.material_override = dash_mat
			root.add_child(dash)

	# Open safety rails: custom faceted beams plus pylons retain skyline views.
	for side_i in [-1, 1]:
		var edge := MeshInstance3D.new()
		edge.mesh = _chamfered_panel_mesh(0.18, length, 0.16)
		var x_pos: float = float(side_i) * (LANE_WIDTH * 1.5 + 0.65)
		edge.position = Vector3(x_pos, 0.62, 0)
		var edge_mat := StandardMaterial3D.new()
		edge_mat.albedo_color = colors["primary"]
		edge.material_override = edge_mat
		root.add_child(edge)
		for z in range(0, int(length) + 1, 6):
			var pylon := MeshInstance3D.new()
			pylon.mesh = _vertical_pylon_mesh()
			pylon.position = Vector3(x_pos, 0, -float(z))
			pylon.material_override = edge_mat
			root.add_child(pylon)

		# Edge collision
		var edge_body := StaticBody3D.new()
		edge_body.position = Vector3(x_pos, 0.25, -length * 0.5)
		edge_body.collision_layer = 32 # layer 6 = walls
		var edge_col := CollisionShape3D.new()
		var edge_shape := BoxShape3D.new()
		edge_shape.size = Vector3(0.3, 1.0, length)
		edge_col.shape = edge_shape
		edge_body.add_child(edge_col)
		root.add_child(edge_body)
	
	add_district_props(root, district, length)
	add_foreground_kit(root, district, length)
	return root


static func _deck_mesh(width: float, length: float, depth: float) -> ArrayMesh:
	var half := width * 0.5
	var vertices: Array[Vector3] = [
		Vector3(-half, 0, 0), Vector3(half, 0, 0), Vector3(half, 0, -length), Vector3(-half, 0, -length),
		Vector3(-half - 0.28, -0.18, 0), Vector3(half + 0.28, -0.18, 0), Vector3(half + 0.28, -0.18, -length), Vector3(-half - 0.28, -0.18, -length),
		Vector3(-half, -depth, 0), Vector3(half, -depth, 0), Vector3(half, -depth, -length), Vector3(-half, -depth, -length),
	]
	var tris := [
		[0, 1, 2], [0, 2, 3], [0, 4, 5], [0, 5, 1], [3, 2, 6], [3, 6, 7],
		[0, 3, 7], [0, 7, 4], [1, 5, 6], [1, 6, 2], [4, 7, 11], [4, 11, 8],
		[5, 9, 10], [5, 10, 6], [8, 11, 10], [8, 10, 9],
	]
	return _surface_from_tris(vertices, tris)


static func _chamfered_panel_mesh(width: float, length: float, height: float) -> ArrayMesh:
	var x := width * 0.5
	var c := minf(0.16, x * 0.35)
	var z0 := 0.0
	var z1 := -length
	var vertices: Array[Vector3] = [
		Vector3(-x + c, height, z0), Vector3(x - c, height, z0), Vector3(x, height, z0 - c),
		Vector3(x, height, z1 + c), Vector3(x - c, height, z1), Vector3(-x + c, height, z1),
		Vector3(-x, height, z1 + c), Vector3(-x, height, z0 - c),
	]
	var tris := [[0, 1, 2], [0, 2, 7], [7, 2, 3], [7, 3, 6], [6, 3, 4], [6, 4, 5]]
	return _surface_from_tris(vertices, tris)


static func _vertical_pylon_mesh() -> ArrayMesh:
	var vertices: Array[Vector3] = [
		Vector3(-0.13, 0, -0.12), Vector3(0.13, 0, -0.12), Vector3(0.09, 0.85, -0.08), Vector3(-0.09, 0.85, -0.08),
		Vector3(-0.13, 0, 0.12), Vector3(0.13, 0, 0.12), Vector3(0.09, 0.85, 0.08), Vector3(-0.09, 0.85, 0.08),
	]
	var tris := [[0,1,2],[0,2,3],[4,7,6],[4,6,5],[0,4,5],[0,5,1],[3,2,6],[3,6,7],[1,5,6],[1,6,2],[0,3,7],[0,7,4]]
	return _surface_from_tris(vertices, tris)


static func _surface_from_tris(vertices: Array[Vector3], tris: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ids in tris:
		var a: Vector3 = vertices[ids[0]]
		var b: Vector3 = vertices[ids[1]]
		var c: Vector3 = vertices[ids[2]]
		var n := (b - a).cross(c - a).normalized()
		for v in [a, b, c]:
			st.set_normal(n)
			st.add_vertex(v)
	return st.commit()


static func add_foreground_kit(root: Node3D, district: int, length: float) -> void:
	"""Foreground art pass — rooftop modules, barriers, machinery along the run path."""
	var colors: Dictionary = DISTRICT_COLORS.get(district, DISTRICT_COLORS[0])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(district) + str(int(length)))

	# Rooftop surface modules — three height variations
	for i in range(1):
		var mod := MeshInstance3D.new()
		var mod_box := BoxMesh.new()
		var mod_w := rng.randf_range(2.5, 4.5)
		var mod_h := rng.randf_range(0.08, 0.25)
		mod_box.size = Vector3(mod_w, mod_h, rng.randf_range(3.0, 6.0))
		mod.mesh = mod_box
		var side: float = -1.0 if i % 2 == 0 else 1.0
		mod.position = Vector3(
			side * rng.randf_range(4.5, 6.5),
			mod_h * 0.5,
			-rng.randf_range(8.0, length - 8.0)
		)
		var mod_mat := StandardMaterial3D.new()
		mod_mat.albedo_color = colors["ground"].lerp(colors["primary"], rng.randf())
		mod_mat.roughness = 0.75
		mod.material_override = mod_mat
		root.add_child(mod)

	# Edge barriers with facade variation
	for side_i in [-1, 1]:
		for f in range(1):
			var facade := MeshInstance3D.new()
			var fbox := BoxMesh.new()
			var fh := rng.randf_range(1.2, 2.4)
			fbox.size = Vector3(0.4, fh, rng.randf_range(4.0, 8.0))
			facade.mesh = fbox
			facade.position = Vector3(
				float(side_i) * (LANE_WIDTH * 1.5 + 0.9),
				fh * 0.5 + 0.1,
				-length * (0.2 + float(f) * 0.25)
			)
			var f_mat := StandardMaterial3D.new()
			f_mat.albedo_color = colors["primary"].lerp(colors["secondary"], float(f) / 2.0)
			facade.material_override = f_mat
			root.add_child(facade)

	match district:
		0: # Meridian Heights
			for i in range(2):
				var planter := MeshInstance3D.new()
				var pbox := BoxMesh.new()
				pbox.size = Vector3(1.2, 0.35, 0.8)
				planter.mesh = pbox
				planter.position = Vector3(
					rng.randf_range(-5.5, 5.5), 0.18,
					-rng.randf_range(10.0, length - 10.0)
				)
				var pm := StandardMaterial3D.new()
				pm.albedo_color = Color(0.25, 0.45, 0.3)
				planter.material_override = pm
				root.add_child(planter)
				var glass := MeshInstance3D.new()
				var gbox := BoxMesh.new()
				gbox.size = Vector3(0.9, 0.6, 0.05)
				glass.mesh = gbox
				glass.position = planter.position + Vector3(0, 0.5, 0.45)
				var gm := StandardMaterial3D.new()
				gm.albedo_color = colors["glass"]
				gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				gm.emission_enabled = true
				gm.emission = colors["accent"] * 0.2
				glass.material_override = gm
				root.add_child(glass)
			var solar := MeshInstance3D.new()
			var sbox := BoxMesh.new()
			sbox.size = Vector3(3.5, 0.06, 2.0)
			solar.mesh = sbox
			solar.position = Vector3(-5.5, 0.12, -length * 0.45)
			solar.rotation_degrees = Vector3(12, 15, 0)
			var sm := StandardMaterial3D.new()
			sm.albedo_color = Color(0.15, 0.35, 0.65)
			sm.metallic = 0.7
			sm.emission_enabled = true
			sm.emission = colors["accent"] * 0.1
			solar.material_override = sm
			root.add_child(solar)
		1: # Foundry Arc
			for i in range(2):
				var vent := MeshInstance3D.new()
				var vbox := BoxMesh.new()
				vbox.size = Vector3(0.8, 0.3, 0.8)
				vent.mesh = vbox
				vent.position = Vector3(
					rng.randf_range(-5.0, 5.0), 0.15,
					-rng.randf_range(12.0, length - 12.0)
				)
				var vm := StandardMaterial3D.new()
				vm.albedo_color = Color(0.35, 0.28, 0.22)
				vm.emission_enabled = true
				vm.emission = colors["accent"] * 0.35
				vent.material_override = vm
				root.add_child(vent)
			var rail := MeshInstance3D.new()
			var rbox := BoxMesh.new()
			rbox.size = Vector3(0.08, 0.08, length * 0.6)
			rail.mesh = rbox
			rail.position = Vector3(5.8, 0.5, -length * 0.35)
			var rm := StandardMaterial3D.new()
			rm.albedo_color = Color(0.55, 0.5, 0.45)
			rm.metallic = 0.8
			rail.material_override = rm
			root.add_child(rail)
			var warn := MeshInstance3D.new()
			var wbox := BoxMesh.new()
			wbox.size = Vector3(1.4, 0.6, 0.05)
			warn.mesh = wbox
			warn.position = Vector3(-5.2, 1.1, -length * 0.2)
			var wm := StandardMaterial3D.new()
			wm.albedo_color = Color(0.9, 0.55, 0.1)
			wm.emission_enabled = true
			wm.emission = Color(1.0, 0.5, 0.0)
			wm.emission_energy_multiplier = 0.8
			warn.material_override = wm
			root.add_child(warn)
		2: # Null Verge
			for i in range(3):
				var frag := MeshInstance3D.new()
				var mesh_type := i % 3
				var fmesh: Mesh
				if mesh_type == 0:
					var fbox := BoxMesh.new()
					fbox.size = Vector3(rng.randf_range(1.0, 2.5), rng.randf_range(0.3, 1.2), rng.randf_range(0.8, 2.0))
					fmesh = fbox
				elif mesh_type == 1:
					var prism := PrismMesh.new()
					prism.size = Vector3(1.2, 1.5, 0.8)
					fmesh = prism
				else:
					var cyl := CylinderMesh.new()
					cyl.top_radius = 0.15
					cyl.bottom_radius = 0.15
					cyl.height = rng.randf_range(1.5, 3.0)
					fmesh = cyl
				frag.mesh = fmesh
				frag.position = Vector3(
					rng.randf_range(-6.0, 6.0),
					rng.randf_range(-1.5, 2.5),
					-rng.randf_range(5.0, length - 5.0)
				)
				frag.rotation_degrees = Vector3(
					rng.randf_range(-25, 25), rng.randf_range(0, 360), rng.randf_range(-25, 25)
				)
				var fm := StandardMaterial3D.new()
				fm.albedo_color = colors["secondary"]
				fm.emission_enabled = true
				fm.emission = colors["accent"] * rng.randf_range(0.3, 0.6)
				frag.material_override = fm
				root.add_child(frag)
			var neon := MeshInstance3D.new()
			var nbox := BoxMesh.new()
			nbox.size = Vector3(2.0, 0.04, 8.0)
			neon.mesh = nbox
			neon.position = Vector3(0, 0.02, -length * 0.5)
			var nm := StandardMaterial3D.new()
			nm.albedo_color = colors["accent"]
			nm.emission_enabled = true
			nm.emission = colors["accent"]
			nm.emission_energy_multiplier = 2.0
			neon.material_override = nm
			root.add_child(neon)


static func add_district_props(root: Node3D, district: int, length: float) -> void:
	var colors: Dictionary = DISTRICT_COLORS.get(district, DISTRICT_COLORS[0])
	match district:
		0:
			# Solar panels + crane
			for i in range(1):
				var panel := MeshInstance3D.new()
				var pbox := BoxMesh.new()
				pbox.size = Vector3(2.0, 0.08, 1.2)
				panel.mesh = pbox
				panel.position = Vector3(-5.0 + i * 0.5, 0.1, -10.0 - i * 12.0)
				var pm := StandardMaterial3D.new()
				pm.albedo_color = Color(0.2, 0.4, 0.7)
				pm.metallic = 0.6
				pm.emission_enabled = true
				pm.emission = colors["accent"] * 0.15
				panel.material_override = pm
				root.add_child(panel)
			var crane := MeshInstance3D.new()
			var cbox := BoxMesh.new()
			cbox.size = Vector3(0.15, 8.0, 0.15)
			crane.mesh = cbox
			crane.position = Vector3(6.0, 4.0, -length * 0.6)
			crane.material_override = StandardMaterial3D.new()
			(crane.material_override as StandardMaterial3D).albedo_color = Color(0.9, 0.75, 0.2)
			root.add_child(crane)
		1:
			for i in range(1):
				var pipe := MeshInstance3D.new()
				var cyl := CylinderMesh.new()
				cyl.top_radius = 0.25
				cyl.bottom_radius = 0.25
				cyl.height = length * 0.4
				pipe.mesh = cyl
				pipe.rotation_degrees = Vector3(0, 0, 90)
				pipe.position = Vector3(5.5, 1.5, -length * 0.3 - i * 8.0)
				var pipe_mat := StandardMaterial3D.new()
				pipe_mat.albedo_color = colors["primary"]
				pipe_mat.emission_enabled = true
				pipe_mat.emission = colors["accent"] * 0.2
				pipe.material_override = pipe_mat
				root.add_child(pipe)
		2:
			for i in range(2):
				var float_chunk := MeshInstance3D.new()
				var fbox := BoxMesh.new()
				fbox.size = Vector3(randf_range(1.5, 3.0), randf_range(0.5, 2.0), randf_range(1.0, 2.5))
				float_chunk.mesh = fbox
				float_chunk.position = Vector3(randf_range(-6.0, 6.0), randf_range(-2.0, 4.0), -randf() * length)
				var fm := StandardMaterial3D.new()
				fm.albedo_color = colors["secondary"]
				fm.emission_enabled = true
				fm.emission = colors["accent"] * 0.35
				float_chunk.material_override = fm
				root.add_child(float_chunk)


static func create_building_decoration(district: int, side: int, z_pos: float) -> Node3D:
	var root := Node3D.new()
	var colors: Dictionary = DISTRICT_COLORS.get(district, DISTRICT_COLORS[0])
	
	var height := randf_range(BUILDING_MIN_HEIGHT, BUILDING_MAX_HEIGHT)
	var width := randf_range(3.0, 8.0)
	var depth := randf_range(4.0, 10.0)
	
	var building := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width, height, depth)
	building.mesh = box
	
	var x_offset: float = float(side) * (LANE_WIDTH * 1.5 + 2.0 + width * 0.5)
	building.position = Vector3(x_offset, -height * 0.5 + randf_range(-3.0, 0.0), z_pos)
	
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colors["primary"].lerp(colors["secondary"], randf())
	building.material_override = mat
	root.add_child(building)
	
	# Windows (emissive strips)
	var window_count := int(height / 3.0)
	for i in range(min(window_count, 1)):
		var window := MeshInstance3D.new()
		var w_box := BoxMesh.new()
		var w_width := width * 0.8
		w_box.size = Vector3(w_width, 0.4, 0.05)
		window.mesh = w_box
		var y_pos := -height * 0.5 + float(i) * 3.0 + 1.5
		window.position = building.position + Vector3(0, y_pos, depth * 0.5 + 0.03)

		var w_mat := StandardMaterial3D.new()
		w_mat.albedo_color = colors["glass"]
		w_mat.emission_enabled = true
		w_mat.emission = colors["accent"] * (0.1 + randf() * 0.2)
		w_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		window.material_override = w_mat
		root.add_child(window)
	
	return root


static func create_obstacle_barrier(lane: int, height: float = 1.5) -> Node3D:
	var root := Node3D.new()
	root.name = "Obstacle_Barrier"
	
	var mesh := MeshInstance3D.new()
	mesh.mesh = ModularHeroBuilder._module(Vector3(LANE_WIDTH * 0.8, height, 0.62), 0.72)
	mesh.position = Vector3(float(lane) * LANE_WIDTH, height * 0.5, 0)
	
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.2, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.12, 0.06)
	mat.emission_energy_multiplier = 0.7
	mesh.material_override = mat
	root.add_child(mesh)
	
	# Collision
	var area := Area3D.new()
	area.position = mesh.position
	area.collision_layer = 2 # obstacles
	area.collision_mask = 1 # player
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(LANE_WIDTH * 0.8, height, 0.5)
	col.shape = shape
	area.add_child(col)
	root.add_child(area)
	
	# Metadata
	area.set_meta("obstacle_type", "barrier")
	area.set_meta("requires_jump", height > 1.0)
	area.set_meta("requires_slide", false)
	
	return root


static func create_obstacle_low(lane: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Obstacle_Low"
	
	var mesh := MeshInstance3D.new()
	mesh.mesh = ModularHeroBuilder._module(Vector3(LANE_WIDTH * 0.86, 0.48, 0.72), 0.55)
	mesh.position = Vector3(float(lane) * LANE_WIDTH, 1.62, 0)
	
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.6, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(0.9, 0.6, 0.1) * 0.2
	mesh.material_override = mat
	root.add_child(mesh)
	
	var area := Area3D.new()
	area.position = mesh.position
	area.collision_layer = 2
	area.collision_mask = 1
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(LANE_WIDTH * 0.86, 0.48, 0.72)
	col.shape = shape
	area.add_child(col)
	root.add_child(area)
	
	area.set_meta("obstacle_type", "low_barrier")
	area.set_meta("requires_jump", false)
	area.set_meta("requires_slide", true)
	
	return root


static func create_obstacle_full_wall(gap_lane: int) -> Node3D:
	"""Wall with one lane gap - forces specific lane"""
	var root := Node3D.new()
	root.name = "Obstacle_FullWall"
	
	for lane in [-1, 0, 1]:
		if lane == gap_lane:
			continue
		var mesh := MeshInstance3D.new()
		mesh.mesh = ModularHeroBuilder._module(Vector3(LANE_WIDTH * 0.9, 3.0, 0.55), 0.82)
		mesh.position = Vector3(float(lane) * LANE_WIDTH, 1.5, 0)
		
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.6, 0.15, 0.15)
		mat.emission_enabled = true
		mat.emission = Color(0.8, 0.1, 0.1) * 0.2
		mesh.material_override = mat
		root.add_child(mesh)
		
		var area := Area3D.new()
		area.position = mesh.position
		area.collision_layer = 2
		area.collision_mask = 1
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(LANE_WIDTH * 0.9, 3.0, 0.4)
		col.shape = shape
		area.add_child(col)
		root.add_child(area)
		area.set_meta("obstacle_type", "wall")
	
	return root


static func create_shard_pickup(lane: int, height: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "AetherShard"
	
	# Glowing crystal shape (octahedron approximation via two pyramids)
	var mesh := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.4, 0.6, 0.4)
	mesh.mesh = prism
	mesh.position = Vector3(float(lane) * LANE_WIDTH, height, 0)
	mesh.rotation_degrees = Vector3(0, 45, 0)
	
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.0, 0.83, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.0, 0.83, 1.0)
	mat.emission_energy_multiplier = 2.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.8
	mesh.material_override = mat
	root.add_child(mesh)
	
	# Collection area
	var area := Area3D.new()
	area.position = mesh.position
	area.collision_layer = 8 # collectibles
	area.collision_mask = 1 # player
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	col.shape = sphere
	area.add_child(col)
	root.add_child(area)
	
	area.set_meta("pickup_type", "shard")
	area.set_meta("value", 1)
	
	# Rotation animation via script
	var script := GDScript.new()
	script.source_code = """extends Node3D

var rot_speed := 2.0
var bob_speed := 1.5
var bob_height := 0.3
var base_y := 0.0

func _ready():
	base_y = position.y

func _process(delta):
	rotation.y += rot_speed * delta
	position.y = base_y + sin(Time.get_ticks_msec() * 0.001 * bob_speed) * bob_height
"""
	root.set_script(script)
	
	return root


static func create_shard_chain(lane: int, count: int = 5, spacing: float = 3.0, height: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "ShardChain"
	
	for i in range(count):
		var shard := create_shard_pickup(lane, height)
		shard.position.z = -float(i) * spacing
		root.add_child(shard)
	
	return root


static func create_filament_anchor(position: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "FilamentAnchor"
	
	# Glowing anchor point
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	mesh.mesh = sphere
	mesh.position = position
	
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.0, 0.83, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.0, 0.83, 1.0)
	mat.emission_energy_multiplier = 3.0
	mesh.material_override = mat
	root.add_child(mesh)
	
	# Ring indicator
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.6
	torus.outer_radius = 0.8
	ring.mesh = torus
	ring.position = position
	
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.0, 0.83, 1.0, 0.5)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.0, 0.83, 1.0) * 0.5
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = ring_mat
	root.add_child(ring)
	
	# Trigger area
	var area := Area3D.new()
	area.position = position
	area.collision_layer = 16 # triggers
	area.collision_mask = 1
	var col := CollisionShape3D.new()
	var col_sphere := SphereShape3D.new()
	col_sphere.radius = 3.0
	col.shape = col_sphere
	area.add_child(col)
	root.add_child(area)
	
	area.set_meta("anchor_type", "filament")
	
	return root


static func create_wall_run_zone(side: int, length: float = 10.0, z_start: float = 0.0) -> Node3D:
	var root := Node3D.new()
	root.name = "WallRunZone"
	
	# Keep the wall outside the track while overlapping its trigger with the
	# outer playable lane. The previous +/-5.5 position was unreachable.
	var x_pos: float = float(side) * (LANE_WIDTH + 1.0)
	
	# Visual wall
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.5, 5.0, length)
	mesh.mesh = box
	mesh.position = Vector3(x_pos, 2.5, z_start - length * 0.5)
	
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.35, 0.4)
	mat.emission_enabled = true
	mat.emission = Color(0.0, 0.83, 1.0) * 0.1
	mesh.material_override = mat
	root.add_child(mesh)
	
	# Wall run trigger
	var area := Area3D.new()
	area.position = Vector3(x_pos - side * 0.5, 2.0, z_start - length * 0.5)
	area.collision_layer = 16
	area.collision_mask = 1
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.5, 4.0, length)
	col.shape = shape
	area.add_child(col)
	root.add_child(area)
	
	area.set_meta("wall_run_side", side)
	area.set_meta("wall_run_length", length)
	
	# Guide lights
	var light_count := int(length / 3.0)
	for i in range(light_count):
		var light_mesh := MeshInstance3D.new()
		var light_box := BoxMesh.new()
		light_box.size = Vector3(0.1, 0.3, 0.1)
		light_mesh.mesh = light_box
		var z := z_start - float(i) * 3.0 - 1.5
		light_mesh.position = Vector3(x_pos - side * 0.3, 1.5, z)
		var l_mat := StandardMaterial3D.new()
		l_mat.albedo_color = Color(0.0, 0.83, 1.0)
		l_mat.emission_enabled = true
		l_mat.emission = Color(0.0, 0.83, 1.0)
		l_mat.emission_energy_multiplier = 2.0
		light_mesh.material_override = l_mat
		root.add_child(light_mesh)
	
	return root
