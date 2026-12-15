extends "res://world.gd"
# Direct touch targets are real 3D nodes; picking uses camera projection and world bounds.
signal reacted(sound: String, caption: String)
var interactives: Array = []
var interaction_count = 0
var free_mode = false
var play_root: Node3D
var reusable_meshes: Dictionary = {}
var free_bobs: Array = []
var time_play = 0.0
var hint_node: Node3D
var active_tweens: Dictionary = {}
var fruit_basket: Node3D

func mesh_at(mesh: Mesh, p: Vector3, color: Color, parent: Node3D = null) -> MeshInstance3D:
	var key = ""
	if mesh is BoxMesh:
		key = "box:" + str(mesh.size)
	elif mesh is SphereMesh:
		key = "sphere:" + str(mesh.radius) + ":" + str(mesh.height) + ":" + str(mesh.radial_segments) + ":" + str(mesh.rings)
	elif mesh is CylinderMesh:
		key = "cylinder:" + str(mesh.top_radius) + ":" + str(mesh.bottom_radius) + ":" + str(mesh.height) + ":" + str(mesh.radial_segments)
	if not key.is_empty():
		if reusable_meshes.has(key):
			mesh = reusable_meshes[key]
		else:
			reusable_meshes[key] = mesh
	return super.mesh_at(mesh,p,color,parent)

func build(index: int):
	if free_mode:
		free_mode = false
		current_zone = -99
		interactives.clear()
		free_bobs.clear()
		active_tweens.clear()
	super.build(index)

func begin_free(index: int):
	current_zone = -99
	free_mode = false
	build(index)
	free_mode = true
	play_root = node_at(Vector3.ZERO)
	interactives.clear()
	free_bobs.clear()
	active_tweens.clear()
	time_play = 0.0
	camera.size = 10.2
	camera.look_at_from_position(Vector3(0,10,16),Vector3(0,0.2,0),Vector3.UP)
	# A softly colored play mat sets the interaction plane apart from the background.
	box(Vector3(0,0.13,0.7),Vector3(13.5,0.18,6.1),Color("e9cfaa"),play_root)
	match index:
		0: home_play()
		1: farm_play()
		2: shapes_play()
		3: garden_play()
		4: puzzle_play()
		5: studio_play()
		6: memory_play()
		7: pet_play()
	hint_node = node_at(Vector3.ZERO,play_root)
	var ring = TorusMesh.new()
	ring.inner_radius = 0.49
	ring.outer_radius = 0.58
	ring.rings = 12
	ring.ring_segments = 24
	mesh_at(ring,Vector3.ZERO,Color("f6ce70"),hint_node)
	hint_node.visible = true
	if not interactives.is_empty():
		hint_node.position = interactives[0]["node"].position + Vector3(0,0.12,0)

func register(n: Node3D, action: String, sound: String, title: String, radius: float = 1.0, data: Dictionary = {}):
	var item = {"node":n,"action":action,"sound":sound,"title":title,"radius":radius,"on":false,"base":n.position,"data":data}
	interactives.append(item)
	var tag = Label3D.new()
	tag.text = title
	tag.font_size = 48
	tag.pixel_size = 0.013
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate = Color("493c36")
	tag.outline_modulate = Color("fff7df")
	tag.outline_size = 10
	tag.no_depth_test = true
	n.add_child(tag)
	tag.position = Vector3(0,0.15,1.35)

func stand(p: Vector3, c: Color) -> Node3D:
	var n = node_at(p,play_root)
	cylinder(Vector3(0,0.1,0),1.22,0.22,c,n)
	return n

