extends Control

var _font_bold: Font
var _font_reg: Font

var _level_data: Dictionary = {}
var _target_words: Array[String] = []
var _extra_words_pool: Array[String] = []
var _found_targets: Array[String] = []
var _found_extras: Array[String] = []

# Maps word -> Array of {panel: PanelContainer, label: Label, style: StyleBoxFlat, char: String, revealed: bool}
var _word_cells: Dictionary = {}
var _target_hint_mode: bool = false

var _coins_label: Label
var _stage_label: Label
var _extra_badge_label: Label
var _preview_panel: PanelContainer
var _preview_label: Label
var _toast_label: Label
var _board_container: VBoxContainer
var _wheel: LetterWheel
var _victory_modal: PanelContainer
var _victory_title: Label
var _victory_reward_lbl: Label
var _extra_modal: PanelContainer
var _extra_list_label: Label
var _target_hint_banner: PanelContainer


func _ready() -> void:
	_font_bold = load("res://assets/fonts/NotoSansArabic-Bold.ttf")
	_font_reg = load("res://assets/fonts/NotoSansArabic-Regular.ttf")
	_build_ui()
	_start_level(GameData.current_level_index)


func _build_ui() -> void:
	# Background
	var bg := TextureRect.new()
	bg.texture = load("res://assets/art/bg_teahouse.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.09, 0.13, 0.34)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	# Main vertical layout
	var root_vb := VBoxContainer.new()
	root_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vb.offset_left = 20
	root_vb.offset_right = -20
	root_vb.offset_top = 34
	root_vb.offset_bottom = -24
	root_vb.add_theme_constant_override("separation", 14)
	add_child(root_vb)

	# --- TOP HUD ---
	var hud := HBoxContainer.new()
	hud.add_theme_constant_override("separation", 10)
	root_vb.add_child(hud)

	var back_btn := _make_small_btn("منو", Color(0.14, 0.24, 0.33, 0.92))
	back_btn.pressed.connect(func():
		AudioManager.play("select")
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	hud.add_child(back_btn)

	# Stage Title Pill
	var stage_pill := _make_pill(Color(0.08, 0.19, 0.27, 0.88), Color(0.93, 0.76, 0.32, 1.0), 22)
	stage_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.add_child(stage_pill)
	_stage_label = Label.new()
	_stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_label.add_theme_font_override("font", _font_bold)
	_stage_label.add_theme_font_size_override("font_size", 22)
	_stage_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.78))
	stage_pill.add_child(_stage_label)

	# Coin Pill
	var coin_pill := _make_pill(Color(0.08, 0.19, 0.27, 0.88), Color(0.93, 0.76, 0.32, 1.0), 22)
	hud.add_child(coin_pill)
	var coin_hb := HBoxContainer.new()
	coin_hb.add_theme_constant_override("separation", 6)
	coin_pill.add_child(coin_hb)

	var coin_ic := TextureRect.new()
	coin_ic.texture = load("res://assets/art/icon_coin.png")
	coin_ic.custom_minimum_size = Vector2(34, 34)
	coin_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_hb.add_child(coin_ic)

	_coins_label = Label.new()
	_coins_label.add_theme_font_override("font", _font_bold)
	_coins_label.add_theme_font_size_override("font_size", 24)
	_coins_label.add_theme_color_override("font_color", Color(1.0, 0.91, 0.56))
	coin_hb.add_child(_coins_label)

	# Targeted hint mode banner (hidden by default)
	_target_hint_banner = _make_pill(Color(0.08, 0.52, 0.56, 0.95), Color(1.0, 0.86, 0.40, 1.0), 16)
	_target_hint_banner.visible = false
	root_vb.add_child(_target_hint_banner)
	var th_lbl := Label.new()
	th_lbl.text = "حالت راهنمای هدفمند: روی هر خانه خالی بزنید تا حرف آن باز شود"
	th_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	th_lbl.add_theme_font_override("font", _font_bold)
	th_lbl.add_theme_font_size_override("font_size", 18)
	th_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90))
	_target_hint_banner.add_child(th_lbl)

	# --- WORD BOARD AREA ---
	var board_scroll := ScrollContainer.new()
	board_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(board_scroll)

	_board_container = VBoxContainer.new()
	_board_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_container.alignment = BoxContainer.ALIGNMENT_CENTER
	_board_container.add_theme_constant_override("separation", 12)
	board_scroll.add_child(_board_container)

	# --- LIVE PREVIEW & TOAST AREA ---
	var feedback_box := VBoxContainer.new()
	feedback_box.alignment = BoxContainer.ALIGNMENT_CENTER
	feedback_box.custom_minimum_size = Vector2(0, 74)
	root_vb.add_child(feedback_box)

	_preview_panel = _make_pill(Color(0.06, 0.45, 0.49, 0.95), Color(0.98, 0.83, 0.36, 1.0), 24)
	_preview_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_preview_panel.visible = false
	feedback_box.add_child(_preview_panel)

	_preview_label = Label.new()
	_preview_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_label.add_theme_font_override("font", _font_bold)
	_preview_label.add_theme_font_size_override("font_size", 32)
	_preview_label.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90))
	_preview_panel.add_child(_preview_label)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_override("font", _font_bold)
	_toast_label.add_theme_font_size_override("font_size", 22)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.60))
	_toast_label.text = ""
	feedback_box.add_child(_toast_label)

	# --- BOTTOM CONTROLS + COPPER TRAY WHEEL ---
	var bottom_hb := HBoxContainer.new()
	bottom_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_hb.add_theme_constant_override("separation", 10)
	root_vb.add_child(bottom_hb)

	# Left column: Sugar Bowl (Extra Words) + Shuffle
	var left_col := VBoxContainer.new()
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	left_col.add_theme_constant_override("separation", 22)
	bottom_hb.add_child(left_col)

	var sugar_btn := _make_icon_action("قندان", "res://assets/art/icon_sugarbowl.png", "")
	sugar_btn.pressed.connect(_open_extra_modal)
	left_col.add_child(sugar_btn)
	_extra_badge_label = sugar_btn.get_meta("sub_label")

	var shuffle_btn := _make_icon_action("بر زدن", "res://assets/art/icon_shuffle.png", "")
	shuffle_btn.pressed.connect(func(): _wheel.shuffle_letters())
	left_col.add_child(shuffle_btn)

	# Center: Letter Wheel
	_wheel = LetterWheel.new()
	_wheel.custom_minimum_size = Vector2(410, 410)
	_wheel.word_changed.connect(_on_word_changed)
	_wheel.word_submitted.connect(_on_word_submitted)
	bottom_hb.add_child(_wheel)

	# Right column: Random Hint + Target Hint
	var right_col := VBoxContainer.new()
	right_col.alignment = BoxContainer.ALIGNMENT_CENTER
	right_col.add_theme_constant_override("separation", 22)
	bottom_hb.add_child(right_col)

	var hint_btn := _make_icon_action(
		"راهنما",
		"res://assets/art/icon_hint.png",
		GameData.to_persian_num(GameData.HINT_RANDOM_COST)
	)
	hint_btn.pressed.connect(_on_random_hint_pressed)
	right_col.add_child(hint_btn)

	var target_btn := _make_icon_action(
		"هدفمند",
		"res://assets/art/icon_target_hint.png",
		GameData.to_persian_num(GameData.HINT_TARGET_COST)
	)
	target_btn.pressed.connect(_on_target_hint_pressed)
	right_col.add_child(target_btn)

	_build_victory_modal()
	_build_extra_modal()


