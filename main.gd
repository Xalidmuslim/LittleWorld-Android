extends Control
const DATA = preload("res://game_data.gd")
const DRAWING = preload("res://drawing.gd")
const WORLD = preload("res://motion_world.gd")
const BACKUP = preload("res://backup.gd")
const PROGRESS = preload("res://progress.gd")
const DRAG_TILE = preload("res://drag_tile.gd")
const ACTIVITIES = preload("res://activities.gd")
const BG = Color("f6eee0")
const INK = Color("493b35")
const GREEN = Color("d4e2c2")
var body: VBoxContainer
var audio: AudioStreamPlayer
var screen = "menu"
var zone_index = 0
var question_index = 0
var locked = false
var generation = 0
var elapsed = 0.0
var limit_minutes = 15
var mute = false
var memory_values: Array = []
var memory_buttons: Array[Button] = []
var memory_open: Array[int] = []
var memory_found: Array[int] = []
var puzzle_buttons: Array[Button] = []
var puzzle_board: Array[Button] = []
var puzzle_order: Array = []
var puzzle_selected = -1
var puzzle_count = 0
var puzzle_texture: Texture2D
var gate_expected = 0
var drawing
var world
var fx_player: AudioStreamPlayer
var textures: Dictionary = {}
var clips: Dictionary = {}
var completed: Dictionary = {}
var levels: Dictionary = {}
var autosave = 0.0
var paused_session = false
var wrong_attempts = 0
var session_errors = 0
var quiz_buttons: Dictionary = {}
var activity_index = 0
var activity_count = 0
var activity_used: Array[int] = []
var activity_buttons: Array[Button] = []
var activity_target
var activity_counter: Label
var activity_mode = false
var free_caption: Label
var gallery_page = 0
var backup_caption: Label

func _ready():
	audio = AudioStreamPlayer.new()
	add_child(audio)
	fx_player = AudioStreamPlayer.new()
	fx_player.volume_db = -9.0
	add_child(fx_player)
	var cfg = ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		limit_minutes = int(cfg.get_value("parent", "minutes", 15))
		mute = bool(cfg.get_value("parent", "mute", false))
	var state = PROGRESS.load_state()
	if not state.is_empty():
		limit_minutes = state["limit"]
		mute = state["mute"]
		elapsed = state["elapsed"]
		completed = state["completed"]
		levels = state["levels"]
	world = WORLD.new()
	world.name = "WorldLayer"
	add_child(world)
	world.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world.reacted.connect(on_world_reacted)
	menu()

func _process(delta):
	if paused_session:
		return
	if screen in ["menu", "quiz", "memory", "puzzle", "paint", "done", "activity", "free", "gallery", "art_view"]:
		elapsed += delta
		autosave += delta
		if limit_minutes > 0 and elapsed >= limit_minutes * 60:
			save_progress()
			rest()
		elif autosave >= 3.0:
			save_progress()

func _notification(what):
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen != "rest" and screen != "menu":
			menu()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		paused_session = true
		save_progress()
		if screen == "paint" and is_instance_valid(drawing):
			drawing.save_art()
		audio.stop()
		fx_player.stop()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		paused_session = false

func style(color: Color, radius = 24, shadow = true) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	if shadow:
		s.shadow_color = Color(0.35, 0.29, 0.2, 0.14)
		s.shadow_size = 5
		s.shadow_offset = Vector2(0, 4)
	return s

func tex(id: String) -> Texture2D:
	if not textures.has(id):
		textures[id] = load("res://assets/%s.svg" % id)
	return textures[id] as Texture2D

func say(id: String):
	audio.stop()
	if not mute:
		var key = "voice/" + id
		if not clips.has(key):
			clips[key] = load("res://%s.wav" % key)
		var stream = clips[key] as AudioStream
		if stream != null:
			audio.stream = stream
			audio.play()

func reset_screen(next: String):
	if screen == "paint" and is_instance_valid(drawing):
		drawing.save_art()
	generation += 1
	locked = false
	screen = next
	audio.stop()
	fx_player.stop()
	if is_instance_valid(body):
		remove_child(body)
		body.queue_free()
	var background = get_node_or_null("Backdrop")
	if background == null:
		background = ColorRect.new()
		background.name = "Backdrop"
		background.color = BG
		background.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(background)
		background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		move_child(background, 0)
	world.visible = next in ["menu","quiz","activity","memory","puzzle","done","free"]
	world.set_process(world.visible)
	if world.visible and next != "free":
		world.build(-1 if next == "menu" else zone_index)
	elif not world.visible:
		world.release_scene()
	# Bound cached audio; active streams retain their own resource references.
	if clips.size() > 20:
		clips.clear()
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	add_child(body)
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.offset_left = 30
	body.offset_right = -30
	body.offset_top = 20
	body.offset_bottom = -20
	save_progress()

