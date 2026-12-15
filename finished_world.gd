extends "res://play_world.gd"
# Final play layer: bounded state, direct manipulation and distinct character models.
var fruit_count = 0
var sorted_count = 0
var pet_state = "awake"
var slots: Array = []
var character_parts: Array = []
var fruit_tokens: Array = []
var busy_fruits: Dictionary = {}
var drag_item: Dictionary = {}
var drag_start = Vector2.ZERO
var drag_moved = false
var drag_origin = Vector3.ZERO
var current_free_index = -1
var blink_clock = 0.0
var card_open: Array = []
var card_matched: Array = []
var card_busy = false

func release_scene():
	if is_instance_valid(stage):
		viewport.remove_child(stage)
		stage.queue_free()
	stage = null
	camera = null
	active_prop = null
	play_root = null
	hint_node = null
	fruit_basket = null
	current_zone = -99
	free_mode = false
	interactives.clear()
	free_bobs.clear()
	animated.clear()
	active_tweens.clear()
	character_parts.clear()
	slots.clear()
	fruit_tokens.clear()
	busy_fruits.clear()
	drag_item.clear()
	card_open.clear()
	card_matched.clear()
	reusable_meshes.clear()
	mats.clear()

func build(index: int):
	if free_mode or (current_zone != index and is_instance_valid(stage)):
		release_scene()
	var changed = current_zone != index
	super.build(index)
	if index == -1 and changed and is_instance_valid(stage):
		batch_static_map()

func batch_static_map():
	# Static repeated meshes become instanced batches. Keep animated branches intact.
	var dynamic_ids: Dictionary = {}
	for info in animated:
		var obj = info["node"] as Node3D
		if is_instance_valid(obj):
			dynamic_ids[obj.get_instance_id()] = true
	var groups: Dictionary = {}
	for child in stage.find_children("*","MeshInstance3D",true,false):
		var mi = child as MeshInstance3D
		if mi.mesh == null or mi.material_override == null:
			continue
		var ancestor: Node = mi
		var moving = false
		while ancestor != null and ancestor != stage:
			if dynamic_ids.has(ancestor.get_instance_id()):
				moving = true
				break
			ancestor = ancestor.get_parent()
		if moving:
			continue
		var key = str(mi.mesh.get_rid().get_id())+":"+str(mi.material_override.get_rid().get_id())
		if not groups.has(key):
			groups[key] = []
		groups[key].append(mi)
	for key in groups:
		var instances: Array = groups[key]
		if instances.size() < 3:
			continue
		var first = instances[0] as MeshInstance3D
		var batch = MultiMeshInstance3D.new()
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = first.mesh
		mm.instance_count = instances.size()
		batch.multimesh = mm
		batch.material_override = first.material_override
		stage.add_child(batch)
		for i in range(instances.size()):
			var mi = instances[i] as MeshInstance3D
			mm.set_instance_transform(i,stage.global_transform.affine_inverse()*mi.global_transform)
			mi.hide()
			mi.queue_free()

func begin_free(index: int):
	release_scene()
	fruit_count = 0
	sorted_count = 0
	pet_state = "awake"
	card_busy = false
	current_free_index = index
	blink_clock = 0.0
	super.begin_free(index)
	# Warm, clear directional light and a matte play surface.
	if is_instance_valid(camera):
		camera.size = 10.6
	if index == 0 or index == 2 or index == 4 or index == 5 or index == 6 or index == 7:
		add_room_details(index)

func add_room_details(index: int):
	var decor = node_at(Vector3.ZERO,play_root)
	for x in [-8.0,8.0]:
		var plant = node_at(Vector3(x,0.18,-2.4),decor)
		cylinder(Vector3(0,0.3,0),0.38,0.55,Color("c68e76"),plant,0.53)
		for j in range(3):
			var leaf = ball(Vector3((j-1)*0.25,0.93,0),Vector3(0.42,0.88,0.35),Color("8cae81"),plant)
			leaf.rotation_degrees.z = (j-1)*-32
	if index == 7:
		box(Vector3(-7.8,0.18,2.4),Vector3(1.7,0.12,1.4),Color("bbccad"),decor)
		ball(Vector3(-7.8,0.55,2.4),Vector3.ONE*0.68,Color("d6a5a0"),decor)

func free_status() -> Dictionary:
	return {"fruit_count":fruit_count,"sorted_count":sorted_count,"pet_state":pet_state,"matched_pairs":int(card_matched.size()/2)}

