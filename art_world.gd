extends "res://finished_world.gd"
# Imported, offline Blender GLB library. Gameplay state and gestures remain in V4.
const ART_DIR = "res://art_assets/"
var missing_models = 0

func model(asset: String, parent: Node3D, at = Vector3.ZERO) -> Node3D:
	var path = ART_DIR+asset+".glb"
	if not ResourceLoader.exists(path):
		missing_models += 1
		push_warning("Art missing: "+asset)
		return null
	var packed = load(path) as PackedScene
	if packed == null:
		missing_models += 1
		return null
	var instance = packed.instantiate() as Node3D
	if instance == null:
		missing_models += 1
		return null
	parent.add_child(instance)
	instance.position = at
	instance.set_meta("art_model",asset)
	return instance

func art_report() -> Dictionary:
	var instances = 0
	var rigs = 0
	if is_instance_valid(stage):
		for child in stage.find_children("*","Node3D",true,false):
			if child.has_meta("art_model"):
				instances += 1
			if child.has_meta("art_rig"):
				rigs += 1
	return {"instances":instances,"rigs":rigs,"missing":missing_models}

func clear_visuals(parent: Node3D):
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func house(p: Vector3, color: Color, roof_color: Color, size_factor = 1.0):
	var n = node_at(p)
	n.scale = Vector3.ONE*size_factor
	var art = model("cottage",n)
	if art == null:
		n.queue_free()
		return super.house(p,color,roof_color,size_factor)
	# Keep the village palette variation; each instance has independent materials.
	for child in art.find_children("*","MeshInstance3D",true,false):
		var mi = child as MeshInstance3D
		if mi.name.begins_with("Walls") or mi.name.begins_with("Roof"):
			var src = mi.get_active_material(0) as StandardMaterial3D
			if src != null:
				var copy = src.duplicate() as StandardMaterial3D
				copy.albedo_color = color if mi.name.begins_with("Walls") else roof_color.lightened(0.12 if "Seam" in mi.name else 0.0)
				mi.material_override = copy
	return n

func tree(p: Vector3, scale_factor = 1.0, fruit = false):
	var n = node_at(p)
	n.scale = Vector3.ONE*scale_factor
	var art = model("tree",n)
	if art == null:
		n.queue_free()
		return super.tree(p,scale_factor,fruit)
	var crown = art.find_child("Crown",true,false) as Node3D
	if crown != null:
		if fruit:
			for q in [Vector3(-0.45,0.1,0.57),Vector3(0.35,-0.1,0.62),Vector3(0.55,0.35,0.15)]:
				var apple = model("apple",crown,q)
				if apple != null:
					apple.scale = Vector3.ONE*0.55
		bob(crown,0.035,1.1)
	return n

func fruit(p: Vector3, c: Color, parent: Node3D = null):
	var n = node_at(p,parent)
	var asset = "apple" if c.r-c.g > 0.18 else ("pear" if c.g > 0.63 else "orange")
	if c.r > 0.8 and c.g > 0.48 and c.g < 0.70 and c.b < 0.48:
		asset = "orange"
	var art = model(asset,n)
	if art == null:
		n.queue_free()
		return super.fruit(p,c,parent)
	return n

func rabbit(p: Vector3, s = 1.0):
	var n = node_at(p)
	n.scale = Vector3.ONE*s
	if model("rabbit",n) == null:
		n.queue_free()
		return super.rabbit(p,s)
	bob(n,0.08,1.8)
	return n

func animal(p: Vector3, c: Color, ears_long = false):
	var n = node_at(p)
	var asset = "cow" if ears_long else ("cat" if c.r > 0.80 else "dog")
	var art = model(asset,n)
	if art == null:
		n.queue_free()
		return super.animal(p,c,ears_long)
	n.scale = Vector3.ONE*0.90
	bob(n,0.045,1.6)
	return n