func _start_level(idx: int) -> void:
	_level_data = GameData.get_level(idx)
	if _level_data.is_empty():
		return
	_target_words.clear()
	for w in _level_data.get("target_words", []):
		_target_words.append(str(w))
	_extra_words_pool.clear()
	for w in _level_data.get("extra_words", []):
		_extra_words_pool.append(str(w))

	_found_targets.clear()
	_found_extras.clear()
	_target_hint_mode = false
	_target_hint_banner.visible = false
	_victory_modal.visible = false
	_extra_modal.visible = false
	_preview_panel.visible = false
	_toast_label.text = ""

	_stage_label.text = str(_level_data.get("title", "مرحله"))
	_refresh_hud()
	_build_word_board()
	_wheel.setup_letters(_level_data.get("letters", []))


func _build_word_board() -> void:
	for c in _board_container.get_children():
		c.queue_free()
	_word_cells.clear()

	# Arrange target words into clean centered rows (2 words per row when short, else 1)
	var rows_grid := FlowContainer.new()
	rows_grid.alignment = FlowContainer.ALIGNMENT_CENTER
	rows_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows_grid.add_theme_constant_override("h_separation", 24)
	rows_grid.add_theme_constant_override("v_separation", 14)
	_board_container.add_child(rows_grid)

	var tile_size := 58 if _target_words.size() <= 5 else 50

	for word in _target_words:
		var word_row := HBoxContainer.new()
		word_row.layout_direction = Control.LAYOUT_DIRECTION_LTR
		word_row.alignment = BoxContainer.ALIGNMENT_CENTER
		word_row.add_theme_constant_override("separation", 6)
		rows_grid.add_child(word_row)

		var cells_arr: Array = []
		cells_arr.resize(word.length())

		# Place index 0 on the RIGHT and last index on the LEFT for crisp Persian RTL reading
		for pos_idx in range(word.length() - 1, -1, -1):
			var ch := word[pos_idx]
			var cell_btn := Button.new()
			cell_btn.custom_minimum_size = Vector2(tile_size, tile_size)
			cell_btn.text = ""
			cell_btn.add_theme_font_override("font", _font_bold)
			cell_btn.add_theme_font_size_override("font_size", 28 if tile_size >= 56 else 24)
			cell_btn.add_theme_color_override("font_color", Color(0.12, 0.18, 0.24))

			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.95, 0.91, 0.80, 0.28)
			sb.border_color = Color(0.94, 0.78, 0.36, 0.85)
			sb.set_border_width_all(3)
			sb.set_corner_radius_all(12)
			cell_btn.add_theme_stylebox_override("normal", sb)
			cell_btn.add_theme_stylebox_override("hover", sb)
			cell_btn.add_theme_stylebox_override("pressed", sb)
			cell_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

			var cell_info := {
				"button": cell_btn,
				"style": sb,
				"char": ch,
				"revealed": false,
				"word": word,
			}
			cell_btn.pressed.connect(_on_cell_clicked.bind(cell_info))
			word_row.add_child(cell_btn)
			cells_arr[pos_idx] = cell_info

		_word_cells[word] = cells_arr


