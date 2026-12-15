extends SubViewportContainer
# Low-poly miniature world; actual 3D meshes, orthographic camera, no downloaded art.
const SKY = Color("e6f0ed")
const GRASS = Color("8ebd91")
const SAND = Color("e9cfaa")
const CREAM = Color("f5e4ce")
const WOOD = Color("a98268")
const ROSE = Color("c98c89")
const BLUE = Color("87b9bd")
var viewport: SubViewport
var stage: Node3D
var camera: Camera3D
var animated: Array = []
var clock = 0.0
var current_zone = -99
var mats: Dictionary = {}
var active_prop: Node3D

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	stretch_shrink = 2
	viewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	add_child(viewport)
	build(-1)

func material(c: Color) -> StandardMaterial3D:
	var key = c.to_html()
	if not mats.has(key):
		var m = StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.93
		m.metallic_specular = 0.12
		mats[key] = m
	return mats[key]

func node_at(p: Vector3, parent: Node3D = null) -> Node3D:
	var n = Node3D.new()
	(stage if parent == null else parent).add_child(n)
	n.position = p
	return n

func mesh_at(mesh: Mesh, p: Vector3, color: Color, parent: Node3D = null) -> MeshInstance3D:
	var n = MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = material(color)
	(stage if parent == null else parent).add_child(n)
	n.position = p
	return n

func box(p: Vector3, s: Vector3, c: Color, parent: Node3D = null) -> MeshInstance3D:
	var m = BoxMesh.new()
	m.size = s
	return mesh_at(m, p, c, parent)

func ball(p: Vector3, s: Vector3, c: Color, parent: Node3D = null) -> MeshInstance3D:
	var m = SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 12
	m.rings = 6
	var n = mesh_at(m, p, c, parent)
	n.scale = s
	return n

func cylinder(p: Vector3, r: float, h: float, c: Color, parent: Node3D = null, top = -1.0) -> MeshInstance3D:
	var m = CylinderMesh.new()
	m.top_radius = r if top < 0 else top
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 12
	return mesh_at(m, p, c, parent)

func bob(n: Node3D, amplitude = 0.12, speed = 1.5):
	animated.append({"node":n,"base":n.position,"amplitude":amplitude,"speed":speed,"phase":float(animated.size()) * 1.7})

func tree(p: Vector3, scale_factor = 1.0, fruit = false):
	var n = node_at(p)
	n.scale = Vector3.ONE * scale_factor
	cylinder(Vector3(0, 0.65, 0), 0.14, 1.3, WOOD, n)
	var crown = node_at(Vector3(0, 1.55, 0), n)
	ball(Vector3.ZERO, Vector3(1.7,1.7,1.5), Color("79a774"), crown)
	ball(Vector3(-0.43,0.2,0), Vector3(1.1,1.3,1.1), Color("a9c88d"), crown)
	if fruit:
		for q in [Vector3(-0.45,0.1,0.55), Vector3(0.35,-0.1,0.62), Vector3(0.55,0.35,0.15)]:
			ball(q, Vector3.ONE * 0.26, ROSE, crown)
	bob(crown, 0.035, 1.1)
	return n

func house(p: Vector3, color: Color, roof_color: Color, size_factor = 1.0):
	var n = node_at(p)
	n.scale = Vector3.ONE * size_factor
	box(Vector3(0, 0.8, 0), Vector3(2.4,1.6,1.9), color, n)
	var roof = box(Vector3(-0.55,1.83,0), Vector3(1.55,0.16,2.2), roof_color, n)
	roof.rotation_degrees.z = 29
	roof = box(Vector3(0.55,1.83,0), Vector3(1.55,0.16,2.2), roof_color, n)
	roof.rotation_degrees.z = -29
	box(Vector3(0,0.48,0.97), Vector3(0.53,0.95,0.09), WOOD, n)
	for x in [-0.8,0.8]:
		box(Vector3(x,0.99,0.98), Vector3(0.43,0.48,0.07), BLUE, n)
		box(Vector3(x,0.99,1.04), Vector3(0.04,0.48,0.04), CREAM, n)
	return n