func make_pet(p: Vector3, fur: Color, kind: String) -> Node3D:
	var n = node_at(p,play_root)
	var art = model(kind,n)
	if art == null:
		n.queue_free()
		return super.make_pet(p,fur,kind)
	var torso = art.find_child("Body",true,false) as Node3D
	var head = art.find_child("Head",true,false) as Node3D
	var tail = art.find_child("Tail",true,false) as Node3D
	var eye_l = art.find_child("EyeL",true,false) as Node3D
	var eye_r = art.find_child("EyeR",true,false) as Node3D
	if torso == null or head == null or tail == null or eye_l == null or eye_r == null:
		missing_models += 1
		n.queue_free()
		return super.make_pet(p,fur,kind)
	art.set_meta("art_rig",true)
	free_bobs.append({"node":torso,"base":torso.position,"phase":float(free_bobs.size())*1.6})
	character_parts.append({"head":head,"eyes":[eye_l,eye_r],"tail":tail,"phase":float(character_parts.size())*1.7})
	return n

func farm_play():
	for i in range(3):
		var kind = ["cow","dog","cat"][i]
		var n = make_pet(Vector3(-4.2+i*4.2,0.23,0.8),[Color("f0e2c7"),Color("c49b75"),Color("e7ae7a")][i],kind)
		n.scale = Vector3.ONE*1.08
		register(n,"pet",kind,["Коровка","Собачка","Котик"][i],1.45)

func make_sort(index: int, puzzle: bool):
	super.make_sort(index,puzzle)
	var item = interactives[-1]
	var shape = item["data"]["shape"] as Node3D
	var asset = "puzzle" if puzzle else ["circle","square","triangle"][index]
	var art = model(asset,shape)
	if art != null:
		for child in shape.get_children():
			if child != art:
				shape.remove_child(child)
				child.queue_free()
		if puzzle:
			var palette = [Color("dc938c"),Color("88b9c9"),Color("a1be88")]
			for child in art.find_children("*","MeshInstance3D",true,false):
				var mi = child as MeshInstance3D
				var src = mi.get_active_material(0) as StandardMaterial3D
				if src != null:
					var copy = src.duplicate() as StandardMaterial3D
					copy.albedo_color = palette[index]
					mi.material_override = copy

func studio_play():
	super.studio_play()
	for i in range(interactives.size()):
		var shape = interactives[i]["data"]["shape"] as Node3D
		var art = model("crayon",shape)
		if art == null:
			continue
		for child in shape.get_children():
			if child != art:
				shape.remove_child(child)
				child.queue_free()
		var colors = [Color("d99b94"),Color("8cb9c3"),Color("a6bc83")]
		for child in art.find_children("*","MeshInstance3D",true,false):
			var mi = child as MeshInstance3D
			if mi.name.begins_with("Body") or mi.name.begins_with("Tip") or mi.name.begins_with("Stripe"):
				var src = mi.get_active_material(0) as StandardMaterial3D
				if src != null:
					var copy = src.duplicate() as StandardMaterial3D
					copy.albedo_color = colors[i]
					mi.material_override = copy

func memory_play():
	super.memory_play()
	for item in interactives:
		var pivot = item["data"]["shape"] as Node3D
		var old = pivot.get_children()
		var art = model("card",pivot)
		if art != null:
			for i in range(mini(2,old.size())):
				pivot.remove_child(old[i])
				old[i].queue_free()

func add_room_details(index: int):
	# A small set of modeled decor, not a texture backdrop.
	var decor = node_at(Vector3.ZERO,play_root)
	for x in [-7.5,7.5]:
		var plant = model("plant",decor,Vector3(x,0.18,-2.4))
		if plant != null:
			plant.scale = Vector3.ONE*1.25
	if index in [0,7]:
		var toy = model("toy",decor,Vector3(-6.9,0.2,2.4))
		if toy != null:
			toy.scale = Vector3.ONE*1.15