func label(text: String, font_size = 30) -> Label:
	var l = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", INK)
	l.add_theme_color_override("font_outline_color", Color("fff7e5"))
	l.add_theme_constant_override("outline_size", 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func button(text: String, color: Color = GREEN, min_size = Vector2(110, 64)) -> Button:
	var b = DRAG_TILE.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 26)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(state, INK)
	b.add_theme_stylebox_override("normal", style(color))
	b.add_theme_stylebox_override("hover", style(color.lightened(0.08)))
	b.add_theme_stylebox_override("pressed", style(color.darkened(0.08), 24, false))
	b.add_theme_stylebox_override("disabled", style(color.darkened(0.03), 24, false))
	return b

func picture(texture: Texture2D, min_size = Vector2(100, 100)) -> TextureRect:
	var p = TextureRect.new()
	p.texture = texture
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.custom_minimum_size = min_size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func tile(title: String, texture: Texture2D, color: Color, min_size = Vector2(200, 190)) -> Button:
	var b = button("", color, min_size)
	var box = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 12
	box.offset_right = -12
	box.offset_top = 8
	box.offset_bottom = -8
	var p = picture(texture, Vector2(70, 70))
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(p)
	if not title.is_empty():
		box.add_child(label(title, 24))
	return b

func row(center = false) -> HBoxContainer:
	var r = HBoxContainer.new()
	r.add_theme_constant_override("separation", 16)
	if center:
		r.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(r)
	return r

func header(title: String, show_back = true) -> HBoxContainer:
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel",style(Color("fff5e6"),22,false))
	body.add_child(panel)
	var r = HBoxContainer.new()
	r.add_theme_constant_override("separation",14)
	panel.add_child(r)
	if show_back:
		var back = button("", Color("f5e9d8"), Vector2(90, 72))
		back.icon = tex("house")
		back.expand_icon = true
		back.tooltip_text = "Домой"
		back.pressed.connect(menu)
		r.add_child(back)
	var l = label(title, 33)
	l.add_theme_color_override("font_shadow_color", Color(1,1,1,0.9))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	return r

func menu():
	if limit_minutes > 0 and elapsed >= limit_minutes * 60:
		rest()
		return
	reset_screen("menu")
	var r = header("Маленький мир", false)
	var parent = button("Родителям", Color("eee2d0"), Vector2(170, 64))
	r.add_child(parent)
	parent.pressed.connect(gate.bind(false))
	
	for y in range(2):
		var sites = row()
		sites.size_flags_vertical = Control.SIZE_EXPAND_FILL
		for x in range(4):
			var i = y * 4 + x
			var z = DATA.ZONES[i]
			var cell = VBoxContainer.new()
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sites.add_child(cell)
			var space = Button.new()
			space.focus_mode = Control.FOCUS_NONE
			space.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			space.size_flags_vertical = Control.SIZE_EXPAND_FILL
			space.add_theme_stylebox_override("normal",style(Color(1,1,1,0),20,false))
			space.add_theme_stylebox_override("hover",style(Color(1,1,1,0.06),20,false))
			space.add_theme_stylebox_override("pressed",style(Color(1,1,1,0.14),20,false))
			space.pressed.connect(free_play.bind(i))
			cell.add_child(space)
			var b = button(z["title"], Color(z["color"]), Vector2(150,68))
			b.icon = tex(z["icon"])
			b.expand_icon = true
			b.add_theme_font_size_override("font_size", 22)
			b.add_theme_constant_override("icon_max_width", 48)
			cell.add_child(b)
			b.pressed.connect(free_play.bind(i))
			var spacer = Control.new()
			spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			spacer.custom_minimum_size = Vector2(0,12)
			cell.add_child(spacer)
	say("map")

func start_zone(index: int):
	if limit_minutes > 0 and elapsed >= limit_minutes * 60:
		rest()
		return
	zone_index = index
	question_index = 0
	wrong_attempts = 0
	session_errors = 0
	activity_mode = false
	match DATA.ZONES[index]["id"]:
		"memory": start_memory()
		"puzzle": start_puzzle()
		"paint": start_paint()
		_: quiz()