func rounded(p: Vector3, dimensions: Vector3, color: Color, parent: Node3D, radius = 0.10) -> MeshInstance3D:
	# Round bevels from a sampled cube surface; geometry is cached by dimensions.
	var r = minf(radius,minf(dimensions.x,minf(dimensions.y,dimensions.z))*0.24)
	var key = "rounded:"+str(dimensions)+":"+str(r)
	if reusable_meshes.has(key):
		return super.mesh_at(reusable_meshes[key],p,color,parent)
	var half = dimensions*0.5
	var inner = half-Vector3.ONE*r
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in range(3):
		var u = (axis+1)%3
		var v = (axis+2)%3
		for side in [-1,1]:
			var us = [-half[u],-inner[u],0.0,inner[u],half[u]]
			var vs = [-half[v],-inner[v],0.0,inner[v],half[v]]
			for i in range(4):
				for j in range(4):
					var coords = [Vector2(us[i],vs[j]),Vector2(us[i+1],vs[j]),Vector2(us[i+1],vs[j+1]),Vector2(us[i],vs[j+1])]
					var pts: Array[Vector3] = []
					var normals: Array[Vector3] = []
					for uv in coords:
						var q = Vector3.ZERO
						q[axis] = half[axis]*side
						q[u] = uv.x
						q[v] = uv.y
						var base = q.clamp(-inner,inner)
						var normal = (q-base).normalized()
						pts.append(base+normal*r)
						normals.append(normal)
					var order = [0,2,1,0,3,2] if side > 0 else [0,1,2,0,2,3]
					for k in order:
						st.set_normal(normals[k])
						st.add_vertex(pts[k])
	var mesh = st.commit()
	reusable_meshes[key] = mesh
	return super.mesh_at(mesh,p,color,parent)

func make_pet(p: Vector3, fur: Color, kind: String) -> Node3D:
	var n = node_at(p,play_root)
	var torso = node_at(Vector3(0,0.12,0),n)
	var muzzle = Color("f5dec8") if kind != "cow" else Color("e6b8aa")
	var head = node_at(Vector3(0,1.35,0.20),torso)
	ball(Vector3(0,0.61,0),Vector3(1.44,1.04,1.02),fur,torso)
	ball(Vector3.ZERO,Vector3(1.28,1.14,1.08),fur,head)
	ball(Vector3(0,-0.17,0.48),Vector3(0.65 if kind == "cow" else 0.52,0.33,0.35),muzzle,head)
	var eyes: Array = []
	for x in [-0.29,0.29]:
		var eye = node_at(Vector3(x,0.08,0.50),head)
		ball(Vector3.ZERO,Vector3(0.14,0.19,0.12),Color("483a35"),eye)
		ball(Vector3(-0.027,0.045,0.052),Vector3.ONE*0.048,Color("fff7ec"),eye)
		eyes.append(eye)
		ball(Vector3(x*1.35,-0.13,0.44),Vector3(0.22,0.10,0.08),Color("dfa3a1"),head)
		ball(Vector3(x,0.20,0.48),Vector3(0.48,0.27,0.56),fur,torso)
		if kind == "rabbit":
			var ear = node_at(Vector3(x*1.12,0.57,-0.03),head)
			ear.rotation_degrees.z = -x*38
			ball(Vector3(0,0.42,0),Vector3(0.30,1.02,0.28),fur,ear)
			ball(Vector3(0,0.42,0.12),Vector3(0.16,0.72,0.07),Color("dea6a5"),ear)
		elif kind == "dog":
			var ear = ball(Vector3(x*2.15,0.03,-0.08),Vector3(0.36,0.86,0.38),Color("95715a"),head)
			ear.rotation_degrees.z = x*28
		elif kind == "cat":
			var ear = cylinder(Vector3(x*1.25,0.53,0),0.29,0.55,fur,head,0.0)
			ear.rotation_degrees.z = -x*30
			var inner = cylinder(Vector3(x*1.25,0.52,0.16),0.17,0.37,Color("dfa3a1"),head,0.0)
			inner.rotation_degrees.z = -x*30
			for i in range(2):
				var whisker = box(Vector3(x*1.7,-0.15-i*0.08,0.61),Vector3(0.30,0.018,0.018),Color("987560"),head)
				whisker.rotation_degrees.z = x*(12+i*12)
		else:
			var ear = ball(Vector3(x*2.05,0.32,-0.06),Vector3(0.55,0.27,0.31),fur,head)
			ear.rotation_degrees.z = x*22
			ball(Vector3(x*1.90,0.34,0.08),Vector3(0.29,0.13,0.07),Color("dfa3a1"),head)
			var horn = cylinder(Vector3(x*1.05,0.66,-0.04),0.13,0.33,Color("c5a77d"),head,0.04)
			horn.rotation_degrees.z = -x*40
			ball(Vector3(x*0.58,-0.16,0.65),Vector3(0.09,0.08,0.06),Color("9d7770"),head)
			ball(Vector3(x*1.8,0.60,0.09),Vector3(0.25,0.48,0.55),Color("8e7660"),torso)
	if kind != "cow":
		ball(Vector3(0,-0.07,0.66),Vector3(0.15,0.11,0.11),Color("956f6d"),head)
	var tail = node_at(Vector3(0,0.68,-0.52),torso)
	if kind == "cat" or kind == "dog":
		ball(Vector3(0,0.29,-0.10),Vector3(0.22,0.75,0.23),fur,tail)
		tail.rotation_degrees.x = -28
	else:
		ball(Vector3.ZERO,Vector3.ONE*0.43,fur,tail)
	free_bobs.append({"node":torso,"base":torso.position,"phase":float(free_bobs.size())*1.6})
	character_parts.append({"head":head,"eyes":eyes,"tail":tail,"phase":float(character_parts.size())*1.7})
	return n

