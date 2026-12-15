extends Button
# Shared GUI drag/drop plus the usual Button pressed fallback for toddlers.
signal item_dropped(payload: Dictionary)
var payload: Dictionary = {}
var drop_kind = ""
var preview_texture: Texture2D

func _get_drag_data(_position: Vector2):
	if disabled or payload.is_empty():
		return null
	var preview = TextureRect.new()
	preview.texture = preview_texture
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.size = Vector2(108, 108)
	preview.position = Vector2(-54, -54)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder = Control.new()
	holder.add_child(preview)
	set_drag_preview(holder)
	return payload.duplicate()

func _can_drop_data(_position: Vector2, data) -> bool:
	return not disabled and not drop_kind.is_empty() and data is Dictionary and data.get("kind", "") == drop_kind and data.has("id")

func _drop_data(_position: Vector2, data):
	if _can_drop_data(_position, data):
		item_dropped.emit(data)