func quiz():
	reset_screen("quiz")
	wrong_attempts = 0
	quiz_buttons.clear()
	var z = DATA.ZONES[zone_index]
	var q = z["questions"][question_index]
	var r = header(z["title"])
	var repeat = button("↻", Color("eee2d0"), Vector2(84, 72))
	repeat.tooltip_text = "Повторить"
	repeat.pressed.connect(repeat_voice.bind(q["voice"]))
	r.add_child(repeat)
	var prompt = label(q["prompt"], 32)
	prompt.add_theme_color_override("font_outline_color",Color("fff5e6"))
	prompt.add_theme_constant_override("outline_size",5)
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(prompt)
	if z["id"] == "pet":
		body.add_child(picture(tex("rabbit"), Vector2(100, 100)))
	var cards = row(true)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var choices = adaptive_choices(q)
	for id in choices:
		var b = tile("", tex(id), Color(z["color"]), Vector2(180, 160))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards.add_child(b)
		quiz_buttons[id] = b
		b.pressed.connect(check_answer.bind(id, b))
	body.add_child(label("● ".repeat(question_index + 1) + "○ ".repeat(z["questions"].size() - question_index - 1), 25))
	if not ACTIVITIES.get_tasks(z["id"]).is_empty():
		var play = button("Играть", Color("f5e9d8"),Vector2(170,58))
		play.pressed.connect(enter_zone.bind(zone_index))
		body.add_child(play)
	say(q["voice"])

func check_answer(id: String, b: Button):
	if locked or screen != "quiz":
		return
	var q = DATA.ZONES[zone_index]["questions"][question_index]
	if id != q["answer"]:
		wrong_attempts += 1
		session_errors += 1
		if wrong_attempts >= 2:
			show_quiz_hint(q["answer"])
			say("hint")
		else:
			say("retry")
		return
	locked = true
	b.modulate = Color("b9e8af")
	bounce(b)
	world.celebrate()
	sfx("success")
	say("good")
	var token = generation
	await get_tree().create_timer(feedback_duration(0.65)).timeout
	if generation != token:
		return
	question_index += 1
	if question_index >= DATA.ZONES[zone_index]["questions"].size():
		complete()
	else:
		quiz()

func complete():
	var id = DATA.ZONES[zone_index]["id"]
	completed[id] = mini(999,int(completed.get(id,0))+1)
	var level = skill_level()
	levels[id] = clampi(level + (1 if session_errors == 0 else (-1 if session_errors >= 3 else 0)),0,2)
	save_progress()
	reset_screen("done")
	header("У тебя получилось!")
	var star = picture(tex("yellow_star"), Vector2(210, 220))
	star.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(star)
	bounce(star)
	body.add_child(label("Молодец!", 40))
	var r = row(true)
	var again = button("Ещё раз", GREEN, Vector2(230, 80))
	if activity_mode:
		again.pressed.connect(enter_zone.bind(zone_index))
	else:
		again.pressed.connect(start_zone.bind(zone_index))
	r.add_child(again)
	var home = button("Домой", Color("eee2d0"), Vector2(230, 80))
	home.pressed.connect(menu)
	r.add_child(home)
	say("done")

func start_memory():
	reset_screen("memory")
	header("Найди пару")
	body.add_child(label("Открой две одинаковые картинки", 30))
	var pairs = 2 + skill_level()
	var pool = ["apple", "rabbit", "orange", "pear"]
	memory_values.clear()
	for i in range(pairs):
		memory_values.append(pool[i])
		memory_values.append(pool[i])
	memory_values.shuffle()
	memory_buttons.clear()
	memory_open.clear()
	memory_found.clear()
	for y in range(2):
		var r = row(true)
		r.size_flags_vertical = Control.SIZE_EXPAND_FILL
		for x in range(pairs):
			var i = y * pairs + x
			var b = tile("", tex("cards"), Color("dceee6"), Vector2(145, 130))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.add_child(b)
			memory_buttons.append(b)
			b.pressed.connect(flip.bind(i))
	say("memory")

func set_tile(b: Button, texture: Texture2D):
	var image = b.get_child(0).get_child(0) as TextureRect
	image.texture = texture

func flip(i: int):
	if locked or i < 0 or i >= memory_values.size() or i in memory_open or i in memory_found:
		return
	memory_open.append(i)
	set_tile(memory_buttons[i], tex(memory_values[i]))
	bounce(memory_buttons[i])
	sfx("card")
	if memory_open.size() < 2:
		return
	locked = true
	var a = memory_open[0]
	var b = memory_open[1]
	var token = generation
	if memory_values[a] == memory_values[b]:
		memory_found.append(a)
		memory_found.append(b)
		memory_buttons[a].modulate = Color("c4e5bc")
		memory_buttons[b].modulate = Color("c4e5bc")
		say("good")
		await get_tree().create_timer(feedback_duration(0.8)).timeout
		if generation != token:
			return
		if memory_found.size() == memory_values.size():
			complete()
			return
	else:
		session_errors += 1
		await get_tree().create_timer(1.3).timeout
		if generation != token:
			return
		set_tile(memory_buttons[a], tex("cards"))
		set_tile(memory_buttons[b], tex("cards"))
	memory_open.clear()
	locked = false

