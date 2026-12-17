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
	game.limit_minutes = 0
	game.mute = true
	require(game.world.has_method("motion_report"),"Character motion controller")
	require(game.world.has_method("render_report"),"Map render policy")
	if game.world.has_method("render_report"):
		game.menu()
		var map = game.world.render_report()
		require(not map["dynamic_shadows"] and map["contact_shadows"]>=8,"Map uses soft contact shadows")
		game.free_play(7)
		require(game.world.render_report()["dynamic_shadows"],"Keep real shadows in free play")
	if game.world.has_method("motion_report"):
		game.free_play(7)
		await process_frame
		var r = game.world.motion_report()
		require(r.size()==1 and r[0]["clips"]>=5,"Five actual clips")
		game.world.interact(game.world.interactives[1])
		await create_timer(0.25).timeout
		r = game.world.motion_report()
		require(r[0]["state"]=="walk","Pet animates limbs while moving")
		await create_timer(0.60).timeout
		r = game.world.motion_report()
		require(r[0]["state"]=="eat","Pet plays feeding clip")
		await create_timer(2.05).timeout
		r = game.world.motion_report()
		require(r[0]["state"]=="idle","Returns to idle")
		game.free_play(1)
		await process_frame
		require(game.world.motion_report().size()==3,"All farm actors animated")
		game.menu()
		require(game.world.motion_report().is_empty(),"Release motion state on navigation")
	game.queue_free()
	await process_frame
	print("V8 failures: ",failures)
	quit(0 if failures==0 else 1)
