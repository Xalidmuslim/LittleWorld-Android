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
	for file in [progress_path,"user://progress.backup.cfg","user://drawing.png","user://settings.cfg"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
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
	for index in [0,1,2,3,7]:
		game.enter_zone(index)
		require(game.screen == "activity", "Interactive scene opens: %d" % index)
		for task_index in range(3):
			var task = game.current_task()
			var wrong = -1
			for i in range(task["items"].size()):
				if task["items"][i] != task["answer"]:
					wrong = i
					break
			if wrong >= 0:
				game.apply_activity_item(wrong)
				require(game.activity_count == 0,"Incorrect item does not count")
			for i in range(task["items"].size()):
				if task["items"][i] == task["answer"]:
					game.activity_target._drop_data(Vector2.ZERO,{"kind":"activity","id":i})
			await create_timer(0.82).timeout
		require(game.screen == "done","Complete three interactive tasks: %d" % index)
		game.menu()
	game.start_zone(4)
	require(game.puzzle_order.size() == 2,"Beginner puzzle has two parts")
	for i in range(game.puzzle_order.size()):
		var slot = game.puzzle_order[i]
		var payload = {"kind":"puzzle","id":i}
		require(game.puzzle_board[slot]._can_drop_data(Vector2.ZERO,payload),"Puzzle accepts a typed drag payload")
		game.puzzle_board[slot]._drop_data(Vector2.ZERO,payload)
	require(game.screen == "done","Drag payload completes puzzle")
	game.start_zone(4)
	require(game.puzzle_order.size() == 4,"Successful puzzle increases difficulty")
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
