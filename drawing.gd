extends Control
# Constant-size raster canvas: no ever-growing list of strokes to redraw.
const W = 768
const H = 432
const ART = "user://drawing.png"
const TMP = "user://drawing.tmp.png"
const PAPER = Color("fffdf8")
const OUTLINE = Color("64584d")
var ink = Color("d9898c")
var bitmap: Image
var texture: ImageTexture
var previous: Image
var active = false
var finger = -1
var last = Vector2i.ZERO
var dirty = false
var pending_upload = false
var painted = false
var tool = "brush"

func _ready():
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	bitmap = Image.create(W,H,false,Image.FORMAT_RGBA8)
	bitmap.fill(PAPER)
	if FileAccess.file_exists(ART):
		var saved = Image.load_from_file(ART)
		if saved != null and not saved.is_empty():
			if saved.get_width() != W or saved.get_height() != H:
				saved.resize(W,H,Image.INTERPOLATE_BILINEAR)
			saved.convert(Image.FORMAT_RGBA8)
			bitmap = saved
			painted = true
	texture = ImageTexture.create_from_image(bitmap)

func _process(_delta):
	if pending_upload and texture != null:
		texture.update(bitmap)
		pending_upload = false
		queue_redraw()

func _exit_tree():
	if dirty:
		save_art()

func _draw():
	if texture != null:
		draw_texture_rect(texture,Rect2(Vector2.ZERO,size),false)

func pixel(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(p.x/maxf(size.x,1.0)*W),0,W-1),clampi(int(p.y/maxf(size.y,1.0)*H),0,H-1))

func snapshot():
	previous = bitmap.duplicate() as Image

func mark():
	painted = true
	dirty = true
	pending_upload = true

func stamp(p: Vector2i, radius: int, color: Color):
	for y in range(maxi(0,p.y-radius),mini(H,p.y+radius+1)):
		var span = int(sqrt(maxi(0,radius*radius-(y-p.y)*(y-p.y))))
		var left = maxi(0,p.x-span)
		var right = mini(W,p.x+span+1)
		bitmap.fill_rect(Rect2i(left,y,right-left,1),color)

func line(a: Vector2i,b: Vector2i,radius: int,color: Color):
	var steps = maxi(1,int(ceil(Vector2(a).distance_to(Vector2(b))/3.0)))
	for i in range(steps+1):
		stamp(Vector2i(Vector2(a).lerp(Vector2(b),float(i)/steps)),radius,color)

func begin(p: Vector2):
	if bitmap == null:
		return
	snapshot()
	last = pixel(p)
	active = true
	if tool == "fill":
		bucket(last,ink)
		active = false
	else:
		stamp(last,15 if tool == "eraser" else 7,PAPER if tool == "eraser" else ink)
	mark()

func move(p: Vector2):
	if not active:
		return
	var current = pixel(p)
	line(last,current,15 if tool == "eraser" else 7,PAPER if tool == "eraser" else ink)
	last = current
	mark()

func end():
	active = false
	finger = -1
	if dirty:
		save_art()

