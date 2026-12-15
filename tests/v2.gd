extends SceneTree
var failures = 0
func require(condition: bool, message: String):
	if not condition:
		print("FAIL: ", message)
		failures += 1
func _initialize():
	call_deferred("run")
func run():
	var progress_path = "user://progress.cfg"
	var abs_path = ProjectSettings.globalize_path(progress_path)
	if FileAccess.file_exists(progress_path):
		DirAccess.remove_absolute(abs_path)
	var game = load("res://Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.mute = true
	game.limit_minutes = 5
	game.elapsed = 301.0
	require(game.has_method("save_progress"), "Persistent session state")
	if game.has_method("save_progress"):
		game.save_progress()
	root.remove_child(game)
	game.free()
	game = load("res://Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	require(game.elapsed >= 301.0 and game.screen == "rest", "Restart cannot bypass expired session")
	require(game.has_node("WorldLayer"), "World scene exists")
	if game.has_method("new_session"):
		game.new_session()
	game.mute = true
	game.limit_minutes = 0
	game.start_zone(0)
	require(game.has_method("adaptive_choices"), "Adaptive quiz choices")
	if game.has_method("adaptive_choices"):
		require(game.adaptive_choices(DATA_FOR_TEST()).size() == 2, "New player sees two choices")
	game.start_zone(5)
	var pad = game.drawing
	require(pad.has_method("save_art"), "Drawing has persistent storage")
	if pad.has_method("save_art"):
		var down = InputEventScreenTouch.new()
		down.index = 0
		down.pressed = true
		down.position = Vector2(30, 30)
		pad._gui_input(down)
		var motion = InputEventScreenDrag.new()
		motion.index = 0
		motion.position = Vector2(80, 80)
		pad._gui_input(motion)
		var up = InputEventScreenTouch.new()
		up.index = 0
		up.pressed = false
		up.position = Vector2(80, 80)
		pad._gui_input(up)
		require(pad.has_ink(), "Touch paints a stroke")
		pad.save_art()
		game.menu()
		game.start_zone(5)
		require(game.drawing.has_ink(), "Drawing survives leaving screen")
		game.drawing.clear_art()
	game.queue_free()
	await process_frame
	if FileAccess.file_exists(progress_path):
		DirAccess.remove_absolute(abs_path)
	print("V2 failures: ", failures)
	quit(0 if failures == 0 else 1)
func DATA_FOR_TEST() -> Dictionary:
	return {"answer":"bed","choices":["bed","cup","toy"]}
