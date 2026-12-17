extends "res://polish_world.gd"
# V8: layered imported bone clips and inexpensive map contact shadows.
# Free-play scenes retain real directional shadows and all original inputs.
var actors: Array = []
var contact_material: StandardMaterial3D

func release_scene():
	actors.clear()
	super.release_scene()

func build(index: int):
	super.build(index)
	if index != -1 or not is_instance_valid(stage) or stage.has_meta("contact_shadows"):
		return
	for light in stage.find_children("*","DirectionalLight3D",true,false):
		light.shadow_enabled = false
	stage.set_meta("contact_shadows",true)
	for i in range(8):
		var x = -8.4+(i%4)*5.6
		var z = -3.6 if i<4 else 3.6
		contact_shadow(Vector3(x,0.165,z),Vector2(3.35,2.55))
	for x in [-11.5,-5.6,0.0,5.6,11.5]:
		contact_shadow(Vector3(x,0.045,-6.5),Vector2(1.7,1.45))
	for x in [-11.0,11.0]:
		contact_shadow(Vector3(x,0.045,5.3),Vector2(1.7,1.45))
	# Never reduce render frequency to manufacture a higher frame-rate result.
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE

func contact_shadow(p: Vector3, dimensions: Vector2):
	if contact_material == null:
		var image = Image.create(64,64,false,Image.FORMAT_RGBA8)
		for y in range(64):
			for x in range(64):
				var q = Vector2(float(x)-31.5,float(y)-31.5)/31.5
				var alpha = pow(maxf(0.0,1.0-q.length_squared()),2.4)*0.34
				image.set_pixel(x,y,Color(0.25,0.31,0.23,alpha))
		contact_material = StandardMaterial3D.new()
		contact_material.albedo_texture = ImageTexture.create_from_image(image)
		contact_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		contact_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var plane = PlaneMesh.new()
	plane.size = dimensions
	var node = MeshInstance3D.new()
	node.mesh = plane
	node.material_override = contact_material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("soft_contact",true)
	stage.add_child(node)
	node.position = p

func render_report() -> Dictionary:
	var shadows = false
	var contacts = 0
	if is_instance_valid(stage):
		for light in stage.find_children("*","DirectionalLight3D",true,false):
			shadows = shadows or light.shadow_enabled
		for node in stage.find_children("*","MeshInstance3D",true,false):
			if node.has_meta("soft_contact"):
				contacts += 1
	return {"dynamic_shadows":shadows,"contact_shadows":contacts}

func make_pet(p: Vector3, fur: Color, kind: String) -> Node3D:
	var n = super.make_pet(p,fur,kind)
	for player in n.find_children("*","AnimationPlayer",true,false):
		var base: Animation = null
		for name in player.get_animation_list():
			if name != "RESET":
				base = player.get_animation(name)
				break
		if base == null:
			continue
		var lib = AnimationLibrary.new()
		for state in ["idle","walk","happy","eat","sleep"]:
			lib.add_animation(state,motion_clip(base,state))
		player.add_animation_library("Motion",lib)
		player.play("Motion/idle",0.12)
		actors.append({"node":n,"player":player,"state":"idle","last":n.global_position,"kind":kind})
		break
	return n

func motion_clip(base: Animation, state: String) -> Animation:
	var clip = base.duplicate(true) as Animation
	clip.loop_mode = Animation.LOOP_LINEAR
	if state == "idle":
		return clip
	for t in range(clip.get_track_count()):
		if clip.track_get_type(t) != Animation.TYPE_ROTATION_3D or clip.track_get_key_count(t) < 1:
			continue
		var path = str(clip.track_get_path(t))
		var arm = "ArmJoint" in path
		var foot = "FootJoint" in path
		var chest = path.ends_with(":Chest")
		if not arm and not foot and not chest:
			continue
		var sign_side = -1.0 if path.ends_with("L") else 1.0
		var rest_pose: Quaternion = clip.track_get_key_value(t,0)
		for k in range(clip.track_get_key_count(t)-1,-1,-1):
			clip.track_remove_key(t,k)
		for k in range(17):
			var fraction = float(k)/16.0
			var phase = TAU*fraction
			var angle = 0.0
			var tilt = 0.0
			match state:
				"walk":
					angle = (0.38 if foot else -0.26 if arm else 0.035)*sin(phase)*sign_side
					tilt = 0.045*sin(phase*2.0)
				"happy":
					angle = (0.30 if arm else 0.15 if foot else 0.03)*sin(phase)
					tilt = (0.30 if arm else 0.04)*sign_side*(0.5+0.5*sin(phase))
				"eat":
					angle = (-0.30+0.12*cos(phase*2.0)) if arm else 0.04*sin(phase) if chest else 0.0
					tilt = 0.06*sign_side if arm else 0.0
				"sleep":
					angle = -0.17 if arm else 0.12 if foot else 0.0
					tilt = 0.11*sign_side if arm else 0.0
			var rotation = (rest_pose*Quaternion(Vector3.RIGHT,angle)*Quaternion(Vector3.FORWARD,tilt)).normalized()
			clip.rotation_track_insert_key(t,fraction*clip.length,rotation)
	return clip

func motion_report() -> Array:
	var result: Array = []
	for actor in actors:
		if is_instance_valid(actor["node"]) and is_instance_valid(actor["player"]):
			var player = actor["player"] as AnimationPlayer
			result.append({"kind":actor["kind"],"state":actor["state"],"clips":player.get_animation_library("Motion").get_animation_list().size(),"playing":player.current_animation})
	return result

func _process(delta):
	super._process(delta)
	if not free_mode or not visible or delta <= 0.0:
		return
	for actor in actors:
		var n = actor["node"] as Node3D
		var player = actor["player"] as AnimationPlayer
		if not is_instance_valid(n) or not is_instance_valid(player):
			continue
		var displacement: Vector3 = n.global_position-actor["last"]
		actor["last"] = n.global_position
		var speed = Vector2(displacement.x,displacement.z).length()/delta
		var next = "idle"
		if speed > 0.18:
			next = "walk"
		elif current_free_index == 7 and pet_state == "sleeping":
			next = "sleep"
		elif current_free_index == 7 and pet_state == "feeding":
			next = "eat"
		elif absf(displacement.y)/delta > 0.16:
			next = "happy"
		if actor["state"] != next:
			actor["state"] = next
			player.play("Motion/"+next,0.14)
			player.speed_scale = 2.15 if next=="walk" else 1.55 if next in ["eat","happy"] else 0.65 if next=="sleep" else 1.0
		# Turn gently toward the direction of movement; settle facing the child.
		var target_yaw = clampf(displacement.x*220.0,-32.0,32.0) if next=="walk" else 0.0
		n.rotation_degrees.y = lerpf(n.rotation_degrees.y,target_yaw,minf(delta*9.0,1.0))

func location(index: int):
	super.location(index)
	# Remove a redundant off-screen rug in rooms where a main rug already exists.
	if composing_free and index in [0,7]:
		for child in stage.get_children():
			if child is Node3D and child.get_meta("art_model","") == "rug":
				stage.remove_child(child)
				child.queue_free()