func piece(id: int) -> AtlasTexture:
	var a = AtlasTexture.new()
	a.atlas = puzzle_texture
	var half_height = 256 if puzzle_order.size() == 2 else 128
	a.region = Rect2((id % 2) * 128, int(id / 2) * 128, 128, half_height)
	return a

func start_puzzle():
	reset_screen("puzzle")
	header("Собери картинку")
	body.add_child(label("Перенеси кусочек на его место", 28))
	puzzle_texture = tex(["house", "rabbit", "apple"].pick_random())
	puzzle_order = [0,1] if skill_level() == 0 else [0,1,2,3]
	puzzle_order.shuffle()
	puzzle_buttons.clear()
	puzzle_board.clear()
	puzzle_selected = -1
	puzzle_count = 0
	var r = row(true)
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sample = picture(puzzle_texture, Vector2(180, 180))
	r.add_child(sample)
	var pieces = GridContainer.new()
	pieces.columns = 2
	pieces.add_theme_constant_override("h_separation", 12)
	pieces.add_theme_constant_override("v_separation", 12)
	r.add_child(pieces)
	var board = GridContainer.new()
	board.columns = 2
	board.add_theme_constant_override("h_separation", 4)
	board.add_theme_constant_override("v_separation", 4)
	r.add_child(board)
	for i in range(puzzle_order.size()):
		var b = tile("", piece(puzzle_order[i]), Color("e4dfef"), Vector2(145,155))
		b.payload = {"kind":"puzzle","id":i}
		b.preview_texture = piece(puzzle_order[i])
		pieces.add_child(b)
		puzzle_buttons.append(b)
		b.pressed.connect(select_piece.bind(i))
		var slot = tile("", piece(i), Color("f0e5d7"), Vector2(145,155))
		(slot.get_child(0) as Control).modulate.a = 0.3
		slot.drop_kind = "puzzle"
		slot.item_dropped.connect(drop_piece.bind(i))
		board.add_child(slot)
		puzzle_board.append(slot)
		slot.pressed.connect(place_piece.bind(i))
	say("puzzle")

func select_piece(i: int):
	if locked or i < 0 or i >= puzzle_buttons.size() or puzzle_buttons[i].disabled:
		return
	if puzzle_selected >= 0:
		puzzle_buttons[puzzle_selected].modulate = Color.WHITE
	puzzle_selected = i
	puzzle_buttons[i].modulate = Color("a9bfe8")

func place_piece(i: int):
	if locked or puzzle_selected < 0 or i < 0 or i >= puzzle_board.size() or puzzle_board[i].disabled:
		return
	if puzzle_order[puzzle_selected] != i:
		session_errors += 1
		say("retry")
		if session_errors % 2 == 0:
			bounce(puzzle_board[puzzle_order[puzzle_selected]])
		return
	(puzzle_board[i].get_child(0) as Control).modulate.a = 1.0
	puzzle_board[i].disabled = true
	puzzle_buttons[puzzle_selected].disabled = true
	puzzle_buttons[puzzle_selected].modulate.a = 0.0
	puzzle_selected = -1
	puzzle_count += 1
	bounce(puzzle_board[i])
	sfx("wood")
	if puzzle_count == puzzle_order.size():
		complete()
	else:
		say("good")

func start_paint():
	reset_screen("paint")
	var h = header("Рисование")
	var archive = button("Сохранить",GREEN,Vector2(150,62))
	archive.pressed.connect(archive_current_art)
	h.add_child(archive)
	var gallery = button("Галерея",Color("eee2d0"),Vector2(130,62))
	gallery.pressed.connect(show_gallery.bind(0))
	h.add_child(gallery)
	drawing = DRAWING.new()
	drawing.custom_minimum_size = Vector2(400, 270)
	drawing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(drawing)
	var r = row(true)
	for hex in ["d9898c", "e8b764", "88b383", "7faed1", "ae9bd4", "665957"]:
		var b = button("", Color(hex), Vector2(70, 60))
		b.pressed.connect(set_ink.bind(Color(hex)))
		r.add_child(b)
	var tools = row(true)
	for pair in [["Кисть","brush"],["Ластик","eraser"],["Заливка","fill"]]:
		var tool = button(pair[0],Color("eee2d0"),Vector2(130,58))
		tool.pressed.connect(Callable(drawing,"set_tool").bind(pair[1]))
		tools.add_child(tool)
	for item in [["Цветок","template",0],["Домик","template",1]]:
		var template_button = button(item[0],Color("eee2d0"),Vector2(130,58))
		template_button.pressed.connect(Callable(drawing,item[1]).bind(item[2]))
		tools.add_child(template_button)
	var undo = button("↶", Color("eee2d0"), Vector2(72,58))
	undo.pressed.connect(Callable(drawing,"undo"))
	tools.add_child(undo)
	var clear = button("Очистить", Color("eee2d0"), Vector2(145,58))
	clear.pressed.connect(Callable(drawing, "clear_art"))
	tools.add_child(clear)
	say("paint")

