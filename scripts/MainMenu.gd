extends Control

var _font_bold: Font
var _font_reg: Font
var _coins_label: Label
var _sound_btn: TextureButton
var _level_modal: PanelContainer


func _ready() -> void:
	_font_bold = load("res://assets/fonts/NotoSansArabic-Bold.ttf")
	_font_reg = load("res://assets/fonts/NotoSansArabic-Regular.ttf")
	_build_ui()


func _build_ui() -> void:
	# Background
	var bg := TextureRect.new()
	bg.texture = load("res://assets/art/bg_teahouse.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Subtle warm vignette overlay for high contrast
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.10, 0.14, 0.28)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	# Top Bar (Coins & Sound)
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 28
	top_bar.offset_right = -28
	top_bar.offset_top = 42
	top_bar.offset_bottom = 112
	add_child(top_bar)

	# Coin pill
	var coin_panel := _make_pill(Color(0.10, 0.20, 0.28, 0.88), Color(0.92, 0.74, 0.30, 1.0), 28)
	top_bar.add_child(coin_panel)
	var coin_hb := HBoxContainer.new()
	coin_hb.add_theme_constant_override("separation", 10)
	coin_panel.add_child(coin_hb)

	var coin_icon := TextureRect.new()
	coin_icon.texture = load("res://assets/art/icon_coin.png")
	coin_icon.custom_minimum_size = Vector2(44, 44)
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_hb.add_child(coin_icon)

	_coins_label = Label.new()
	_coins_label.text = GameData.to_persian_num(GameData.coins)
	_coins_label.add_theme_font_override("font", _font_bold)
	_coins_label.add_theme_font_size_override("font_size", 28)
	_coins_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	coin_hb.add_child(_coins_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(spacer)

	# Sound button
	_sound_btn = TextureButton.new()
	_sound_btn.custom_minimum_size = Vector2(60, 60)
	_sound_btn.ignore_texture_size = true
	_sound_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_sound_btn.pressed.connect(_on_toggle_sound)
	_refresh_sound_icon()
	top_bar.add_child(_sound_btn)

	# Center Content
	var center_vb := VBoxContainer.new()
	center_vb.set_anchors_preset(Control.PRESET_CENTER)
	center_vb.offset_left = -280
	center_vb.offset_right = 280
	center_vb.offset_top = -310
	center_vb.offset_bottom = 260
	center_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	center_vb.add_theme_constant_override("separation", 24)
	add_child(center_vb)

	# Emblem
	var emblem := TextureRect.new()
	emblem.texture = load("res://icon.png")
	emblem.custom_minimum_size = Vector2(180, 180)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	center_vb.add_child(emblem)

	# Game Title Card
	var title_card := _make_pill(Color(0.08, 0.17, 0.24, 0.86), Color(0.94, 0.77, 0.34, 1.0), 26)
	center_vb.add_child(title_card)
	var title_vb := VBoxContainer.new()
	title_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	title_card.add_child(title_vb)

	var title := Label.new()
	title.text = "واژه‌چین"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", _font_bold)
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	title_vb.add_child(title)

	var sub := Label.new()
	sub.text = "چالش کلمه‌سازی فارسی به سبک آمیرزا"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", _font_reg)
	sub.add_theme_font_size_override("font_size", 22)
	sub.add_theme_color_override("font_color", Color(0.84, 0.95, 0.95))
	title_vb.add_child(sub)

	# Play Current Stage Button
	var play_btn := _make_action_button(
		"شروع مرحله %s" % GameData.to_persian_num(GameData.unlocked_level_index + 1),
		Color(0.07, 0.54, 0.57, 1.0),
		Color(0.98, 0.82, 0.36, 1.0),
		34
	)
	play_btn.custom_minimum_size = Vector2(380, 88)
	play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_btn.pressed.connect(_on_play_pressed)
	center_vb.add_child(play_btn)

	# Level Select Button
	var stages_btn := _make_action_button(
		"انتخاب مرحله (%s مرحله)" % GameData.to_persian_num(GameData.get_total_levels()),
		Color(0.15, 0.25, 0.34, 0.92),
		Color(0.68, 0.86, 0.88, 0.9),
		24
	)
	stages_btn.custom_minimum_size = Vector2(320, 66)
	stages_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stages_btn.pressed.connect(_open_level_modal)
	center_vb.add_child(stages_btn)

	_build_level_modal()


func _build_level_modal() -> void:
	_level_modal = _make_pill(Color(0.07, 0.15, 0.22, 0.97), Color(0.94, 0.77, 0.34, 1.0), 28)
	_level_modal.set_anchors_preset(Control.PRESET_CENTER)
	_level_modal.offset_left = -310
	_level_modal.offset_right = 310
	_level_modal.offset_top = -360
	_level_modal.offset_bottom = 360
	_level_modal.visible = false
	add_child(_level_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	_level_modal.add_child(vb)

	var header := Label.new()
	header.text = "نقشه مراحل"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_override("font", _font_bold)
	header.add_theme_font_size_override("font_size", 34)
	header.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	vb.add_child(header)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)

	for i in range(GameData.get_total_levels()):
		var unlocked := i <= GameData.unlocked_level_index
		var b := _make_action_button(
			"مرحله %s" % GameData.to_persian_num(i + 1) if unlocked else "قفل %s" % GameData.to_persian_num(i + 1),
			Color(0.08, 0.52, 0.55, 1.0) if unlocked else Color(0.22, 0.26, 0.30, 0.85),
			Color(0.96, 0.80, 0.35, 1.0) if unlocked else Color(0.45, 0.48, 0.52, 0.7),
			22
		)
		b.custom_minimum_size = Vector2(170, 74)
		b.disabled = not unlocked
		b.pressed.connect(func():
			GameData.current_level_index = i
			GameData.save_progress()
			get_tree().change_scene_to_file("res://scenes/Game.tscn")
		)
		grid.add_child(b)

	var close_btn := _make_action_button("بستن", Color(0.65, 0.24, 0.24, 1.0), Color(1.0, 0.82, 0.75, 1.0), 24)
	close_btn.custom_minimum_size = Vector2(200, 56)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func(): _level_modal.visible = false)
	vb.add_child(close_btn)


func _on_play_pressed() -> void:
	AudioManager.play("select")
	GameData.current_level_index = GameData.unlocked_level_index
	GameData.save_progress()
	get_tree().change_scene_to_file("res://scenes/Game.tscn")


func _open_level_modal() -> void:
	AudioManager.play("select")
	_level_modal.visible = true


func _on_toggle_sound() -> void:
	GameData.sound_enabled = not GameData.sound_enabled
	GameData.save_progress()
	_refresh_sound_icon()
	if GameData.sound_enabled:
		AudioManager.play("select")


func _refresh_sound_icon() -> void:
	_sound_btn.texture_normal = load(
		"res://assets/art/icon_sound_on.png" if GameData.sound_enabled else "res://assets/art/icon_sound_off.png"
	)


func _make_pill(bg_col: Color, border_col: Color, radius: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", sb)
	return p


func _make_action_button(label_text: String, bg_col: Color, border_col: Color, font_size: int) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.add_theme_font_override("font", _font_bold)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(22)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	btn.add_theme_stylebox_override("normal", sb)

	var sb_hover := sb.duplicate()
	sb_hover.bg_color = bg_col.lightened(0.10)
	btn.add_theme_stylebox_override("hover", sb_hover)

	var sb_press := sb.duplicate()
	sb_press.bg_color = bg_col.darkened(0.12)
	btn.add_theme_stylebox_override("pressed", sb_press)
	return btn