func home_play():
	super.home_play()
	var lamp_item = interactives[1]
	var n = lamp_item["node"] as Node3D
	var glow = OmniLight3D.new()
	glow.position = Vector3(0,1.22,0.1)
	glow.light_color = Color("ffe0a6")
	glow.light_energy = 0.8
	glow.omni_range = 4.0
	glow.shadow_enabled = false
	glow.visible = false
	n.add_child(glow)
	lamp_item["data"]["glow"] = glow
	var shelf = interactives[0]["node"] as Node3D
	for i in range(3):
		rounded(Vector3(-0.48+i*0.48,0.79,0.53),Vector3(0.29,0.35,0.25),[Color("cba09b"),Color("9db9b2"),Color("e0c58c")][i],shelf,0.05)

func make_sort(index: int, puzzle: bool):
	var x = -4.1 + index*4.1
	var colors = [Color("dc938c"),Color("88b9c9"),Color("a1be88")]
	var n = node_at(Vector3(x,0.24,2.4),play_root)
	var shape = node_at(Vector3(0,0.55,0),n)
	var dest = node_at(Vector3(x,0.26,-1.7),play_root)
	var board = rounded(Vector3(0,0.12,0),Vector3(2.28,0.27,2.12),Color("c29b79"),dest,0.13)
	var c: Color = colors[index]
	if puzzle:
		rounded(Vector3.ZERO,Vector3(1.55,0.40,1.35),c,shape)
		ball(Vector3(0.65,0,0),Vector3(0.64,0.39,0.64),c,shape)
		rounded(Vector3(0,0.26,0),Vector3(1.59,0.045,1.40),c.darkened(0.3),dest,0.05)
		ball(Vector3(0.65,0.27,0),Vector3(0.66,0.04,0.66),c.darkened(0.3),dest)
	else:
		match index:
			0:
				cylinder(Vector3.ZERO,0.73,0.48,c,shape)
				cylinder(Vector3(0,0.27,0),0.76,0.045,c.darkened(0.30),dest)
			1:
				rounded(Vector3.ZERO,Vector3(1.36,0.48,1.36),c,shape)
				rounded(Vector3(0,0.27,0),Vector3(1.40,0.045,1.40),c.darkened(0.30),dest,0.025)
			2:
				var m = CylinderMesh.new()
				m.radial_segments = 3
				m.top_radius = 0.87
				m.bottom_radius = 0.87
				m.height = 0.48
				mesh_at(m,Vector3.ZERO,c,shape)
				var target = CylinderMesh.new()
				target.radial_segments = 3
				target.top_radius = 0.9
				target.bottom_radius = 0.9
				target.height = 0.045
				mesh_at(target,Vector3(0,0.27,0),c.darkened(0.3),dest)
	slots.append(dest)
	register(n,"sort","wood","" if puzzle else ["Круг","Квадрат","Треугольник"][index],1.45,{"shape":shape,"slot":index,"placed":false})

func shapes_play():
	for i in range(3):
		make_sort(i,false)