func rabbit(p: Vector3, s = 1.0):
	var n = node_at(p)
	n.scale = Vector3.ONE * s
	var fur = Color("f6eadb")
	ball(Vector3(0,0.55,0), Vector3(1.05,1.05,0.94), fur, n)
	ball(Vector3(0,1.23,0.18), Vector3(1.05,0.95,0.9), fur, n)
	for x in [-0.28,0.28]:
		var ear = ball(Vector3(x,1.92,0.1), Vector3(0.31,0.97,0.25), fur,n)
		ear.rotation_degrees.z = -x * 28
		ball(Vector3(x,1.92,0.24), Vector3(0.15,0.7,0.08), ROSE,n)
		ball(Vector3(x,1.29,0.57), Vector3(0.09,0.12,0.07), Color("514946"),n)
		ball(Vector3(x,0.15,0.38), Vector3(0.39,0.28,0.5),fur,n)
	ball(Vector3(0,1.13,0.65), Vector3(0.15,0.1,0.08), ROSE,n)
	bob(n,0.12,1.8)
	return n

func animal(p: Vector3, c: Color, ears_long = false):
	var n = node_at(p)
	ball(Vector3(0,0.57,0), Vector3(1.3,0.92,0.85), c,n)
	ball(Vector3(0,0.95,0.55),Vector3(0.76,0.73,0.75),c,n)
	for x in [-0.33,0.33]:
		for z in [-0.25,0.25]:
			ball(Vector3(x,0.19,z),Vector3(0.23,0.5,0.25),c,n)
		ball(Vector3(x,1.15,0.52),Vector3(0.28,0.59 if ears_long else 0.28,0.26),WOOD,n)
		ball(Vector3(x*0.6,1.01,0.88),Vector3(0.08,0.1,0.08),Color("514946"),n)
	ball(Vector3(0,0.85,0.94),Vector3(0.26,0.16,0.12),ROSE,n)
	bob(n,0.045,1.6)
	return n

func fruit(p: Vector3, c: Color, parent: Node3D = null):
	var n = node_at(p,parent)
	ball(Vector3.ZERO,Vector3(0.5,0.49,0.48),c,n)
	cylinder(Vector3(0,0.28,0),0.035,0.18,WOOD,n)
	return n

func build(index: int):
	if not is_instance_valid(viewport) or current_zone == index:
		return
	current_zone = index
	animated.clear()
	active_prop = null
	if is_instance_valid(stage):
		viewport.remove_child(stage)
		stage.queue_free()
	stage = Node3D.new()
	viewport.add_child(stage)
	var env_node = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7,0.75,0.78)
	env.ambient_light_energy = 0.34
	env_node.environment = env
	stage.add_child(env_node)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 16.0 if index == -1 else 12.0
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0,15,15),Vector3(0,0,0),Vector3.UP)
	camera.current = true
	var light = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48,-35,0)
	light.light_energy = 0.54
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 28.0
	stage.add_child(light)
	if index == -1:
		map_scene()
	else:
		location(index)

