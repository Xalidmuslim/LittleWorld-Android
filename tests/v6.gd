extends SceneTree
var failures = 0
func require(ok: bool, msg: String):
	if not ok:
		failures += 1
		print("FAIL: ",msg)
func _initialize():
	call_deferred("run")
func run():
	var game = load("res://Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.mute = true
	game.limit_minutes = 0
	require(game.world.has_method("studio_report"),"Studio environment pipeline")
	if game.world.has_method("studio_report"):
		for i in range(8):
			game.free_play(i)
			await process_frame
			var r = game.world.studio_report()
			require(int(r.get("decor",0))>=2,"Designed environment "+str(i))
			if i in [1,7]:
				require(int(r.get("skeletons",0))>0,"Skinned character")
				require(int(r.get("playing",0))>0,"Imported animation is playing")
				require(int(r.get("characters",0))==(3 if i==1 else 1),"No duplicate characters")
		game.menu()
	game.queue_free()
	await process_frame
	print("V6 failures: ",failures)
	quit(0 if failures==0 else 1)
