extends SceneTree
# Software-rendered desktop run; this is NOT an Android benchmark.
var failures = 0
func _initialize():
	call_deferred("run")
func capture(name: String):
	await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	if image == null or image.is_empty() or image.get_width() < 600:
		failures += 1
		return
	if name == "01-map" or name.begins_with("free-") or name in ["zone-00","zone-01","zone-02","zone-03","zone-07"]:
		var near_white = 0
		var samples = 0
		for y in range(0,image.get_height(),8):
			for x in range(0,image.get_width(),8):
				var p = image.get_pixel(x,y)
				if minf(p.r,minf(p.g,p.b)) > 0.96:
					near_white += 1
				samples += 1
		var fraction = float(near_white)/float(samples)
		print("Near-white fraction ",name,": ",fraction)
		if fraction > 0.42:
			failures += 1
	var out = OS.get_environment("VISUAL_DIR")
	var err = image.save_png(out.path_join(name+".png"))
	if err != OK:
		failures += 1
func run():
	root.size = Vector2i(1280,720)
	DirAccess.make_dir_recursive_absolute(OS.get_environment("VISUAL_DIR"))
	var game = load("res://Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.mute = true
	game.limit_minutes = 0
	game.menu()
	await create_timer(0.4).timeout
	await capture("01-map")
	var start = Time.get_ticks_usec()
	var last = start
	var samples: Array[float] = []
	for i in range(120):
		await process_frame
		var now = Time.get_ticks_usec()
		samples.append(float(now-last)/1000.0)
		last = now
	var ms = float(Time.get_ticks_usec()-start)/120000.0
	samples.sort()
	print("Map frame median ms: ",samples[59])
	print("Map frame P95 ms: ",samples[113])
	print("Software desktop map mean frame interval ms: ",ms)
	print("Godot static memory bytes: ",Performance.get_monitor(Performance.MEMORY_STATIC))
	var calls = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	print("Map draw calls: ",calls)
	if calls > 600:
		print("FAIL: map draw calls exceed V7 budget")
		failures += 1
	for index in range(8):
		game.enter_zone(index)
		await create_timer(0.2).timeout
		await capture("zone-%02d" % index)
		game.menu()
	for index in range(8):
		game.free_play(index)
		await create_timer(0.25).timeout
		await capture("free-%02d" % index)
		var item = game.world.interactives[0]
		var point = game.world.projected(item)/Vector2(game.world.viewport.size)
		if game.world.pick_at(point).is_empty():
			failures += 1
		var count = game.world.interaction_count
		var rect = game.world.get_global_rect()
		var pos = rect.position+point*rect.size
		var touch = InputEventMouseButton.new()
		touch.button_index = MOUSE_BUTTON_LEFT
		touch.position = pos
		touch.pressed = true
		Input.parse_input_event(touch)
		await process_frame
		var release = InputEventMouseButton.new()
		release.button_index = MOUSE_BUTTON_LEFT
		release.position = pos
		release.pressed = false
		Input.parse_input_event(release)
		await process_frame
		if game.world.interaction_count != count+1:
			print("FAIL: free zone pointer routing ",index)
			failures += 1
		game.menu()
	# Exercise the exact pointer-down, drag and release path, not only direct methods.
	for index in [2,4]:
		game.free_play(index)
		await create_timer(0.25).timeout
		var rect = game.world.get_global_rect()
		var src = game.world.projected(game.world.interactives[0])/Vector2(game.world.viewport.size)
		var dest = game.world.camera.unproject_position(game.world.slots[0].global_position+Vector3(0,0.42,0))/Vector2(game.world.viewport.size)
		var a = rect.position+src*rect.size
		var b = rect.position+dest*rect.size
		var press = InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.button_mask = MOUSE_BUTTON_MASK_LEFT
		press.position = a
		press.pressed = true
		Input.parse_input_event(press)
		await process_frame
		for i in range(1,7):
			var motion = InputEventMouseMotion.new()
			motion.button_mask = MOUSE_BUTTON_MASK_LEFT
			motion.position = a.lerp(b,float(i)/6.0)
			motion.relative = (b-a)/6.0
			Input.parse_input_event(motion)
			await process_frame
		var release = InputEventMouseButton.new()
		release.button_index = MOUSE_BUTTON_LEFT
		release.position = b
		release.pressed = false
		Input.parse_input_event(release)
		await process_frame
		var passed = game.world.sorted_count == 1
		print("Desktop injected drag zone ",index,": ",passed)
		if not passed:
			failures += 1
		game.menu()
	game.start_zone(5)
	await process_frame
	var pad = game.drawing
	var down = InputEventScreenTouch.new()
	down.index = 0
	down.pressed = true
	down.position = pad.get_global_rect().get_center()
	Input.parse_input_event(down)
	await process_frame
	var drag = InputEventScreenDrag.new()
	drag.index = 0
	drag.position = down.position+Vector2(50,20)
	drag.relative = Vector2(50,20)
	Input.parse_input_event(drag)
	await process_frame
	var up = InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = drag.position
	Input.parse_input_event(up)
	await process_frame
	print("Desktop injected touch painted: ",pad.has_ink())
	if not pad.has_ink():
		failures += 1
	await capture("10-drawing-touch")
	game.drawing.clear_art()
	game.queue_free()
	await process_frame
	print("Visual failures: ",failures)
	quit(0 if failures == 0 else 1)
