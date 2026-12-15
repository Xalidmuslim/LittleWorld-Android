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
	game.free_play(0)
	var world = game.world
	require(world.has_method("release_scene"),"Inactive 3D scenes can be released")
	require(world.has_method("drag_between"),"Direct object drag")
	require(world.has_method("free_status"),"Free game state")
	require(game.has_method("save_backup"),"Local data backup")
	if world.has_method("free_status"):
		game.free_play(3)
		world.interact(world.interactives[0])
		require(int(world.free_status().get("fruit_count",0)) == 1,"Fruit is collected")
		world.interact(world.interactives[0])
		require(int(world.free_status().get("fruit_count",0)) == 1,"Cannot duplicate fruit during animation")
		game.free_play(2)
		require(world.drag_between(0,0),"Shape snaps to matching slot")
		require(not world.drag_between(0,0),"Placed shape cannot be duplicated")
		require(not world.drag_between(1,2),"Wrong shape stays unplaced")
		require(world.drag_between(1,1),"Second shape snaps")
		game.free_play(4)
		require(world.drag_between(0,0),"Puzzle piece snaps to matching slot")
		game.free_play(7)
		var pet = world.interactives[0]["node"]
		world.interact(world.interactives[1])
		require(world.free_status().get("pet_state","") == "feeding","Pet enters feeding state")
		game.start_paint()
		require(not world.visible and not is_instance_valid(world.stage),"Canvas releases hidden 3D")
		game.drawing.begin(Vector2(30,30))
		game.drawing.end()
		var old = game.drawing.archive_art()
		require(FileAccess.file_exists(old),"Old drawing remains")
		game.completed["home"] = 7
		game.save_progress()
		var path = "user://test-backup.zip"
		if game.has_method("save_backup"):
			require(game.save_backup(path) == OK,"Backup generated")
			require(FileAccess.file_exists(path),"Backup file exists")
			game.completed["home"] = 1
			game.save_progress()
			require(game.restore_backup(path) == OK,"Backup restores")
			require(int(game.completed.get("home",0)) == 7,"Progress recovered")
			require(FileAccess.file_exists(old),"Drawing preserved")
	game.queue_free()
	await process_frame
	print("V4 failures: ",failures)
	quit(0 if failures == 0 else 1)