func home_play():
	var cabinet = stand(Vector3(-4,0.22,0.7),Color("f4d8b8"))
	box(Vector3(0,1.1,0),Vector3(1.95,2.1,0.68),Color("b78c70"),cabinet)
	box(Vector3(0,1.1,0.37),Vector3(1.65,1.84,0.08),Color("805e4d"),cabinet)
	var hinge = node_at(Vector3(-0.88,1.1,0.43),cabinet)
	box(Vector3(0.87,0,0),Vector3(1.74,1.84,0.15),Color("b9c9ad"),hinge)
	ball(Vector3(1.52,0,0.13),Vector3.ONE*0.17,Color("d9a85d"),hinge)
	for y in [0.55,1.08,1.6]:
		box(Vector3(0,y,0.37),Vector3(1.63,0.08,0.55),Color("e7bc90"),cabinet)
	register(cabinet,"door","wood","Шкаф",1.3,{"hinge":hinge})
	var lamp = stand(Vector3(0,0.22,0.7),Color("f4d8b8"))
	cylinder(Vector3(0,0.68,0),0.11,1.1,Color("af8262"),lamp)
	var shade = cylinder(Vector3(0,1.42,0),0.72,0.68,Color("efc16b"),lamp,0.34)
	shade.material_override = shade.material_override.duplicate()
	register(lamp,"lamp","click","Лампа",1.1,{"shade":shade})
	var sink = stand(Vector3(4,0.22,0.7),Color("f4d8b8"))
	box(Vector3(0,0.65,0),Vector3(1.84,1.1,1.1),Color("8ab6bc"),sink)
	ball(Vector3(0,1.25,0),Vector3(1.72,0.22,1.0),Color("faf1df"),sink)
	ball(Vector3(0,1.33,0),Vector3(1.23,0.08,0.65),Color("80bdca"),sink)
	cylinder(Vector3(0,1.62,-0.36),0.09,0.57,Color("b8c5c6"),sink)
	box(Vector3(0,1.91,-0.1),Vector3(0.17,0.16,0.59),Color("b8c5c6"),sink)
	var water = cylinder(Vector3(0,1.58,0.16),0.075,0.60,Color("89cee0"),sink)
	water.visible = false
	register(sink,"water","water","Кран",1.3,{"water":water})

func make_pet(p: Vector3, fur: Color, kind: String) -> Node3D:
	var n = node_at(p,play_root)
	var torso = node_at(Vector3(0,0.15,0),n)
	ball(Vector3(0,0.63,0),Vector3(1.5,1.05,1.05),fur,torso)
	ball(Vector3(0,1.38,0.18),Vector3(1.26,1.12,1.08),fur,torso)
	ball(Vector3(0,1.20,0.70),Vector3(0.53,0.29,0.33),Color("f9d9c0"),torso)
	for x in [-0.3,0.3]:
		ball(Vector3(x,1.44,0.68),Vector3(0.15,0.19,0.10),Color("493d39"),torso)
		ball(Vector3(x-0.022,1.48,0.73),Vector3.ONE*0.05,Color.WHITE,torso)
		ball(Vector3(x*1.35,1.25,0.61),Vector3(0.24,0.11,0.08),Color("dfa3a1"),torso)
		ball(Vector3(x,0.22,0.50),Vector3(0.48,0.27,0.56),fur,torso)
		var ear = ball(Vector3(x*1.16,1.99,0.06),Vector3(0.32,0.95 if kind == "rabbit" else 0.42,0.3),fur,torso)
		ear.rotation_degrees.z = -x*35
		ball(Vector3(x*1.16,1.99,0.22),Vector3(0.18,0.68 if kind == "rabbit" else 0.23,0.09),Color("dda6a4"),torso)
	ball(Vector3(0,1.29,0.87),Vector3(0.15,0.11,0.11),Color("a57876"),torso)
	ball(Vector3(0,0.67,-0.67),Vector3.ONE*0.43,fur,torso)
	free_bobs.append({"node":torso,"base":torso.position,"phase":float(free_bobs.size())*1.6})
	return n

func farm_play():
	for i in range(3):
		var n = make_pet(Vector3(-4.2+i*4.2,0.23,0.8),[Color("f0e2c7"),Color("c49b75"),Color("e7ae7a")][i],["cow","dog","cat"][i])
		if i == 0:
			for x in [-0.55,0.55]:
				ball(Vector3(x,1.00,-0.12),Vector3(0.34,0.55,0.45),Color("907967"),n)
		register(n,"pet",["cow","dog","cat"][i],["Коровка","Собачка","Котик"][i],1.45)

func shapes_play():
	for i in range(3):
		var n = stand(Vector3(-4+i*4,0.24,0.8),Color("d8b88b"))
		var shape: Node3D
		match i:
			0: shape = ball(Vector3(0,1.0,0),Vector3.ONE*1.65,Color("de8f87"),n)
			1: shape = box(Vector3(0,1.0,0),Vector3.ONE*1.43,Color("75b3cc"),n)
			_: shape = cylinder(Vector3(0,1.0,0),0.78,1.5,Color("96bb7f"),n,0.0)
		register(n,"shape","wood",["Круг","Квадрат","Треугольник"][i],1.3,{"shape":shape})

