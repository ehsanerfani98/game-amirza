extends Control
class_name LetterWheel

signal word_changed(current_word: String)
signal word_submitted(final_word: String)

const NODE_RADIUS := 42.0
const WHEEL_RADIUS := 132.0

var letters: Array[String] = []
var node_positions: Array[Vector2] = []
var selected_indices: Array[int] = []
var is_dragging: bool = false
var pointer_pos: Vector2 = Vector2.ZERO

var _tray_tex: Texture2D
var _font: Font
var _tile_nodes: Array[Control] = []
var _tile_labels: Array[Label] = []
var _tile_styles: Array[StyleBoxFlat] = []


func _ready() -> void:
	_tray_tex = load("res://assets/art/tray_copper.png")
	_font = load("res://assets/fonts/NotoSansArabic-Bold.ttf")
	custom_minimum_size = Vector2(400, 400)
	mouse_filter = Control.MOUSE_FILTER_STOP


func setup_letters(new_letters: Array) -> void:
	letters.clear()
	for l in new_letters:
		letters.append(str(l))
	selected_indices.clear()
	is_dragging = false
	_rebuild_tiles()
	queue_redraw()


func shuffle_letters() -> void:
	if letters.size() <= 1 or is_dragging:
		return
	letters.shuffle()
	AudioManager.play("shuffle")
	var center := size * 0.5
	var count := letters.size()
	for i in range(count):
		var angle := -PI * 0.5 + (TAU * float(i) / float(count))
		var target_pos := center + Vector2(cos(angle), sin(angle)) * WHEEL_RADIUS
		node_positions[i] = target_pos
		_tile_labels[i].text = letters[i]
		var tw := create_tween()
		tw.tween_property(
			_tile_nodes[i],
			"position",
			target_pos - Vector2(NODE_RADIUS, NODE_RADIUS),
			0.22
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	queue_redraw()


func _rebuild_tiles() -> void:
	for n in _tile_nodes:
		n.queue_free()
	_tile_nodes.clear()
	_tile_labels.clear()
	_tile_styles.clear()
	node_positions.clear()

	var center := size * 0.5
	if center == Vector2.ZERO:
		center = custom_minimum_size * 0.5
	var count := letters.size()
	for i in range(count):
		var angle := -PI * 0.5 + (TAU * float(i) / float(count))
		var pos := center + Vector2(cos(angle), sin(angle)) * WHEEL_RADIUS
		node_positions.append(pos)

		var tile := PanelContainer.new()
		tile.size = Vector2(NODE_RADIUS * 2.0, NODE_RADIUS * 2.0)
		tile.position = pos - Vector2(NODE_RADIUS, NODE_RADIUS)
		tile.pivot_offset = Vector2(NODE_RADIUS, NODE_RADIUS)
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.99, 0.96, 0.88, 1.0)
		sb.border_color = Color(0.76, 0.53, 0.24, 1.0)
		sb.set_border_width_all(4)
		sb.set_corner_radius_all(int(NODE_RADIUS))
		sb.shadow_color = Color(0, 0, 0, 0.28)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 3)
		tile.add_theme_stylebox_override("panel", sb)

		var lbl := Label.new()
		lbl.text = letters[i]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", _font)
		lbl.add_theme_font_size_override("font_size", 40)
		lbl.add_theme_color_override("font_color", Color(0.16, 0.22, 0.29, 1.0))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(lbl)

		add_child(tile)
		_tile_nodes.append(tile)
		_tile_labels.append(lbl)
		_tile_styles.append(sb)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and not letters.is_empty():
		var center := size * 0.5
		var count := letters.size()
		for i in range(min(count, _tile_nodes.size())):
			var angle := -PI * 0.5 + (TAU * float(i) / float(count))
			var pos := center + Vector2(cos(angle), sin(angle)) * WHEEL_RADIUS
			node_positions[i] = pos
			_tile_nodes[i].position = pos - Vector2(NODE_RADIUS, NODE_RADIUS)
		queue_redraw()


func _draw() -> void:
	# Draw copper tray centered
	if _tray_tex:
		var tray_size := minf(size.x, size.y)
		var rect := Rect2((size - Vector2(tray_size, tray_size)) * 0.5, Vector2(tray_size, tray_size))
		draw_texture_rect(_tray_tex, rect, false)

	# Draw connecting turquoise-gold swipe line
	if selected_indices.size() > 0:
		var pts := PackedVector2Array()
		for idx in selected_indices:
			if idx < node_positions.size():
				pts.append(node_positions[idx])
		if is_dragging:
			pts.append(pointer_pos)
		if pts.size() >= 2:
			draw_polyline(pts, Color(0.08, 0.65, 0.67, 0.92), 14.0, true)
			draw_polyline(pts, Color(0.98, 0.85, 0.45, 0.90), 5.0, true)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var hit := _hit_test(event.position)
			if hit != -1:
				is_dragging = true
				pointer_pos = event.position
				selected_indices = [hit]
				_update_tile_visuals()
				AudioManager.play("select", 1.0)
				word_changed.emit(_build_word())
				queue_redraw()
		else:
			if is_dragging:
				_finish_drag()
	elif event is InputEventMouseMotion and is_dragging:
		pointer_pos = event.position
		var hit := _hit_test(event.position)
		if hit != -1:
			# Backtrack to previous letter
			if selected_indices.size() >= 2 and selected_indices[selected_indices.size() - 2] == hit:
				selected_indices.pop_back()
				_update_tile_visuals()
				AudioManager.play("select", 0.9 + selected_indices.size() * 0.06)
				word_changed.emit(_build_word())
			elif not selected_indices.has(hit):
				selected_indices.append(hit)
				_update_tile_visuals()
				AudioManager.play("select", 1.0 + selected_indices.size() * 0.08)
				word_changed.emit(_build_word())
		queue_redraw()


func _input(event: InputEvent) -> void:
	if is_dragging and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_finish_drag()


func _finish_drag() -> void:
	is_dragging = false
	var final_word := _build_word()
	selected_indices.clear()
	_update_tile_visuals()
	queue_redraw()
	if final_word.length() > 0:
		word_submitted.emit(final_word)


func _hit_test(pos: Vector2) -> int:
	for i in range(node_positions.size()):
		if pos.distance_to(node_positions[i]) <= NODE_RADIUS + 8.0:
			return i
	return -1


func _build_word() -> String:
	var w := ""
	for idx in selected_indices:
		w += letters[idx]
	return w


func _update_tile_visuals() -> void:
	for i in range(_tile_nodes.size()):
		var is_sel := selected_indices.has(i)
		var sb := _tile_styles[i]
		var lbl := _tile_labels[i]
		var tile := _tile_nodes[i]
		if is_sel:
			sb.bg_color = Color(0.08, 0.56, 0.59, 1.0)
			sb.border_color = Color(0.99, 0.83, 0.36, 1.0)
			lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90, 1.0))
			tile.scale = Vector2(1.12, 1.12)
		else:
			sb.bg_color = Color(0.99, 0.96, 0.88, 1.0)
			sb.border_color = Color(0.76, 0.53, 0.24, 1.0)
			lbl.add_theme_color_override("font_color", Color(0.16, 0.22, 0.29, 1.0))
			tile.scale = Vector2(1.0, 1.0)