func set_ink(color: Color):
	drawing.ink = color
	if drawing.tool == "eraser":
		drawing.set_tool("brush")

func gate(from_rest: bool):
	reset_screen("gate")
	header("Для взрослых", false)
	var a = randi_range(17, 39)
	var b = randi_range(12, 29)
	gate_expected = a + b
	body.add_child(label("Введите результат:  %d + %d" % [a, b], 40))
	var r = row(true)
	var entry = LineEdit.new()
	entry.placeholder_text = "Ответ"
	entry.max_length = 2
	entry.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	entry.custom_minimum_size = Vector2(220, 90)
	entry.add_theme_font_size_override("font_size", 34)
	r.add_child(entry)
	var ok = button("Подтвердить", GREEN, Vector2(220, 90))
	r.add_child(ok)
	ok.pressed.connect(func(): gate_answer(entry.text, from_rest))
	entry.text_submitted.connect(func(value): gate_answer(value, from_rest))
	var cancel = button("Назад", Color("eee2d0"))
	body.add_child(cancel)
	if from_rest:
		cancel.pressed.connect(rest)
	else:
		cancel.pressed.connect(menu)

func gate_answer(value: String, from_rest: bool):
	if value.is_valid_int() and value.to_int() == gate_expected:
		parent_settings()
	elif from_rest:
		rest()
	else:
		menu()

func parent_settings():
	reset_screen("parent")
	header("Настройки для родителей", false)
	body.add_child(label("Лимит одной игровой сессии", 32))
	var total = 0
	for key in completed:
		total += int(completed[key])
	body.add_child(label("Завершено занятий: %d" % total, 25))
	var r = row(true)
	for minutes in [5, 10, 15, 20, 0]:
		var title = "%d мин" % minutes if minutes > 0 else "Без лимита"
		var b = button(title, GREEN if minutes == limit_minutes else Color("eee2d0"), Vector2(160, 80))
		b.pressed.connect(change_limit.bind(minutes))
		r.add_child(b)
	var sound = button("Подсказки: выключены" if mute else "Подсказки: включены")
	sound.pressed.connect(toggle_sound)
	body.add_child(sound)
	var reset = button("Начать новую сессию")
	reset.pressed.connect(new_session)
	body.add_child(reset)
	var backup = button("Резервная копия и перенос")
	backup.pressed.connect(backup_screen)
	body.add_child(backup)
	var back = button("Вернуться в игру", Color("eee2d0"))
	back.pressed.connect(menu)
	body.add_child(back)

func save_settings():
	var cfg = ConfigFile.new()
	cfg.set_value("parent", "minutes", limit_minutes)
	cfg.set_value("parent", "mute", mute)
	cfg.save("user://settings.cfg")
	save_progress()

func change_limit(minutes: int):
	limit_minutes = minutes
	save_settings()
	parent_settings()

func toggle_sound():
	mute = not mute
	save_settings()
	parent_settings()

func new_session():
	elapsed = 0
	save_progress()
	menu()

func rest():
	reset_screen("rest")
	header("Пора отдохнуть", false)
	var p = picture(tex("bed"), Vector2(200, 200))
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(p)
	body.add_child(label("Продолжим позже", 34))
	var parent = button("Для родителей", Color("eee2d0"))
	parent.pressed.connect(gate.bind(true))
	body.add_child(parent)
	say("limit")

func save_progress():
	autosave = 0.0
	var err = PROGRESS.save_state({"elapsed":elapsed,"limit":limit_minutes,"mute":mute,"completed":completed,"levels":levels})
	if err != OK:
		push_warning("Could not save local progress: %s" % err)

func skill_level() -> int:
	return clampi(int(levels.get(DATA.ZONES[zone_index]["id"],0)),0,2)

func adaptive_choices(q: Dictionary) -> Array:
	var choices: Array = q["choices"].duplicate()
	choices.erase(q["answer"])
	choices.shuffle()
	var result = [q["answer"]]
	for i in range(mini(1+skill_level(),choices.size())):
		result.append(choices[i])
	result.shuffle()
	return result