func garden_play():
	fruit_basket = stand(Vector3(0,0.24,2.4),Color("c99565"))
	cylinder(Vector3(0,0.55,0),1.02,0.72,Color("c89b73"),fruit_basket,1.15)
	cylinder(Vector3(0,0.94,0),0.9,0.08,Color("997452"),fruit_basket)
	for i in range(3):
		var n = node_at(Vector3(-4+i*4,0.24,-0.8),play_root)
		cylinder(Vector3(0,0.8,0),0.20,1.6,Color("b18a64"),n)
		ball(Vector3(0,1.92,0),Vector3(2.4,1.85,1.85),Color("86b47c"),n)
		ball(Vector3(-0.55,2.05,0.12),Vector3(1.5,1.4,1.35),Color("a3c78c"),n)
		var f = fruit(Vector3(0,1.65,1.0),[Color("dc8b78"),Color("d9b866"),Color("e7a260")][i],n)
		f.scale = Vector3.ONE*1.7
		register(n,"fruit","fruit",["Яблоко","Груша","Апельсин"][i],1.5,{"fruit":f,"start":f.position})

func puzzle_play():
	for i in range(3):
		var n = stand(Vector3(-4+i*4,0.24,0.8),Color("e5c7a2"))
		var block = node_at(Vector3(0,0.58,0),n)
		box(Vector3.ZERO,Vector3(1.65,0.5,1.5),[Color("8fbfc7"),Color("db9b9d"),Color("a7c58c")][i],block)
		ball(Vector3(0.72,0,0),Vector3(0.65,0.48,0.65),[Color("8fbfc7"),Color("db9b9d"),Color("a7c58c")][i],block)
		register(n,"shape","wood","Деталь",1.3,{"shape":block})

func studio_play():
	for i in range(3):
		var n = stand(Vector3(-4+i*4,0.24,0.8),Color("f1dec0"))
		var crayon = node_at(Vector3(0,0.96,0),n)
		crayon.rotation_degrees.z = -20
		var c = [Color("de928b"),Color("87b8c5"),Color("a5bd87")][i]
		cylinder(Vector3.ZERO,0.32,1.6,c,crayon)
		cylinder(Vector3(0,1.05,0),0.32,0.5,c,crayon,0.04)
		cylinder(Vector3(0,-0.48,0),0.325,0.24,Color("f3e5c8"),crayon)
		register(n,"shape","wood",["Красный","Голубой","Зелёный"][i],1.2,{"shape":crayon})

func memory_play():
	for i in range(4):
		var n = node_at(Vector3(-4.5+i*3.0,0.24,0.8),play_root)
		var pivot = node_at(Vector3(0,0.78,0),n)
		box(Vector3.ZERO,Vector3(1.65,1.65,0.28),Color("f4dec4"),pivot)
		box(Vector3(0,0,0.16),Vector3(1.38,1.38,0.09),Color("a6c5c4"),pivot)
		ball(Vector3(0,0,-0.21),Vector3(0.92,0.92,0.22),[Color("db948b"),Color("9fbf81"),Color("db948b"),Color("9fbf81")][i],pivot)
		register(n,"card","card","Карточка",1.1,{"shape":pivot})

func pet_play():
	var pet = make_pet(Vector3(0,0.24,0.3),Color("f3e4d3"),"rabbit")
	pet.scale = Vector3.ONE*1.25
	register(pet,"pet","cat","Зайчик",1.55)
	var food = stand(Vector3(-4.2,0.24,0.9),Color("f3d9b5"))
	var carrot = cylinder(Vector3(0,0.91,0),0.36,1.18,Color("e8a05b"),food,0.12)
	carrot.rotation_degrees.z = 35
	ball(Vector3(-0.32,1.55,0),Vector3(0.42,0.65,0.40),Color("8cb67b"),food)
	register(food,"feed","fruit","Морковка",1.15,{"pet":pet})
	var bed = stand(Vector3(4.2,0.24,0.9),Color("eed9bb"))
	box(Vector3(0,0.52,0),Vector3(2.0,0.73,1.35),Color("cda09e"),bed)
	box(Vector3(0,0.95,0),Vector3(1.83,0.24,1.18),Color("f2ddc5"),bed)
	box(Vector3(0,1.05,-0.42),Vector3(1.55,0.23,0.45),Color("b3c9c4"),bed)
	register(bed,"sleep","sleep","Кроватка",1.25,{"pet":pet})

func projected(item: Dictionary) -> Vector2:
	var n = item["node"] as Node3D
	return camera.unproject_position(n.global_position+Vector3(0,0.85,0))

