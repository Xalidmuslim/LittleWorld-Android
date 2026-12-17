extends "res://studio_world.gd"
# V7 visual composition: readable objects, distinct scene surfaces and a shared toy-town language.
const ROOM_TONES = [Color("e6bda0"),Color("99b88a"),Color("c8d8c6"),Color("a7c291"),Color("d6c7e0"),Color("ebc89a"),Color("b6d5d3"),Color("e4bec4")]

func build(index: int):
	var changed = current_zone != index
	super.build(index)
	if not changed or not is_instance_valid(stage):
		return
	for env_node in stage.find_children("*","WorldEnvironment",true,false):
		env_node.environment.ambient_light_color = Color(0.70,0.75,0.78)
		env_node.environment.ambient_light_energy = 0.32
	for light in stage.find_children("*","DirectionalLight3D",true,false):
		light.light_color = Color(0.99,0.98,0.96)
		light.light_energy = 0.54
		light.shadow_blur = 1.0

func begin_free(index: int):
	super.begin_free(index)
	# Move closer to the child's eye level while keeping the same interaction plane.
	camera.size = 9.1 if index in [2,4] else 8.9
	camera.look_at_from_position(Vector3(0,9.6,17),Vector3(0,0.85,0.1),Vector3.UP)
	# Replace the identical square mat in every room with a context-specific surface.
	if play_root.get_child_count() > 0:
		var old = play_root.get_child(0)
		if old is MeshInstance3D:
			play_root.remove_child(old)
			old.queue_free()
	if index in [2,4,5,6]:
		rounded(Vector3(0,0.115,0.55),Vector3(13.0,0.17,5.95),ROOM_TONES[index].darkened(0.13),play_root,0.07)
		rounded(Vector3(0,0.21,0.55),Vector3(12.65,0.06,5.60),ROOM_TONES[index],play_root,0.022)
	elif index == 7:
		var rug = model("rug",play_root,Vector3(0,0.015,0.7))
		if rug != null:
			rug.scale = Vector3(2.65,1.0,1.65)
	elif index in [1,3]:
		for i in range(3):
			var patch = cylinder(Vector3(-4.2+i*4.2,0.035,0.8 if index==1 else -0.8),1.7,0.055,Color("b8cd9b"),play_root)
			patch.scale.z = 0.76
	else:
		var rug = model("rug",play_root,Vector3(0,0.015,0.8))
		if rug != null:
			rug.scale = Vector3(2.6,1.0,1.38)
	# Readability: these are labels, not giant text over the foreground meshes.
	for item in interactives:
		for child in item["node"].get_children():
			if child is Label3D:
				child.font_size = 42
				child.pixel_size = 0.011
				child.outline_size = 8
				child.position = Vector3(0,0.16,1.55)

func farm_play():
	super.farm_play()
	for item in interactives:
		item["node"].scale = Vector3.ONE*1.29
		item["radius"] = 1.58

func location(index: int):
	super.location(index)
	if not composing_free:
		return
	# Different wall details, away from drag destinations and the active area.
	if index not in [1,3]:
		for x in [-5.0,5.0]:
			var picture = node_at(Vector3(x,2.58,-5.65))
			rounded(Vector3.ZERO,Vector3(0.95,0.76,0.14),Color("ad8667"),picture,0.06)
			rounded(Vector3(0,0,0.084),Vector3(0.79,0.60,0.06),Color("fff4dc"),picture,0.025)
			var dot = ball(Vector3(-0.14,0.07,0.126),Vector3(0.28,0.28,0.07),ROOM_TONES[index],picture)
			dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bar = rounded(Vector3(0.12,-0.12,0.12),Vector3(0.30,0.13,0.06),Color("91ad87"),picture,0.025)
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func ribbon(points: Array, width: float, height: float, tint: Color):
	# Connected smooth strip along a curved route; a single mesh instead of many tiles.
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(points.size()-1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i+1]
		var tangent_a: Vector3 = (b-points[maxi(0,i-1)]).normalized()
		var tangent_b: Vector3 = (points[mini(points.size()-1,i+2)]-a).normalized()
		var side_a = Vector3(-tangent_a.z,0,tangent_a.x)*width*0.5
		var side_b = Vector3(-tangent_b.z,0,tangent_b.x)*width*0.5
		var verts = [a+side_a,a-side_a,b-side_b,b+side_b]
		for j in [0,1,2,0,2,3]:
			var p: Vector3 = verts[j]
			p.y = height
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	var mesh = st.commit()
	var mi = mesh_at(mesh,Vector3.ZERO,tint)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func map_scene():
	# Maintain exact 4 x 2 destinations and their original menu hit areas.
	box(Vector3(0,-0.28,0),Vector3(32,0.56,22),Color("8db78c"))
	var main_path: Array = []
	var river: Array = []
	for i in range(49):
		var x = -16.0+32.0*float(i)/48.0
		main_path.append(Vector3(x,0,0.1+0.48*sin(x*0.38)))
		river.append(Vector3(x,0,6.85+0.32*cos(x*0.48)))
	ribbon(main_path,1.35,0.025,Color("e9cda1"))
	ribbon(river,1.65,0.032,Color("7fb8c5"))
	for x in [-8.4,-2.8,2.8,8.4]:
		ribbon([Vector3(x-0.15,0,-5.8),Vector3(x+0.2,0,-2.8),Vector3(x,0,0),Vector3(x-0.2,0,2.9),Vector3(x,0,5.7)],0.85,0.04,Color("e9cda1"))
	for i in range(8):
		var x = -8.4+(i%4)*5.6
		var z = -3.6 if i<4 else 3.6
		var p = Vector3(x,0,z)
		var pad = cylinder(p+Vector3(0,0.08,0),2.1,0.16,Color("d3deac"))
		pad.scale.z = 0.83
		match i:
			0: house(p,CREAM,ROSE,1.05)
			1:
				house(p,Color("e0af99"),WOOD,1.05)
			2:
				for j in range(3):
					var n = model(["circle","square","triangle"][j],stage,p+Vector3(-0.9+j*0.9,0.52,0))
					if n != null:
						n.scale = Vector3.ONE*0.72
			3:
				tree(p+Vector3(-0.55,0,0),0.85,true)
				tree(p+Vector3(0.65,0,-0.35),0.7,true)
			4:
				for j in range(2):
					var n = model("puzzle",stage,p+Vector3(-0.8+j*1.6,0.37,0))
					if n != null:
						n.rotation_degrees.y = -15.0+j*30.0
						n.scale = Vector3.ONE*0.85
			5:
				for j in range(3):
					var n = model("crayon",stage,p+Vector3(-0.65+j*0.65,0.42,0))
					if n != null:
						n.rotation_degrees.x = 75
						n.rotation_degrees.y = -12+j*12
						n.scale = Vector3.ONE*0.75
			6:
				for j in range(2):
					var n = model("card",stage,p+Vector3(-0.75+j*1.5,0.48,0))
					if n != null:
						n.rotation_degrees.x = -60
						n.scale = Vector3.ONE*0.78
			7: rabbit(p,0.96)
	for x in [-11.5,-5.6,0.0,5.6,11.5]:
		tree(Vector3(x,0,-6.5),0.62,false)
	for x in [-11.0,11.0]:
		tree(Vector3(x,0,5.3),0.65,false)
	setpiece("flowerbed",Vector3(-11.5,0,0.6),0.68)
	setpiece("flowerbed",Vector3(11.5,0,0.6),0.68)
	setpiece("bench",Vector3(0,0,-5.9),0.72)
