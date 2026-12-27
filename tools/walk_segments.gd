extends SceneTree

# Diagnostic only. These are signal boundaries, not engine subsystem timers.
# Use --headless --fixed-fps 60 so every sample has exactly one physics tick.
class EndMarker extends Node:
	var last_process_us := 0

	func _process(_dt):
		last_process_us = Time.get_ticks_usec()

var physics_us := 0
var ticks := 0

func _initialize():
	run.call_deferred()

func on_physics():
	physics_us = Time.get_ticks_usec()
	ticks += 1

func run():
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	game.warp(0)
	var marker := EndMarker.new()
	marker.process_priority = 1000000
	root.add_child(marker)
	physics_frame.connect(on_physics)
	for i in 60:
		await process_frame
	var rows := []
	for i in 240:
		var start_tick := ticks
		var begin := Time.get_ticks_usec()
		await process_frame
		var end := Time.get_ticks_usec()
		var late := marker.last_process_us
		if ticks != start_tick + 1 or not (begin <= late and late <= physics_us and physics_us <= end):
			printerr("Unexpected signal order. Run with --fixed-fps 60.")
			quit(1)
			return
		rows.append([end - begin, late - begin, physics_us - late, end - physics_us])
	print("SEGMENTS ", JSON.stringify({"columns_us": ["loop", "process_to_marker",
			"marker_to_physics", "physics_to_process"], "samples": rows}))
	quit()
