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
	require(game.world.has_method("art_report"),"Imported art pipeline available")
	if game.world.has_method("art_report"):
		for i in range(8):
			game.free_play(i)
			await process_frame
			var report = game.world.art_report()
			require(int(report.get("instances",0)) > 0,"Imported GLB in free scene %d" % i)
			require(int(report.get("missing",0)) == 0,"All required assets loaded")
			if i in [1,7]:
				require(int(report.get("rigs",0)) >= 1,"Named animated character parts")
			game.menu()
		game.free_play(7)
		var count = game.world.interaction_count
		game.world.interact(game.world.interactives[0])
		require(game.world.interaction_count == count+1,"New model retains interaction")
	game.queue_free()
	await process_frame
	print("V5 failures: ",failures)
	quit(0 if failures == 0 else 1)
