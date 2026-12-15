extends Control
const DATA = preload("res://game_data.gd")
const DRAWING = preload("res://drawing.gd")
const BG = Color("faf4e9")
const INK = Color("4d5650")
const GREEN = Color("dce9d5")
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

func _ready():
	audio = AudioStreamPlayer.new()
	add_child(audio)
	var cfg = ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		limit_minutes = int(cfg.get_value("parent", "minutes", 15))
		mute = bool(cfg.get_value("parent", "mute", false))
	menu()

func _process(delta):
	if screen in ["menu", "quiz", "memory", "puzzle", "paint", "done"]:
		elapsed += delta
		if limit_minutes > 0 and elapsed >= limit_minutes * 60:
			rest()

func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		if screen != "rest" and screen != "menu":
			menu()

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
	return load("res://assets/%s.svg" % id) as Texture2D

func say(id: String):
	audio.stop()
	if not mute:
		var stream = load("res://voice/%s.wav" % id) as AudioStream
		if stream != null:
			audio.stream = stream
			audio.play()

func reset_screen(next: String):
	generation += 1
	locked = false
	screen = next
	audio.stop()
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
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	add_child(body)
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.offset_left = 30
	body.offset_right = -30
	body.offset_top = 20
	body.offset_bottom = -20

func label(text: String, font_size = 30) -> Label:
	var l = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", INK)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func button(text: String, color: Color = GREEN, min_size = Vector2(110, 64)) -> Button:
	var b = Button.new()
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
	var r = row()
	if show_back:
		var back = button("← Домой", Color("eee2d0"), Vector2(160, 62))
		back.pressed.connect(menu)
		r.add_child(back)
	var l = label(title, 36)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	return r

func menu():
	if limit_minutes > 0 and elapsed >= limit_minutes * 60:
		rest()
		return
	reset_screen("menu")
	var r = header("Маленький мир", false)
	var parent = button("Родителям", Color("eee2d0"), Vector2(170, 58))
	r.add_child(parent)
	parent.pressed.connect(gate.bind(false))
	body.add_child(label("Куда отправимся сегодня?", 25))
	for y in range(2):
		var cards = row()
		cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
		for x in range(4):
			var i = y * 4 + x
			var z = DATA.ZONES[i]
			var b = tile(z["title"], tex(z["icon"]), Color(z["color"]), Vector2(180, 160))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cards.add_child(b)
			b.pressed.connect(start_zone.bind(i))
	say("welcome")

func start_zone(index: int):
	zone_index = index
	question_index = 0
	match DATA.ZONES[index]["id"]:
		"memory": start_memory()
		"puzzle": start_puzzle()
		"paint": start_paint()
		_: quiz()

func quiz():
	reset_screen("quiz")
	var z = DATA.ZONES[zone_index]
	var q = z["questions"][question_index]
	var r = header(z["title"])
	var repeat = button("Повторить", Color("eee2d0"), Vector2(170, 62))
	repeat.pressed.connect(say.bind(q["voice"]))
	r.add_child(repeat)
	body.add_child(label(q["prompt"], 34))
	if z["id"] == "pet":
		body.add_child(picture(tex("rabbit"), Vector2(120, 124)))
	var cards = row(true)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var choices: Array = q["choices"].duplicate()
	choices.shuffle()
	for id in choices:
		var b = tile("", tex(id), Color(z["color"]), Vector2(200, 180))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards.add_child(b)
		b.pressed.connect(check_answer.bind(id, b))
	body.add_child(label("● ".repeat(question_index + 1) + "○ ".repeat(z["questions"].size() - question_index - 1), 25))
	say(q["voice"])

func check_answer(id: String, b: Button):
	if locked:
		return
	var q = DATA.ZONES[zone_index]["questions"][question_index]
	if id != q["answer"]:
		say("retry")
		return
	locked = true
	b.modulate = Color("b9e8af")
	say("good")
	var token = generation
	await get_tree().create_timer(1.7).timeout
	if generation != token:
		return
	question_index += 1
	if question_index >= DATA.ZONES[zone_index]["questions"].size():
		complete()
	else:
		quiz()