func puzzle_play():
	for i in range(3):
		make_sort(i,true)

func drag_between(source: int, target: int) -> bool:
	if not free_mode or source < 0 or source >= interactives.size() or target < 0 or target >= slots.size():
		return false
	var item = interactives[source]
	if item["action"] != "sort" or item["data"]["placed"]:
		return false
	var shape = item["data"]["shape"] as Node3D
	var origin = Vector3(0,0.55,0)
	if source != target:
		animate(shape).tween_property(shape,"position",origin,0.24)
		reacted.emit("wood","Попробуй другое место")
		return false
	item["data"]["placed"] = true
	sorted_count += 1
	interaction_count += 1
	var dest = slots[target] as Node3D
	var local = shape.get_parent().to_local(dest.global_position+Vector3(0,0.57,0))
	animate(shape).tween_property(shape,"position",local,0.28).set_trans(Tween.TRANS_SINE)
	time_play = 0.0
	if is_instance_valid(hint_node):
		hint_node.visible = false
	reacted.emit("success","Все на месте!" if sorted_count == slots.size() else "Получилось!")
	return true

func pointer_down(normalized: Vector2):
	drag_item = pick_at(normalized)
	drag_start = normalized
	drag_moved = false
	if not drag_item.is_empty() and drag_item["action"] == "sort" and not drag_item["data"]["placed"]:
		var shape = drag_item["data"]["shape"] as Node3D
		drag_origin = shape.position

func pointer_move(normalized: Vector2):
	if drag_item.is_empty() or drag_item["action"] != "sort" or drag_item["data"]["placed"]:
		return
	if normalized.distance_to(drag_start) < 0.025 and not drag_moved:
		return
	drag_moved = true
	var shape = drag_item["data"]["shape"] as Node3D
	var pixel = normalized*Vector2(viewport.size)
	var ray = camera.project_ray_origin(pixel)
	var direction = camera.project_ray_normal(pixel)
	var plane = Plane(Vector3.UP,0.95)
	var point = plane.intersects_ray(ray,direction)
	if point != null:
		shape.global_position = point

func pointer_up(normalized: Vector2):
	if drag_moved and not drag_item.is_empty() and drag_item["action"] == "sort":
		var idx = interactives.find(drag_item)
		var point = normalized*Vector2(viewport.size)
		var best = -1
		var distance = INF
		for j in range(slots.size()):
			var slot = slots[j] as Node3D
			var pos = camera.unproject_position(slot.global_position+Vector3(0,0.42,0))
			var d = point.distance_to(pos)
			if d < distance:
				distance = d
				best = j
		var threshold = float(viewport.size.x)*0.095
		if best < 0 or distance > threshold:
			var shape = drag_item["data"]["shape"] as Node3D
			animate(shape).tween_property(shape,"position",drag_origin,0.24)
		else:
			drag_between(idx,best)
	elif not drag_item.is_empty():
		interact(drag_item)
	else:
		interact_at(normalized)
	drag_item = {}
	drag_moved = false

func memory_play():
	for i in range(4):
		var n = node_at(Vector3(-4.5+i*3.0,0.24,0.75),play_root)
		var pivot = node_at(Vector3(0,0.8,0),n)
		rounded(Vector3.ZERO,Vector3(1.72,1.76,0.25),Color("f0dfc8"),pivot)
		rounded(Vector3(0,0,0.15),Vector3(1.42,1.47,0.08),Color("a2c2bf"),pivot,0.03)
		var pair = i%2
		if pair == 0:
			fruit(Vector3(0,-0.05,-0.23),Color("d7837a"),pivot).scale = Vector3.ONE*1.45
		else:
			ball(Vector3(0,0,-0.25),Vector3(0.80,0.82,0.18),Color("a7bd83"),pivot)
			ball(Vector3(0,0.46,-0.25),Vector3(0.35,0.32,0.15),Color("a7bd83"),pivot)
		register(n,"match","card","",1.25,{"shape":pivot,"pair":pair})