func map_scene():
	box(Vector3(0,-0.25,0),Vector3(30,0.5,20), GRASS)
	box(Vector3(0,0.02,0),Vector3(23,0.05,1.8), SAND)
	for x in [-8.4,-2.8,2.8,8.4]:
		box(Vector3(x,0.03,0),Vector3(1.15,0.06,13.4),SAND)
	box(Vector3(0,0.05,6.6),Vector3(30,0.1,1.3),BLUE)
	for x in [-8.4,-2.8,2.8,8.4]:
		box(Vector3(x,0.17,6.6),Vector3(1.7,0.28,1.65),WOOD)
		for k in range(5):
			box(Vector3(x-0.65+k*0.32,0.34,6.6),Vector3(0.27,0.07,1.72),Color("d8b385"))
	for i in range(8):
		var x = -8.4 + (i % 4) * 5.6
		var z = -3.6 if i < 4 else 3.6
		var p = Vector3(x,0,z)
		cylinder(p+Vector3(0,0.12,0),2.15,0.24,Color("d9e0aa"))
		match i:
			0: house(p,CREAM,ROSE)
			1: house(p,ROSE,WOOD)
			2:
				ball(p+Vector3(-0.7,0.65,0),Vector3.ONE*1.1,ROSE)
				box(p+Vector3(0.6,0.6,0),Vector3.ONE*1.05,BLUE)
				cylinder(p+Vector3(0,0.55,-0.9),0.6,1.1,Color("e5bd69"),null,0.0)
			3:
				tree(p+Vector3(-0.65,0,0),0.85,true)
				tree(p+Vector3(0.65,0,-0.5),0.75,true)
			4:
				box(p+Vector3(0,0.24,0),Vector3(2.3,0.28,1.9),WOOD)
				for k in range(4):
					box(p+Vector3(-0.5+(k%2),0.48,-0.4+int(k/2)*0.8),Vector3(0.85,0.28,0.65),[BLUE,ROSE,CREAM,GRASS][k])
			5:
				box(p+Vector3(0,0.2,0),Vector3(2.2,0.22,1.6),CREAM)
				for k in range(4):
					var crayon = cylinder(p+Vector3(-0.7+k*0.45,0.48,0),0.12,1.35,[ROSE,BLUE,GRASS,Color("e7b66b")][k])
					crayon.rotation_degrees.x = 90
			6:
				for k in range(4):
					box(p+Vector3(-0.54+(k%2)*1.08,0.35,-0.5+int(k/2)),Vector3(0.91,0.25,0.85),[ROSE,CREAM,BLUE,GRASS][k])
			7: rabbit(p,0.88)
	for x in [-11.4,-5.7,0.0,5.7,11.4]:
		tree(Vector3(x,0,-6.2),0.7)
		tree(Vector3(x,0,5.65),0.58)
	for i in range(3):
		var cloud = node_at(Vector3(-9+i*9,4,-7))
		for j in range(3):
			ball(Vector3(j*0.65,0,0),Vector3(1.4,0.58,0.9),Color("fff9ed"),cloud)
		bob(cloud,0.16,0.6)

func room():
	box(Vector3(0,-0.19,0),Vector3(24,0.38,15),Color("e4c7a6"))
	for i in range(17):
		box(Vector3(-12+i*1.5,0.015,0),Vector3(0.025,0.025,15),Color("cbaa8d"))
	box(Vector3(0,1.8,-6.8),Vector3(24,3.6,0.25),CREAM)