func _gui_input(event):
	if event is InputEventScreenTouch:
		if event.pressed and finger == -1 and not active:
			finger = event.index
			begin(event.position)
		elif not event.pressed and event.index == finger:
			end()
		accept_event()
	elif event is InputEventScreenDrag:
		if event.index == finger:
			move(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.device != -1 and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			begin(event.position)
		else:
			end()
		accept_event()
	elif event is InputEventMouseMotion and event.device != -1 and active and finger == -1:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			end()
		else:
			move(event.position)
		accept_event()

func bucket(start: Vector2i, color: Color):
	var old = bitmap.get_pixelv(start)
	if old.is_equal_approx(color) or old.is_equal_approx(OUTLINE):
		return
	# Scanline flood fill: contiguous rows in bulk, bounded by the fixed image.
	var stack: Array[Vector2i] = [start]
	while not stack.is_empty():
		var p = stack.pop_back()
		if not bitmap.get_pixelv(p).is_equal_approx(old):
			continue
		var left = p.x
		var right = p.x
		while left > 0 and bitmap.get_pixel(left-1,p.y).is_equal_approx(old):
			left -= 1
		while right < W-1 and bitmap.get_pixel(right+1,p.y).is_equal_approx(old):
			right += 1
		bitmap.fill_rect(Rect2i(left,p.y,right-left+1,1),color)
		for y in [p.y-1,p.y+1]:
			if y < 0 or y >= H:
				continue
			var in_run = false
			for x in range(left,right+1):
				var match_color = bitmap.get_pixel(x,y).is_equal_approx(old)
				if match_color and not in_run:
					stack.append(Vector2i(x,y))
				in_run = match_color

func outline_circle(center: Vector2i,radius: int):
	var prev = center+Vector2i(radius,0)
	for i in range(1,97):
		var a = TAU*float(i)/96.0
		var point = center+Vector2i(Vector2(cos(a),sin(a))*radius)
		line(prev,point,3,OUTLINE)
		prev = point

func template(kind: int):
	snapshot()
	bitmap.fill(PAPER)
	if kind == 0:
		for i in range(5):
			var angle = TAU*float(i)/5.0-PI/2
			outline_circle(Vector2i(384,183)+Vector2i(Vector2(cos(angle),sin(angle))*84),49)
		outline_circle(Vector2i(384,183),35)
		line(Vector2i(384,315),Vector2i(384,400),4,OUTLINE)
	else:
		var points = [Vector2i(235,190),Vector2i(384,55),Vector2i(533,190),Vector2i(506,190),Vector2i(506,385),Vector2i(262,385),Vector2i(262,190),Vector2i(235,190)]
		for i in range(points.size()-1):
			line(points[i],points[i+1],4,OUTLINE)
		line(Vector2i(262,190),Vector2i(506,190),4,OUTLINE)
		for p in [Vector2i(315,250),Vector2i(453,250)]:
			line(p-Vector2i(26,26),p+Vector2i(26,-26),3,OUTLINE)
			line(p+Vector2i(26,-26),p+Vector2i(26,26),3,OUTLINE)
			line(p+Vector2i(26,26),p+Vector2i(-26,26),3,OUTLINE)
			line(p+Vector2i(-26,26),p-Vector2i(26,26),3,OUTLINE)
		line(Vector2i(355,385),Vector2i(355,300),3,OUTLINE)
		line(Vector2i(355,300),Vector2i(413,300),3,OUTLINE)
		line(Vector2i(413,300),Vector2i(413,385),3,OUTLINE)
	mark()
	save_art()

func set_tool(value: String):
	if value in ["brush","eraser","fill"]:
		tool = value

func undo():
	if previous == null:
		return
	bitmap = previous
	previous = null
	mark()
	save_art()

func clear_art():
	if bitmap == null:
		return
	snapshot()
	bitmap.fill(PAPER)
	active = false
	finger = -1
	painted = false
	dirty = false
	pending_upload = true
	if FileAccess.file_exists(ART):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ART))

func has_ink() -> bool:
	return painted

func save_art() -> Error:
	if bitmap == null or not dirty:
		return OK
	var err = bitmap.save_png(TMP)
	if err != OK:
		return err
	err = DirAccess.rename_absolute(ProjectSettings.globalize_path(TMP),ProjectSettings.globalize_path(ART))
	if err == OK:
		dirty = false
	return err

func archive_art() -> String:
	if bitmap == null or not painted:
		return ""
	var folder = "user://gallery"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) != OK:
		return ""
	# Never silently delete drawings when capacity is reached.
	if DirAccess.get_files_at(folder).size() >= 100:
		return ""
	var stamp = str(int(Time.get_unix_time_from_system()*1000.0))
	var path = folder+"/"+stamp+".png"
	var suffix = 1
	while FileAccess.file_exists(path):
		path = folder+"/"+stamp+"_"+str(suffix)+".png"
		suffix += 1
	var temp = path+".tmp"
	if bitmap.save_png(temp) != OK:
		return ""
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path)) != OK:
		return ""
	return path