func match_card(item: Dictionary):
	var index = interactives.find(item)
	if card_busy or index in card_open or index in card_matched:
		return
	card_open.append(index)
	interaction_count += 1
	item["on"] = true
	animate(item["data"]["shape"]).tween_property(item["data"]["shape"],"rotation_degrees:y",180.0,0.3)
	reacted.emit("card","Найди пару")
	if card_open.size() < 2:
		return
	card_busy = true
	var a = card_open[0]
	var b = card_open[1]
	var first = interactives[a]
	var second = interactives[b]
	var owner = play_root
	if first["data"]["pair"] == second["data"]["pair"]:
		card_matched.append(a)
		card_matched.append(b)
		reacted.emit("success","Пара!" if card_matched.size()<4 else "Все пары найдены!")
		card_open.clear()
		card_busy = false
	else:
		await get_tree().create_timer(1.15).timeout
		if not is_instance_valid(owner) or owner != play_root:
			return
		for card in [first,second]:
			card["on"] = false
			animate(card["data"]["shape"]).tween_property(card["data"]["shape"],"rotation_degrees:y",0.0,0.3)
		card_open.clear()
		card_busy = false

func collect(item: Dictionary):
	var n = item["node"] as Node3D
	var id = n.get_instance_id()
	if busy_fruits.has(id):
		return
	busy_fruits[id] = true
	fruit_count += 1
	interaction_count += 1
	var d = item["data"]
	var f = d["fruit"] as Node3D
	var start: Vector3 = d["start"]
	var dest = n.to_local(fruit_basket.global_position+Vector3(0,1.13,0))
	var t = animate(f)
	t.tween_property(f,"position",dest,0.56).set_trans(Tween.TRANS_QUAD)
	var owner = play_root
	await t.finished
	if not is_instance_valid(owner) or owner != play_root:
		return
	# Keep a small, bounded basket display even after many collections.
	if fruit_tokens.size() < 7:
		var color = [Color("dc8b78"),Color("d9b866"),Color("e7a260")][interactives.find(item)%3]
		var angle = fruit_tokens.size()*2.399
		var token = fruit(Vector3(cos(angle)*0.56,0.98+0.07*(fruit_tokens.size()%2),sin(angle)*0.56),color,fruit_basket)
		fruit_tokens.append(token)
	f.visible = false
	f.position = start
	await get_tree().create_timer(0.6).timeout
	if not is_instance_valid(owner) or owner != play_root:
		return
	f.visible = true
	busy_fruits.erase(id)
	reacted.emit("fruit","В корзинке: %d" % fruit_count)

func interact(item: Dictionary):
	if not free_mode or item.is_empty():
		return
	time_play = 0.0
	if is_instance_valid(hint_node):
		hint_node.visible = false
	var action = item["action"]
	if action == "sort":
		var i = interactives.find(item)
		drag_between(i,i)
		return
	if action == "fruit":
		collect(item)
		return
	if action == "match":
		match_card(item)
		return
	if current_free_index == 7 and action in ["feed","sleep"]:
		if pet_state != "awake":
			return
		pet_state = "feeding" if action == "feed" else "sleeping"
		var n = item["node"] as Node3D
		var pet = item["data"]["pet"] as Node3D
		interaction_count += 1
		reacted.emit(item["sound"],"Ням-ням!" if action == "feed" else "Спокойной ночи")
		var t = animate(pet)
		var position = n.position+Vector3(0,0.0,0.15)
		if action == "sleep":
			position.y += 0.9
		t.tween_property(pet,"position",position,0.55).set_trans(Tween.TRANS_SINE)
		if action == "sleep":
			t.tween_property(pet,"rotation_degrees:z",-68.0,0.32)
		else:
			t.tween_property(pet,"rotation_degrees:x",18.0,0.24)
		t.tween_interval(1.0)
		t.tween_property(pet,"rotation_degrees",Vector3.ZERO,0.28)
		t.tween_property(pet,"position",Vector3(0,0.24,0.3),0.55)
		var owner = play_root
		await t.finished
		if is_instance_valid(owner) and owner == play_root:
			pet_state = "awake"
		return
	if current_free_index == 7 and action == "pet" and pet_state != "awake":
		return
	super.interact(item)
	if action == "lamp" and item["data"].has("glow"):
		item["data"]["glow"].visible = item["on"]

func _process(delta):
	super._process(delta)
	if not visible or not free_mode:
		return
	blink_clock += delta
	for part in character_parts:
		var head = part["head"] as Node3D
		if not is_instance_valid(head):
			continue
		var phase = float(part["phase"])
		head.rotation_degrees.y = sin(clock*0.8+phase)*7.0
		part["tail"].rotation_degrees.z = sin(clock*3.2+phase)*18.0
		var blink = fmod(blink_clock+phase,4.6)
		for eye in part["eyes"]:
			eye.scale.y = 0.12 if blink > 4.40 or pet_state == "sleeping" else 1.0
