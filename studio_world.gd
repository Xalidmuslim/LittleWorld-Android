extends "res://art_world.gd"
# Authored set dressing, kept separate from tested interaction logic.
var composing_free = false
var decor_count = 0
var rigs_playing = 0

func begin_free(index: int):
	composing_free = true
	decor_count = 0
	rigs_playing = 0
	super.begin_free(index)
	composing_free = false
	camera.size = 10.6

func setpiece(asset: String, at: Vector3, scale_factor: float = 1.0, turn: float = 0.0):
	var art = model(asset,stage,at)
	if art != null:
		art.scale = Vector3.ONE*scale_factor
		art.rotation_degrees.y = turn
		art.set_meta("setpiece",true)
		decor_count += 1
	return art

func studio_report() -> Dictionary:
	var characters = 0
	var skeletons = 0
	var playing = 0
	if is_instance_valid(stage):
		for child in stage.find_children("*","Node3D",true,false):
			if child.has_meta("art_rig"):
				characters += 1
		skeletons = stage.find_children("*","Skeleton3D",true,false).size()
		for player in stage.find_children("*","AnimationPlayer",true,false):
			if player.is_playing():
				playing += 1
	return {"decor":decor_count,"skeletons":skeletons,"playing":playing,"characters":characters}

func make_pet(p: Vector3, fur: Color, kind: String) -> Node3D:
	var n = super.make_pet(p,fur,kind)
	for player in n.find_children("*","AnimationPlayer",true,false):
		var names = player.get_animation_list()
		for animation in names:
			if animation == "RESET":
				continue
			var clip = player.get_animation(animation)
			clip.loop_mode = Animation.LOOP_LINEAR
			player.play(animation)
			break
	return n

func location(index: int):
	# Free play has its own foreground actors and props. Do not clone guided actors.
	if not composing_free:
		super.location(index)
		return
	if index in [1,3]:
		box(Vector3(0,-0.22,0),Vector3(26,0.44,16),Color("94b78c"))
		box(Vector3(0,0.018,-4.0),Vector3(24,0.04,3.8),Color("b9cd9a"))
		for x in [-9.5,-3.2,3.2,9.5]:
			setpiece("fence",Vector3(x,0,-5.2),1.95)
		setpiece("flowerbed",Vector3(-7.8,0,3.8),1.15)
		setpiece("flowerbed",Vector3(7.8,0,3.8),1.15)
		if index == 1:
			house(Vector3(-6.8,0,-4.1),Color("e0af99"),Color("a98470"),1.35)
			setpiece("bench",Vector3(6.8,0,-3.4),1.15)
			setpiece("flowerbed",Vector3(1.9,0,-3.9),0.85)
		else:
			for x in [-8.2,8.2]:
				tree(Vector3(x,0,-3.4),1.25,false)
			setpiece("bench",Vector3(0,0,-4.0),1.1)
		return
	# Different room colors and furniture for each learning activity.
	var walls = [Color("f2dfce"),Color("f2dfce"),Color("dce7e0"),Color("f2dfce"),Color("e7dded"),Color("f2e4c9"),Color("dbe7df"),Color("eadbdc")]
	box(Vector3(0,-0.22,0),Vector3(26,0.44,16),Color("d6b58f"))
	for x in range(12):
		box(Vector3(-12+x*2.1,0.012,0),Vector3(0.022,0.025,16),Color("bf9b79"))
	box(Vector3(0,1.75,-5.9),Vector3(26,3.5,0.28),walls[index])
	box(Vector3(0,0.14,-5.68),Vector3(26,0.26,0.12),Color("fbefdf"))
	setpiece("window",Vector3(0,0.45,-5.52),1.0)
	setpiece("shelf",Vector3(-7.4,0,-3.6),1.1)
	setpiece("plant",Vector3(7.3,0,-3.7),1.1)
	match index:
		0:
			setpiece("sofa",Vector3(5.1,0,-3.7),1.1)
			setpiece("rug",Vector3(-7,0,3.5),0.8)
		2:
			setpiece("bench",Vector3(6.7,0,-3.7),0.9)
		4:
			setpiece("toy",Vector3(6.8,0,-3.4),1.25)
		5:
			setpiece("shelf",Vector3(6.2,0,-3.7),1.1)
		6:
			setpiece("sofa",Vector3(5.3,0,-3.6),0.92)
		7:
			setpiece("bed",Vector3(6.8,0,-3.6),0.85)
			setpiece("rug",Vector3(-6.7,0,3.5),0.8)

func add_room_details(_index: int):
	# Designed background already supplies the room decor.
	pass

func home_play():
	super.home_play()
	var cabinet = interactives[0]["node"] as Node3D
	var hinge = interactives[0]["data"]["hinge"] as Node3D
	var old = cabinet.get_children()
	var body_art = model("cabinet",cabinet)
	if body_art != null:
		for i in range(old.size()):
			var child = old[i]
			# First child is the base stand. Preserve hinge and the label for input.
			if i == 0 or child == hinge or child is Label3D:
				continue
			cabinet.remove_child(child)
			child.queue_free()
	var old_door = hinge.get_children()
	if model("cabinet_door",hinge) != null:
		for child in old_door:
			hinge.remove_child(child)
			child.queue_free()

func garden_play():
	fruit_basket = node_at(Vector3(0,0.24,2.4),play_root)
	var basket = model("basket",fruit_basket)
	if basket == null:
		cylinder(Vector3(0,0.55,0),0.95,0.72,WOOD,fruit_basket,1.12)
	else:
		basket.scale = Vector3.ONE*1.28
	for i in range(3):
		var n = node_at(Vector3(-4+i*4,0.24,-0.8),play_root)
		var art = model("tree",n)
		if art != null:
			art.scale = Vector3.ONE*1.25
		else:
			cylinder(Vector3(0,0.8,0),0.2,1.6,WOOD,n)
			ball(Vector3(0,1.92,0),Vector3(2.4,1.85,1.85),GRASS,n)
		var f = node_at(Vector3(0,1.65,1.0),n)
		model(["apple","pear","orange"][i],f)
		f.scale = Vector3.ONE*1.9
		register(n,"fruit","fruit",["Яблоко","Груша","Апельсин"][i],1.5,{"fruit":f,"start":f.position})

func pet_play():
	super.pet_play()
	var bed = interactives[2]["node"] as Node3D
	var children = bed.get_children()
	var art = model("bed",bed)
	if art != null:
		art.scale = Vector3.ONE*0.78
		for i in range(children.size()):
			var child = children[i]
			if i == 0 or child is Label3D:
				continue
			bed.remove_child(child)
			child.queue_free()

func map_scene():
	super.map_scene()
	for x in [-10.5,0.0,10.5]:
		setpiece("flowerbed",Vector3(x,0.08,0.8),0.66)
	setpiece("bench",Vector3(-10.8,0.08,4.8),0.7)
	setpiece("bench",Vector3(10.8,0.08,4.8),0.7)