func complete():
	reset_screen("done")
	header("У тебя получилось!")
	var star = picture(tex("yellow_star"), Vector2(210, 220))
	star.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(star)
	body.add_child(label("Молодец!", 40))
	var r = row(true)
	var again = button("Ещё раз", GREEN, Vector2(230, 80))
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
	memory_values = ["apple", "rabbit", "orange", "apple", "rabbit", "orange"]
	memory_values.shuffle()
	memory_buttons.clear()
	memory_open.clear()
	memory_found.clear()
	for y in range(2):
		var r = row(true)
		r.size_flags_vertical = Control.SIZE_EXPAND_FILL
		for x in range(3):
			var i = y * 3 + x
			var b = tile("", tex("cards"), Color("dceee6"), Vector2(160, 140))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.add_child(b)
			memory_buttons.append(b)
			b.pressed.connect(flip.bind(i))
	say("memory")

func set_tile(b: Button, texture: Texture2D):
	var image = b.get_child(0).get_child(0) as TextureRect
	image.texture = texture

func flip(i: int):
	if locked or i in memory_open or i in memory_found:
		return
	memory_open.append(i)
	set_tile(memory_buttons[i], tex(memory_values[i]))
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
		await get_tree().create_timer(0.9).timeout
		if generation != token:
			return
		if memory_found.size() == 6:
			complete()
			return
	else:
		await get_tree().create_timer(1.15).timeout
		if generation != token:
			return
		set_tile(memory_buttons[a], tex("cards"))
		set_tile(memory_buttons[b], tex("cards"))
	memory_open.clear()
	locked = false

func piece(id: int) -> AtlasTexture:
	var a = AtlasTexture.new()
	a.atlas = puzzle_texture
	a.region = Rect2((id % 2) * 128, int(id / 2) * 128, 128, 128)
	return a

func start_puzzle():
	reset_screen("puzzle")
	header("Собери картинку")
	body.add_child(label("Выбери кусочек, потом его место", 28))
	puzzle_texture = tex(["house", "rabbit", "apple"].pick_random())
	puzzle_order = [0, 1, 2, 3]
	puzzle_order.shuffle()
	puzzle_buttons.clear()
	puzzle_board.clear()
	puzzle_selected = -1
	puzzle_count = 0
	var r = row(true)
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sample = picture(puzzle_texture, Vector2(220, 220))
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
	for i in range(4):
		var b = tile("", piece(puzzle_order[i]), Color("e4dfef"), Vector2(155, 155))
		pieces.add_child(b)
		puzzle_buttons.append(b)
		b.pressed.connect(select_piece.bind(i))
		var slot = tile("", piece(i), Color("f0e5d7"), Vector2(155, 155))
		(slot.get_child(0) as Control).modulate.a = 0.2
		board.add_child(slot)
		puzzle_board.append(slot)
		slot.pressed.connect(place_piece.bind(i))
	say("puzzle")

func select_piece(i: int):
	if locked:
		return
	if puzzle_selected >= 0:
		puzzle_buttons[puzzle_selected].modulate = Color.WHITE
	puzzle_selected = i
	puzzle_buttons[i].modulate = Color("a9bfe8")

func place_piece(i: int):
	if locked or puzzle_selected < 0:
		return
	if puzzle_order[puzzle_selected] != i:
		say("retry")
		return
	(puzzle_board[i].get_child(0) as Control).modulate.a = 1.0
	puzzle_board[i].disabled = true
	puzzle_buttons[puzzle_selected].disabled = true
	puzzle_buttons[puzzle_selected].modulate.a = 0.0
	puzzle_selected = -1
	puzzle_count += 1
	if puzzle_count == 4:
		complete()
	else:
		say("good")

func start_paint():
	reset_screen("paint")
	header("Рисование")
	drawing = DRAWING.new()
	drawing.custom_minimum_size = Vector2(400, 290)
	drawing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(drawing)
	var r = row(true)
	for hex in ["d9898c", "e8b764", "88b383", "7faed1", "ae9bd4", "665957"]:
		var b = button("", Color(hex), Vector2(88, 75))
		b.pressed.connect(set_ink.bind(Color(hex)))
		r.add_child(b)
	var clear = button("Очистить", Color("eee2d0"), Vector2(170, 75))
	clear.pressed.connect(Callable(drawing, "clear_art"))
	r.add_child(clear)
	say("paint")

func set_ink(color: Color):
	drawing.ink = color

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
	var back = button("Вернуться в игру", Color("eee2d0"))
	back.pressed.connect(menu)
	body.add_child(back)

func save_settings():
	var cfg = ConfigFile.new()
	cfg.set_value("parent", "minutes", limit_minutes)
	cfg.set_value("parent", "mute", mute)
	cfg.save("user://settings.cfg")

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
