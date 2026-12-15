extends SceneTree
# Run with Godot: godot --headless --path . --script res://tests/smoke.gd
var failures = 0
func require(condition: bool, message: String):
	if not condition:
		push_error(message)
		failures += 1
func _initialize():
	call_deferred("run")
func run():
	var game = load("res://Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.mute = true
	game.limit_minutes = 0
	require(game.screen == "menu", "Game opens at menu")
	for i in range(8):
		game.start_zone(i)
		await process_frame
		require(game.screen in ["quiz", "memory", "puzzle", "paint"], "Zone opens: %d" % i)
		game.menu()
	game.start_zone(0)
	var dummy = Button.new()
	game.add_child(dummy)
	game.check_answer("cup", dummy)
	require(game.question_index == 0 and not game.locked, "Wrong answer does not advance")
	game.check_answer("bed", dummy)
	require(game.locked, "Correct answer locks repeated taps")
	await create_timer(1.9).timeout
	require(game.question_index == 1, "Correct answer advances once")
	game.start_zone(4)
	for i in range(game.puzzle_order.size()):
		var slot = game.puzzle_order[i]
		game.select_piece(i)
		game.place_piece(slot)
	require(game.screen == "done", "All correct pieces finish puzzle")
	game.start_zone(6)
	var unique_values = []
	for v in game.memory_values:
		if v not in unique_values:
			unique_values.append(v)
	for v in unique_values:
		var a = game.memory_values.find(v)
		var b = game.memory_values.rfind(v)
		game.flip(a)
		game.flip(b)
		await create_timer(1.05).timeout
	require(game.screen == "done", "All pairs finish memory game")
	game.start_zone(5)
	game.set_ink(Color.RED)
	require(game.drawing.ink == Color.RED, "Drawing color changes")
	game.limit_minutes = 5
	game.elapsed = 301.0
	await process_frame
	await process_frame
	require(game.screen == "rest", "Session limit locks game")
	game.menu()
	require(game.screen == "rest", "Menu cannot bypass expired limit")
	game.gate(true)
	game.gate_answer(str(game.gate_expected), true)
	require(game.screen == "parent", "Adult gate opens settings")
	game.new_session()
	require(game.screen == "menu", "Adult can start a new session")
	game.queue_free()
	print("Smoke failures: ", failures)
	quit(0 if failures == 0 else 1)