func _on_word_changed(current_word: String) -> void:
	if current_word.is_empty():
		_preview_panel.visible = false
	else:
		_preview_panel.visible = true
		_preview_label.text = current_word


func _on_word_submitted(final_word: String) -> void:
	_preview_panel.visible = false
	if final_word.length() < 2:
		return

	if _target_words.has(final_word):
		if _found_targets.has(final_word):
			_show_toast("این کلمه قبلاً پیدا شده است!")
			AudioManager.play("wrong", 1.15)
			return
		_found_targets.append(final_word)
		_reveal_full_word(final_word)
		AudioManager.play("correct")
		_show_toast("آفرین! «%s»" % final_word)
		_check_level_complete()
	elif _extra_words_pool.has(final_word):
		if _found_extras.has(final_word):
			_show_toast("این کلمه اضافی قبلاً در قندان ثبت شده!")
			AudioManager.play("wrong", 1.15)
			return
		_found_extras.append(final_word)
		var got_bonus := GameData.add_extra_word()
		AudioManager.play("extra_word")
		_refresh_hud()
		if got_bonus:
			_show_toast("قندان پر شد! +%s سکه جایزه!" % GameData.to_persian_num(GameData.EXTRA_WORDS_REWARD))
		else:
			_show_toast("کلمه اضافی در قندان ثبت شد: «%s»" % final_word)
	else:
		AudioManager.play("wrong")
		_show_toast("کلمه «%s» در این مرحله نیست" % final_word)


func _reveal_full_word(word: String) -> void:
	var cells: Array = _word_cells.get(word, [])
	for i in range(cells.size()):
		var c: Dictionary = cells[i]
		_reveal_single_cell(c, true)


func _reveal_single_cell(c: Dictionary, is_word_complete: bool = false) -> void:
	c["revealed"] = true
	var btn: Button = c["button"]
	var sb: StyleBoxFlat = c["style"]
	btn.text = c["char"]
	if is_word_complete:
		sb.bg_color = Color(0.08, 0.56, 0.58, 0.96)
		sb.border_color = Color(0.99, 0.84, 0.36, 1.0)
		btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90))
	else:
		sb.bg_color = Color(0.99, 0.95, 0.82, 0.96)
		sb.border_color = Color(0.94, 0.72, 0.24, 1.0)
		btn.add_theme_color_override("font_color", Color(0.16, 0.22, 0.28))

	btn.pivot_offset = btn.size * 0.5
	var tw := create_tween()
	tw.tween_property(btn, "scale", Vector2(1.18, 1.18), 0.11)
	tw.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.14)