func location(index: int):
	match index:
		0:
			room()
			box(Vector3(-6,0.8,-4),Vector3(4.0,1.6,1.7),ROSE)
			box(Vector3(-6,1.7,-4),Vector3(4.2,0.2,1.9),CREAM)
			box(Vector3(5,0.45,-4),Vector3(3.0,0.8,1.9),BLUE)
			box(Vector3(5,0.94,-4),Vector3(2.8,0.25,1.7),CREAM)
			cylinder(Vector3(8,0.8,-3.6),0.08,1.6,WOOD)
			cylinder(Vector3(8,1.8,-3.6),0.48,0.6,Color("e8bd6b"),null,0.23)
			box(Vector3(-6,0.12,2.8),Vector3(4.1,0.11,2.6),Color("c4d2ab"))
			box(Vector3(-7.3,0.55,2.9),Vector3(0.9,0.9,0.85),WOOD)
			box(Vector3(-6.3,0.55,2.9),Vector3(0.9,0.9,0.85),Color("c6a9c8"))
			box(Vector3(-5.3,0.55,2.9),Vector3(0.9,0.9,0.85),BLUE)
			box(Vector3(5,1.7,-6.58),Vector3(3.0,1.85,0.15),BLUE)
			for x in [3.45,5.0,6.55]:
				box(Vector3(x,1.7,-6.46),Vector3(0.12,1.95,0.12),CREAM)
			box(Vector3(5,1.7,-6.46),Vector3(3.12,0.12,0.12),CREAM)
			active_prop = node_at(Vector3(7,0,3.2))
			box(Vector3(0,0.5,0),Vector3(2.5,1.0,1.35),ROSE,active_prop)
			box(Vector3(0,1.05,-0.55),Vector3(2.5,0.9,0.35),ROSE,active_prop)
			for x in [-1.12,1.12]:
				box(Vector3(x,0.95,0),Vector3(0.35,0.65,1.25),Color("e0a7a0"),active_prop)
		1:
			box(Vector3(0,-0.18,0),Vector3(24,0.36,15),GRASS)
			house(Vector3(-6,0,-3.5),ROSE,WOOD,1.4)
			for i in range(9):
				box(Vector3(-10+i*2.5,0.5,-5.6),Vector3(0.16,1.0,0.16),CREAM)
			box(Vector3(0,0.6,-5.6),Vector3(20,0.13,0.13),CREAM)
			animal(Vector3(-7,0,3.1),CREAM,true)
			active_prop = animal(Vector3(7,0,-3.3),Color("c6a889"))
			animal(Vector3(7,0,3.5),Color("e6a976"))
		2:
			room()
			box(Vector3(0,0.15,0),Vector3(14,0.25,7.0),Color("d7b58d"))
			active_prop = ball(Vector3(-7,0.85,-3),Vector3.ONE*1.45,ROSE)
			box(Vector3(7,0.7,-3),Vector3.ONE*1.3,BLUE)
			cylinder(Vector3(-7,0.85,3),0.7,1.65,GRASS,null,0.0)
		3:
			box(Vector3(0,-0.18,0),Vector3(24,0.36,15),GRASS)
			for x in [-8,-4,4,8]:
				tree(Vector3(x,0,-3.8),1.25,true)
			tree(Vector3(-8,0,3),0.9,true)
			active_prop = tree(Vector3(8,0,3),1.1,true)
			box(Vector3(0,0.02,0),Vector3(4,0.06,14),SAND)
		4:
			room()
			box(Vector3(0,0.18,0),Vector3(15,0.3,8.0),Color("c9a98b"))
			box(Vector3(-8,0.4,-3.5),Vector3(2.6,0.55,2.2),WOOD)
			for k in range(4):
				var tile = box(Vector3(-8.6+k%2*1.2,0.8,-4.0+int(k/2)*1.0),Vector3(1.02,0.25,0.88),[ROSE,BLUE,GRASS,CREAM][k])
				tile.rotation_degrees.y = (k-2)*6
		5:
			room()
			box(Vector3(0,0.18,0),Vector3(15,0.3,8.0),Color("d4b895"))
			for k in range(5):
				var crayon = cylinder(Vector3(-8.5+k*0.45,0.7,-4),0.17,2.0,[ROSE,BLUE,GRASS,Color("d9a95c"),Color("aa91c7")][k])
				crayon.rotation_degrees.x = 78
				crayon.rotation_degrees.y = k*8
			cylinder(Vector3(8,0.75,-3.8),0.7,1.5,BLUE)
			ball(Vector3(8,1.6,-3.8),Vector3(1.4,0.16,1.4),CREAM)
		6:
			room()
			box(Vector3(0,0.18,0),Vector3(15,0.3,8.0),Color("b1c9b0"))
			for k in range(5):
				var card = box(Vector3(-8,0.6+k*0.12,-4),Vector3(1.9,0.16,2.25),[ROSE,BLUE,GRASS,CREAM,WOOD][k])
				card.rotation_degrees.y = (k-2)*11
			box(Vector3(8,0.55,-4),Vector3(2.6,0.9,1.7),ROSE)
			box(Vector3(8,1.08,-4),Vector3(2.75,0.22,1.85),CREAM)
		7:
			room()
			box(Vector3(-7,0.4,-4.2),Vector3(2.8,0.75,2.0),ROSE)
			box(Vector3(-7,0.91,-4.2),Vector3(2.7,0.28,1.85),CREAM)
			active_prop = rabbit(Vector3(6.7,0,-2.8),1.45)
			fruit(Vector3(7,0.4,3.6),Color("e39c63"))

func celebrate():
	if is_instance_valid(active_prop):
		var tween = create_tween()
		tween.tween_property(active_prop,"scale",active_prop.scale*1.12,0.18).set_trans(Tween.TRANS_SINE)
		tween.tween_property(active_prop,"scale",active_prop.scale,0.25)

func _process(delta):
	if not visible:
		return
	clock += delta
	for item in animated:
		var n = item["node"] as Node3D
		if is_instance_valid(n):
			var base: Vector3 = item["base"]
			base.y += sin(clock * item["speed"] + item["phase"]) * item["amplitude"]
			n.position = base