func show_quiz_hint(answer: String):
	if quiz_buttons.has(answer):
		for id in quiz_buttons:
			var b = quiz_buttons[id]
			if id == answer:
				bounce(b)
				b.modulate = Color("f2e6a3")
			else:
				b.modulate = Color(1,1,1,0.65)

func sfx(id: String):
	if mute:
		return
	var key = "sfx/" + id
	if not clips.has(key):
		clips[key] = load("res://%s.wav" % key)
	var sound = clips[key] as AudioStream
	if sound != null:
		fx_player.stream = sound
		fx_player.play()

func feedback_duration(minimum: float) -> float:
	if mute or audio.stream == null or not audio.playing:
		return minimum
	return maxf(minimum,audio.stream.get_length()+0.08)

func repeat_voice(id: String):
	if not locked:
		say(id)

func bounce(node: Control):
	if not is_instance_valid(node):
		return
	node.pivot_offset = node.size*0.5
	node.scale = Vector2.ONE
	var t = node.create_tween()
	t.tween_property(node,"scale",Vector2.ONE*1.07,0.15).set_trans(Tween.TRANS_SINE)
	t.tween_property(node,"scale",Vector2.ONE,0.22).set_trans(Tween.TRANS_SINE)

func enter_zone(index: int):
	if limit_minutes > 0 and elapsed >= limit_minutes * 60:
		rest()
		return
	if ACTIVITIES.get_tasks(DATA.ZONES[index]["id"]).is_empty():
		start_zone(index)
		return
	zone_index = index
	activity_index = 0
	activity_count = 0
	activity_used.clear()
	activity_mode = true
	session_errors = 0
	show_activity()

func current_task() -> Dictionary:
	return ACTIVITIES.get_tasks(DATA.ZONES[zone_index]["id"])[activity_index]

func show_activity():
	reset_screen("activity")
	wrong_attempts = 0
	var z = DATA.ZONES[zone_index]
	var task = current_task()
	var h = header(z["title"])
	var repeat = button("↻",Color("eee2d0"),Vector2(84,72))
	repeat.tooltip_text = "Повторить"
	repeat.pressed.connect(repeat_voice.bind(task["voice"]))
	h.add_child(repeat)
	var prompt = label(task["prompt"],32)
	prompt.add_theme_color_override("font_outline_color",Color("fff5e6"))
	prompt.add_theme_constant_override("outline_size",5)
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(prompt)
	var target_row = row(true)
	target_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	activity_target = tile("",tex(task["target"]),Color(1.0,0.97,0.88,0.94),Vector2(230,170))
	activity_target.drop_kind = "activity"
	activity_target.item_dropped.connect(activity_drop)
	target_row.add_child(activity_target)
	activity_target.pressed.connect(func(): bounce(activity_target))
	activity_counter = label("%d / %d" % [activity_count,task["count"]],36)
	target_row.add_child(activity_counter)
	var items = row(true)
	activity_buttons.clear()
	var visible_items: Array = task["items"].duplicate()
	var shown_wrong = 0
	for i in range(visible_items.size()):
		var id = visible_items[i]
		var b = tile("",tex(id),Color(z["color"]),Vector2(145,140))
		b.payload = {"kind":"activity","id":i}
		b.preview_texture = tex(id)
		b.pressed.connect(apply_activity_item.bind(i))
		items.add_child(b)
		activity_buttons.append(b)
		if id != task["answer"]:
			shown_wrong += 1
			if skill_level() == 0 and shown_wrong > 1:
				b.hide()
		if i in activity_used:
			b.disabled = true
			b.modulate.a = 0.0
	var foot = row(true)
	var learn = button("Задания",Color("eee2d0"),Vector2(160,58))
	learn.pressed.connect(start_zone.bind(zone_index))
	foot.add_child(learn)
	foot.add_child(label("● ".repeat(activity_index+1)+"○ ".repeat(ACTIVITIES.get_tasks(z["id"]).size()-activity_index-1),22))
	say(task["voice"])

func activity_drop(payload: Dictionary):
	apply_activity_item(int(payload.get("id",-1)))

func apply_activity_item(i: int):
	if locked or screen != "activity" or i < 0 or i >= activity_buttons.size() or i in activity_used:
		return
	var task = current_task()
	if task["items"][i] != task["answer"]:
		wrong_attempts += 1
		session_errors += 1
		if wrong_attempts >= 2:
			for j in range(activity_buttons.size()):
				if task["items"][j] == task["answer"] and j not in activity_used:
					bounce(activity_buttons[j])
					activity_buttons[j].modulate = Color("f2e6a3")
			say("hint")
		else:
			say("retry")
		return
	activity_used.append(i)
	activity_count += 1
	var b = activity_buttons[i]
	b.disabled = true
	var t = b.create_tween()
	t.tween_property(b,"modulate:a",0.0,0.25)
	activity_counter.text = "%d / %d" % [activity_count,task["count"]]
	bounce(activity_target)
	world.celebrate()
	sfx(task["sound"])
	if activity_count < int(task["count"]):
		return
	locked = true
	say("good")
	var token = generation
	await get_tree().create_timer(feedback_duration(0.7)).timeout
	if generation != token:
		return
	activity_index += 1
	activity_count = 0
	activity_used.clear()
	if activity_index >= ACTIVITIES.get_tasks(DATA.ZONES[zone_index]["id"]).size():
		complete()
	else:
		show_activity()