func _on_random_hint_pressed() -> void:
	var unrevealed: Array = []
	for word in _target_words:
		if _found_targets.has(word):
			continue
		for c in _word_cells[word]:
			if not c["revealed"]:
				unrevealed.append(c)
	if unrevealed.is_empty():
		return
	if not GameData.spend_coins(GameData.HINT_RANDOM_COST):
		AudioManager.play("wrong")
		_show_toast("سکه کافی نیست! (نیاز به %s سکه)" % GameData.to_persian_num(GameData.HINT_RANDOM_COST))
		return

	var chosen: Dictionary = unrevealed[randi() % unrevealed.size()]
	_reveal_single_cell(chosen, false)
	AudioManager.play("hint")
	_refresh_hud()
	_check_word_auto_complete(chosen["word"])


func _on_target_hint_pressed() -> void:
	if _target_hint_mode:
		_target_hint_mode = false
		_target_hint_banner.visible = false
		return
	if GameData.coins < GameData.HINT_TARGET_COST:
		AudioManager.play("wrong")
		_show_toast("سکه کافی نیست! (نیاز به %s سکه)" % GameData.to_persian_num(GameData.HINT_TARGET_COST))
		return
	_target_hint_mode = true
	_target_hint_banner.visible = true
	AudioManager.play("select")


func _on_cell_clicked(c: Dictionary) -> void:
	if not _target_hint_mode or c["revealed"]:
		return
	if not GameData.spend_coins(GameData.HINT_TARGET_COST):
		_target_hint_mode = false
		_target_hint_banner.visible = false
		return
	_target_hint_mode = false
	_target_hint_banner.visible = false
	_reveal_single_cell(c, false)
	AudioManager.play("hint")
	_refresh_hud()
	_check_word_auto_complete(c["word"])


func _check_word_auto_complete(word: String) -> void:
	if _found_targets.has(word):
		return
	for c in _word_cells[word]:
		if not c["revealed"]:
			return
	_found_targets.append(word)
	_reveal_full_word(word)
	_check_level_complete()


func _check_level_complete() -> void:
	if _found_targets.size() < _target_words.size():
		return
	var reward := int(_level_data.get("reward", 20))
	GameData.complete_level(GameData.current_level_index, reward)
	_refresh_hud()
	AudioManager.play("win")
	_victory_title.text = "مرحله %s با موفقیت حل شد!" % GameData.to_persian_num(GameData.current_level_index + 1)
	_victory_reward_lbl.text = "پاداش: +%s سکه طلا" % GameData.to_persian_num(reward)
	_victory_modal.visible = true


func _refresh_hud() -> void:
	_coins_label.text = GameData.to_persian_num(GameData.coins)
	_extra_badge_label.text = "%s/%s" % [
		GameData.to_persian_num(GameData.extra_words_progress),
		GameData.to_persian_num(GameData.EXTRA_WORDS_TARGET),
	]


func _show_toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(_toast_label, "modulate:a", 0.0, 0.45)


func _build_victory_modal() -> void:
	_victory_modal = _make_pill(Color(0.06, 0.16, 0.23, 0.97), Color(0.98, 0.82, 0.34, 1.0), 30)
	_victory_modal.set_anchors_preset(Control.PRESET_CENTER)
	_victory_modal.offset_left = -280
	_victory_modal.offset_right = 280
	_victory_modal.offset_top = -180
	_victory_modal.offset_bottom = 180
	_victory_modal.visible = false
	add_child(_victory_modal)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 20)
	_victory_modal.add_child(vb)

	_victory_title = Label.new()
	_victory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_title.add_theme_font_override("font", _font_bold)
	_victory_title.add_theme_font_size_override("font_size", 30)
	_victory_title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	vb.add_child(_victory_title)

	_victory_reward_lbl = Label.new()
	_victory_reward_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_reward_lbl.add_theme_font_override("font", _font_reg)
	_victory_reward_lbl.add_theme_font_size_override("font_size", 24)
	_victory_reward_lbl.add_theme_color_override("font_color", Color(0.84, 0.97, 0.94))
	vb.add_child(_victory_reward_lbl)

	var next_btn := _make_small_btn("مرحله بعدی", Color(0.08, 0.56, 0.58, 1.0))
	next_btn.custom_minimum_size = Vector2(260, 72)
	next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next_btn.pressed.connect(_on_next_level)
	vb.add_child(next_btn)


