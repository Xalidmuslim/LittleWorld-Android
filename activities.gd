extends RefCounted
# Each task has a destination, one or more actions, and a local voice cue.
const TASKS = {
	"home": [
		{"prompt":"Положи игрушки в коробку", "voice":"act_home0", "target":"basket", "items":["toy","cup","toy"], "answer":"toy", "count":2, "sound":"wood"},
		{"prompt":"Помой чашку в раковине", "voice":"act_home1", "target":"sink", "items":["toy","cup","apple"], "answer":"cup", "count":1, "sound":"water"},
		{"prompt":"Включи лампу", "voice":"act_home2", "target":"lamp", "items":["lamp","bed","cup"], "answer":"lamp", "count":1, "sound":"click"}
	],
	"farm": [
		{"prompt":"Угости корову сеном", "voice":"act_farm0", "target":"cow", "items":["hay","carrot","hay"], "answer":"hay", "count":2, "sound":"cow"},
		{"prompt":"Дай собачке воды", "voice":"act_farm1", "target":"dog", "items":["water","toy","apple"], "answer":"water", "count":1, "sound":"dog"},
		{"prompt":"Погладь котика", "voice":"act_farm2", "target":"cat", "items":["hand","carrot"], "answer":"hand", "count":1, "sound":"cat"}
	],
	"shapes": [
		{"prompt":"Положи круг в круглое окошко", "voice":"act_shapes0", "target":"slot_circle", "items":["red_circle","blue_square","green_triangle"], "answer":"red_circle", "count":1, "sound":"wood"},
		{"prompt":"Положи квадрат в квадратное окошко", "voice":"act_shapes1", "target":"slot_square", "items":["yellow_star","blue_square","red_circle"], "answer":"blue_square", "count":1, "sound":"wood"},
		{"prompt":"Положи треугольник в треугольное окошко", "voice":"act_shapes2", "target":"slot_triangle", "items":["green_triangle","yellow_star","blue_square"], "answer":"green_triangle", "count":1, "sound":"wood"}
	],
	"garden": [
		{"prompt":"Собери два яблока в корзинку", "voice":"act_garden0", "target":"basket", "items":["apple","pear","apple"], "answer":"apple", "count":2, "sound":"fruit"},
		{"prompt":"Собери три груши", "voice":"act_garden1", "target":"basket", "items":["pear","pear","orange","pear"], "answer":"pear", "count":3, "sound":"fruit"},
		{"prompt":"Полей дерево водичкой", "voice":"act_garden2", "target":"tree", "items":["water","apple","toy"], "answer":"water", "count":1, "sound":"water"}
	],
	"pet": [
		{"prompt":"Угости зайку морковкой", "voice":"act_pet0", "target":"rabbit", "items":["soap","carrot","toy"], "answer":"carrot", "count":1, "sound":"fruit"},
		{"prompt":"Вымой зайку мылом", "voice":"act_pet1", "target":"rabbit", "items":["soap","water","bed"], "answer":"soap", "count":1, "sound":"water"},
		{"prompt":"Уложи зайку спать", "voice":"act_pet2", "target":"bed", "items":["rabbit","cup","toy"], "answer":"rabbit", "count":1, "sound":"sleep"}
	]
}
static func get_tasks(id: String) -> Array:
	return TASKS.get(id, [])
