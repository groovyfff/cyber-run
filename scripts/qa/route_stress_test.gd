## Route generation stress test — run: godot --headless --path . -s res://scripts/qa/route_stress_test.gd
extends SceneTree

const Factory := preload("res://scripts/gameplay/route_segment_factory.gd")
const ITERATIONS := 10000


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var instantiated: Dictionary = {}
	for i in ITERATIONS:
		var mission := i % 15
		var is_tutorial := mission == 0
		var template: String = Factory.get_template_for_mission(mission, i, is_tutorial)
		if template.is_empty():
			failures.append("seed=%d empty template" % i)
			continue
		if template not in Factory.TEMPLATE_IDS:
			failures.append("seed=%d unknown template %s" % [i, template])
			continue
		# Build every canonical template at least once. Transition iterations remain
		# cheap while real construction catches invalid resources/node trees.
		if not instantiated.has(template):
			var segment := Factory.build_segment(template, mission % 3)
			if segment == null or segment.get_meta("segment_length", 0.0) <= 0.0:
				failures.append("seed=%d failed to build %s" % [i, template])
			else:
				root.add_child(segment)
				instantiated[template] = true
				segment.queue_free()
	# Templates reserved for set pieces may not be selected by the campaign pool;
	# they still have to build successfully.
	for template in Factory.TEMPLATE_IDS:
		if instantiated.has(template):
			continue
		var segment := Factory.build_segment(template, 0)
		if segment == null:
			failures.append("canonical template failed to build: %s" % template)
		else:
			root.add_child(segment)
			instantiated[template] = true
			segment.queue_free()
	# Flush queued nodes and rendering resources before ending the process.
	await process_frame
	await process_frame
	await process_frame
	print("Route stress: %d template transitions, %d failures" % [ITERATIONS, failures.size()])
	print("Canonical templates built: %d/%d" % [instantiated.size(), Factory.TEMPLATE_IDS.size()])
	if failures.size() > 0:
		for f in failures.slice(0, 10):
			print("  FAIL: ", f)
		quit(1)
	else:
		print("PASS")
		quit(0)