func _on_next_level() -> void:
	AudioManager.play("select")
	if GameData.current_level_index + 1 < GameData.get_total_levels():
		GameData.current_level_index += 1
		GameData.save_progress()
		_start_level(GameData.current_level_index)
	else:
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _build_extra_modal() -> void:
	_extra_modal = _make_pill(Color(0.06, 0.16, 0.23, 0.97), Color(0.32, 0.82, 0.84, 1.0), 26)
	_extra_modal.set_anchors_preset(Control.PRESET_CENTER)
	_extra_modal.offset_left = -270
	_extra_modal.offset_right = 270
	_extra_modal.offset_top = -200
	_extra_modal.offset_bottom = 200
	_extra_modal.visible = false
	add_child(_extra_modal)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	_extra_modal.add_child(vb)

	var title := Label.new()
	title.text = "قندان کلمات اضافی"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", _font_bold)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	vb.add_child(title)

	var desc := Label.new()
	desc.text = "با یافتن هر %s کلمه اضافی، %s سکه جایزه بگیرید!" % [
		GameData.to_persian_num(GameData.EXTRA_WORDS_TARGET),
		GameData.to_persian_num(GameData.EXTRA_WORDS_REWARD),
	]
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_override("font", _font_reg)
	desc.add_theme_font_size_override("font_size", 19)
	desc.add_theme_color_override("font_color", Color(0.86, 0.95, 0.96))
	vb.add_child(desc)

	_extra_list_label = Label.new()
	_extra_list_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_extra_list_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_extra_list_label.add_theme_font_override("font", _font_bold)
	_extra_list_label.add_theme_font_size_override("font_size", 22)
	_extra_list_label.add_theme_color_override("font_color", Color(0.58, 0.95, 0.90))
	vb.add_child(_extra_list_label)

	var close_btn := _make_small_btn("بستن", Color(0.58, 0.22, 0.24, 1.0))
	close_btn.custom_minimum_size = Vector2(180, 54)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func(): _extra_modal.visible = false)
	vb.add_child(close_btn)


func _open_extra_modal() -> void:
	AudioManager.play("select")
	if _found_extras.is_empty():
		_extra_list_label.text = "هنوز کلمه اضافی در این مرحله پیدا نکرده‌اید."
	else:
		_extra_list_label.text = "، ".join(_found_extras)
	_extra_modal.visible = true


func _make_icon_action(title_text: String, icon_path: String, sub_text: String) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(104, 118)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.19, 0.27, 0.88)
	sb.border_color = Color(0.92, 0.75, 0.34, 0.92)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(22)
	btn.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate()
	sb_h.bg_color = Color(0.11, 0.27, 0.36, 0.95)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_h)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(vb)

	var ic := TextureRect.new()
	ic.texture = load(icon_path)
	ic.custom_minimum_size = Vector2(54, 54)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(ic)

	var t_lbl := Label.new()
	t_lbl.text = title_text
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.add_theme_font_override("font", _font_bold)
	t_lbl.add_theme_font_size_override("font_size", 16)
	t_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(t_lbl)

	var s_lbl := Label.new()
	s_lbl.text = sub_text
	s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_lbl.add_theme_font_override("font", _font_bold)
	s_lbl.add_theme_font_size_override("font_size", 15)
	s_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.36))
	s_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(s_lbl)
	btn.set_meta("sub_label", s_lbl)
	return btn


func _make_small_btn(label_text: String, bg_col: Color) -> Button:
	var b := Button.new()
	b.text = label_text
	b.custom_minimum_size = Vector2(88, 54)
	b.add_theme_font_override("font", _font_bold)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", Color(1.0, 0.97, 0.90))
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = Color(0.94, 0.78, 0.35, 0.95)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(18)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	return b


func _make_pill(bg_col: Color, border_col: Color, radius: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	return p