func drop_piece(data: Dictionary, slot: int):
	var source = int(data.get("id",-1))
	if source < 0 or source >= puzzle_buttons.size() or puzzle_buttons[source].disabled:
		return
	select_piece(source)
	place_piece(slot)

func free_play(index: int):
	if index < 0 or index >= DATA.ZONES.size():
		return
	if limit_minutes > 0 and elapsed >= limit_minutes*60:
		rest()
		return
	zone_index = index
	reset_screen("free")
	world.begin_free(index)
	var h = header(DATA.ZONES[index]["title"])
	var go = button("Задания",GREEN,Vector2(170,64))
	go.pressed.connect(enter_zone.bind(index))
	h.add_child(go)
	var area = Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_STOP
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(area)
	area.gui_input.connect(on_free_input.bind(area))
	var footer_panel = PanelContainer.new()
	footer_panel.add_theme_stylebox_override("panel",style(Color("fff5e6"),22,false))
	body.add_child(footer_panel)
	var footer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation",12)
	footer_panel.add_child(footer)
	free_caption = label("Потрогай предметы!",28)
	free_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(free_caption)
	var restart = button("↻",Color("eee2d0"),Vector2(82,60))
	restart.tooltip_text = "Сначала"
	restart.pressed.connect(free_play.bind(index))
	footer.add_child(restart)
	var speak_button = button("?",Color("eee2d0"),Vector2(82,60))
	speak_button.pressed.connect(say.bind("free_sort" if index in [2,4] else "free_memory" if index==6 else "free_garden" if index==3 else "free_play"))
	footer.add_child(speak_button)
	if index == 5:
		var gallery_button = button("Галерея",GREEN,Vector2(150,60))
		gallery_button.pressed.connect(show_gallery.bind(0))
		footer.add_child(gallery_button)
	if index in [2,4]:
		say("free_sort")
	elif index == 6:
		say("free_memory")
	elif index == 3:
		say("free_garden")
	else:
		say("free_play")

func on_free_input(event: InputEvent, area: Control):
	# A single emulated mouse stream supports touch and desktop input.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var point = area.get_global_transform()*event.position
		var rect = world.get_global_rect()
		if rect.size.x > 0 and rect.size.y > 0:
			var normalized = (point-rect.position)/rect.size
			if event.pressed:
				world.pointer_down(normalized)
			else:
				world.pointer_up(normalized)
		area.accept_event()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		var rect = world.get_global_rect()
		if rect.size.x > 0 and rect.size.y > 0:
			var point = area.get_global_transform()*event.position
			world.pointer_move((point-rect.position)/rect.size)
		area.accept_event()

func on_world_reacted(sound: String, caption: String):
	if screen != "free":
		return
	sfx(sound)
	if is_instance_valid(free_caption):
		free_caption.text = caption
		bounce(free_caption)

func archive_current_art():
	if screen != "paint" or not is_instance_valid(drawing):
		return
	var path = drawing.archive_art()
	if not path.is_empty():
		sfx("success")
		say("art_saved")
	else:
		say("art_full")

func gallery_files() -> Array:
	var paths: Array = []
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("user://gallery")):
		return paths
	for filename in DirAccess.get_files_at("user://gallery"):
		if filename.ends_with(".png"):
			paths.append("user://gallery/"+filename)
	paths.sort()
	paths.reverse()
	return paths

