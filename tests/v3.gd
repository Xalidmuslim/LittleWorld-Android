extends SceneTree
var failures = 0
func require(ok: bool, message: String):
	if not ok:
		failures += 1
		print("FAIL: ",message)
func _initialize():
	call_deferred("run")
func run():
	var game = load("res://Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.mute = true
	game.limit_minutes = 0
	require(game.has_method("free_play"),"Free play is available")
	require(game.world.has_method("interact"),"Direct 3D object interactions")
	require(game.has_method("show_gallery"),"Drawing gallery")
	if game.has_method("free_play"):
		for i in range(8):
			game.free_play(i)
			await process_frame
			require(game.screen == "free","Free zone opens: %d" % i)
			require(game.world.interactives.size() >= 3,"Three or more 3D props")
			var item = game.world.interactives[0]
			var count = game.world.interaction_count
			game.world.interact(item)
			require(game.world.interaction_count == count+1,"3D action registered")
		game.start_paint()
		game.drawing.begin(Vector2(30,30))
		game.drawing.end()
		require(game.drawing.has_method("archive_art"),"Multiple saved drawings")
		if game.drawing.has_method("archive_art"):
			var first = game.drawing.archive_art()
			var second = game.drawing.archive_art()
			require(not first.is_empty() and not second.is_empty() and first != second,"Distinct saved drawings")
			require(FileAccess.file_exists(first) and FileAccess.file_exists(second),"Gallery files persist")
		game.show_gallery()
		require(game.screen == "gallery","Gallery screen")
		game.free_play(0)
		game.limit_minutes = 5
		game.elapsed = 301.0
		await process_frame
		await process_frame
		require(game.screen == "rest","Free play obeys session limit")
	game.queue_free()
	await process_frame
	print("V3 failures: ",failures)
	quit(0 if failures == 0 else 1)