func pick_at(normalized: Vector2) -> Dictionary:
	if not free_mode or not is_instance_valid(camera):
		return {}
	var point = normalized * Vector2(viewport.size)
	var best: Dictionary = {}
	var distance = INF
	for item in interactives:
		var n = item["node"] as Node3D
		if not is_instance_valid(n) or not n.visible:
			continue
		var center = projected(item)
		var edge = camera.unproject_position(n.global_position+Vector3(item["radius"],0.85,0))
		var r = maxf(34.0,center.distance_to(edge)*1.12)
		var d = point.distance_to(center)/r
		if d <= 1.0 and d < distance:
			best = item
			distance = d
	return best

func interact_at(normalized: Vector2) -> bool:
	var item = pick_at(normalized)
	if item.is_empty():
		return false
	interact(item)
	return true

func animate(n: Node3D) -> Tween:
	var key = n.get_instance_id()
	if active_tweens.has(key):
		var old = active_tweens[key]
		if old != null and old.is_valid():
			old.kill()
	var t = n.create_tween()
	active_tweens[key] = t
	return t

func interact(item: Dictionary):
	if not free_mode or item.is_empty():
		return
	var n = item["node"] as Node3D
	if not is_instance_valid(n):
		return
	item["on"] = not item["on"]
	interaction_count += 1
	time_play = 0.0
	if is_instance_valid(hint_node):
		hint_node.visible = false
	var d: Dictionary = item["data"]
	var caption = item["title"]
	match item["action"]:
		"door":
			var hinge = d["hinge"] as Node3D
			animate(hinge).tween_property(hinge,"rotation_degrees:y",-105.0 if item["on"] else 0.0,0.42).set_trans(Tween.TRANS_SINE)
			caption = "Открыто" if item["on"] else "Закрыто"
		"lamp":
			var mat = d["shade"].material_override as StandardMaterial3D
			mat.emission_enabled = item["on"]
			mat.emission = Color("f6cd78")
			mat.emission_energy_multiplier = 0.65
			caption = "Свет" if item["on"] else "Лампа"
		"water":
			d["water"].visible = item["on"]
			caption = "Водичка"
		"pet":
			var base: Vector3 = item["base"]
			var t = animate(n)
			t.tween_property(n,"position",base+Vector3(0,0.48,0),0.2).set_trans(Tween.TRANS_SINE)
			t.tween_property(n,"position",base,0.3).set_trans(Tween.TRANS_BOUNCE)
		"shape":
			var shape = d["shape"] as Node3D
			animate(shape).tween_property(shape,"rotation_degrees:y",shape.rotation_degrees.y+90.0,0.42).set_trans(Tween.TRANS_SINE)
		"card":
			var pivot = d["shape"] as Node3D
			animate(pivot).tween_property(pivot,"rotation_degrees:y",180.0 if item["on"] else 0.0,0.38).set_trans(Tween.TRANS_SINE)
		"fruit":
			var f = d["fruit"] as Node3D
			var start: Vector3 = d["start"]
			f.position = start
			f.visible = true
			var t = animate(f)
			var dest = n.to_local(fruit_basket.global_position+Vector3(0,1.1,0))
			t.tween_property(f,"position",dest,0.65).set_trans(Tween.TRANS_QUAD)
			t.tween_interval(0.65)
			t.tween_property(f,"position",start,0.35)
			caption = "Фрукт в корзинке"
		"feed","sleep":
			var pet = d["pet"] as Node3D
			var t = animate(pet)
			t.tween_property(pet,"position",n.position+Vector3(0,0,0.2),0.6).set_trans(Tween.TRANS_SINE)
			if item["action"] == "sleep":
				t.tween_property(pet,"rotation_degrees:z",-65.0,0.35)
			else:
				t.tween_property(pet,"rotation_degrees:z",0.0,0.2)
			t.tween_interval(0.8)
			t.tween_property(pet,"rotation_degrees:z",0.0,0.3)
			t.tween_property(pet,"position",Vector3(0,0.24,0.3),0.6)
	reacted.emit(item["sound"],caption)

func _process(delta):
	super._process(delta)
	if not free_mode or not visible:
		return
	time_play += delta
	for item in free_bobs:
		var n = item["node"] as Node3D
		if is_instance_valid(n):
			var base: Vector3 = item["base"]
			n.position = base + Vector3(0,sin(clock*2.1+item["phase"])*0.065,0)
	if is_instance_valid(hint_node) and not interactives.is_empty() and time_play > 5.0:
		hint_node.visible = true
		var item = interactives[int(time_play/5.0)%interactives.size()]
		hint_node.position = item["node"].position + Vector3(0,0.12,0)
		hint_node.scale = Vector3.ONE*(1.15+sin(clock*3.0)*0.18)