func show_gallery(page: int = 0):
	if limit_minutes > 0 and elapsed >= limit_minutes*60:
		rest()
		return
	reset_screen("gallery")
	var paths = gallery_files()
	var max_page = maxi(0,ceili(float(paths.size())/6.0)-1)
	gallery_page = clampi(page,0,max_page)
	var h = header("Мои рисунки")
	var paint = button("Рисовать",GREEN,Vector2(155,62))
	paint.pressed.connect(start_zone.bind(5))
	h.add_child(paint)
	if paths.is_empty():
		var empty = label("Здесь будут твои рисунки",32)
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.add_child(empty)
	else:
		for y in range(2):
			var line = row(true)
			line.size_flags_vertical = Control.SIZE_EXPAND_FILL
			for x in range(3):
				var i = gallery_page*6+y*3+x
				if i >= paths.size():
					continue
				var img = Image.load_from_file(paths[i])
				if img == null or img.is_empty():
					continue
				img.resize(320,180,Image.INTERPOLATE_BILINEAR)
				var b = tile("",ImageTexture.create_from_image(img),Color("eee2d0"),Vector2(250,160))
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.pressed.connect(view_art.bind(paths[i]))
				line.add_child(b)
	var nav = row(true)
	var prev = button("←",Color("eee2d0"),Vector2(90,60))
	prev.disabled = gallery_page == 0
	prev.pressed.connect(show_gallery.bind(gallery_page-1))
	nav.add_child(prev)
	nav.add_child(label("%d / %d" % [gallery_page+1,max_page+1],26))
	var nxt = button("→",Color("eee2d0"),Vector2(90,60))
	nxt.disabled = gallery_page == max_page
	nxt.pressed.connect(show_gallery.bind(gallery_page+1))
	nav.add_child(nxt)

func view_art(path: String):
	if not gallery_files().has(path):
		return
	var img = Image.load_from_file(path)
	if img == null or img.is_empty():
		return
	reset_screen("art_view")
	var h = header("Твой рисунок")
	var back = button("Галерея",GREEN,Vector2(150,62))
	back.pressed.connect(show_gallery.bind(gallery_page))
	h.add_child(back)
	var art = picture(ImageTexture.create_from_image(img),Vector2(320,200))
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(art)

func save_backup(path: String) -> Error:
	if screen == "paint" and is_instance_valid(drawing):
		drawing.save_art()
	save_progress()
	return BACKUP.backup(path)

func restore_backup(path: String) -> Error:
	var result = BACKUP.restore(path)
	var err: Error = result["error"]
	if err != OK:
		return err
	var state: Dictionary = result["state"]
	elapsed = state["elapsed"]
	limit_minutes = state["limit"]
	mute = state["mute"]
	completed = state["completed"]
	levels = state["levels"]
	save_settings()
	return OK

func backup_screen():
	reset_screen("backup")
	header("Резервная копия", false)
	body.add_child(label("Сохраните прогресс и рисунки в ZIP-файле",30))
	var make = button("Сохранить копию",GREEN,Vector2(200,70))
	make.pressed.connect(choose_backup_file.bind(true))
	body.add_child(make)
	var load_button = button("Восстановить из ZIP",Color("eee2d0"),Vector2(200,70))
	load_button.pressed.connect(choose_backup_file.bind(false))
	body.add_child(load_button)
	backup_caption = label("Копия хранится локально. Интернет не нужен.",23)
	backup_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(backup_caption)
	var back = button("Назад",Color("eee2d0"))
	back.pressed.connect(parent_settings)
	body.add_child(back)

func choose_backup_file(saving: bool):
	if screen != "backup":
		return
	var dialog = FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if saving else FileDialog.FILE_MODE_OPEN_FILE
	dialog.title = "Сохранить копию" if saving else "Выбрать резервную копию"
	dialog.filters = PackedStringArray(["*.zip ; ZIP ; application/zip"])
	if saving:
		dialog.current_file = "LittleWorld-backup.zip"
	add_child(dialog)
	dialog.file_selected.connect(func(path):
		if screen == "backup":
			if saving:
				backup_to_selected(path)
			else:
				confirm_restore(path)
		dialog.queue_free()
	)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered_ratio(0.85)

func backup_to_selected(path: String):
	var local = "user://LittleWorld-backup.zip"
	var err = save_backup(local)
	if err == OK:
		var out = FileAccess.open(path,FileAccess.WRITE)
		if out == null:
			err = FileAccess.get_open_error()
		else:
			out.store_buffer(FileAccess.get_file_as_bytes(local))
			out.flush()
			err = out.get_error()
			out.close()
	if is_instance_valid(backup_caption):
		backup_caption.text = "Копия сохранена." if err == OK else "Не удалось записать выбранный файл. Локальная копия остаётся в приложении."

func confirm_restore(path: String):
	var dialog = ConfirmationDialog.new()
	dialog.title = "Восстановить прогресс?"
	dialog.dialog_text = "Прогресс и настройки будут взяты из копии. Существующие рисунки не удаляются."
	add_child(dialog)
	dialog.confirmed.connect(func():
		if screen == "backup":
			var err = restore_backup(path)
			backup_caption.text = "Копия восстановлена." if err == OK else "Не удалось прочитать копию. Проверьте ZIP-файл."
		dialog.queue_free()
	)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()
