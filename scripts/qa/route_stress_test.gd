## Route generation stress test — run: godot --headless --path . -s res://scripts/qa/route_stress_test.gd
extends SceneTree

const Factory := preload("res://scripts/gameplay/route_segment_factory.gd")
const ITERATIONS := 10000


func _init() -> void:
	var failures: Array[String] = []
	for i in ITERATIONS:
		var mission := i % 15
		var is_tutorial := mission == 0
		var template: String = Factory.get_template_for_mission(mission, i, is_tutorial)
		if template.is_empty():
			failures.append("seed=%d empty template" % i)
			continue
		if template not in Factory.TEMPLATE_IDS:
			failures.append("seed=%d unknown template %s" % [i, template])
	print("Route stress: %d template transitions, %d failures" % [ITERATIONS, failures.size()])
	if failures.size() > 0:
		for f in failures.slice(0, 10):
			print("  FAIL: ", f)
		quit(1)
	else:
		print("PASS")
		quit(0)
