extends CanvasLayer
## 楼道演出独立处理镜头和限时选择；到达宿舍门口前持续跑动。

signal retry_requested
signal room_entered

enum Phase { RUNNING, LOST, QUESTION, SECOND_QUESTION, THIRD_QUESTION, ENTERING, FAILED }
var phase := Phase.RUNNING
var elapsed := 0.0
var remaining := 5.0
var background: TextureRect
var _surface: Control
var _question: Label
var _countdown: Label
var _options: HBoxContainer
var _shake: Tween
var _base_position: Vector2
var _base_scale: Vector2
var _base_rotation: float

func _ready() -> void:
	layer = 90
	_base_position = background.position
	_base_scale = background.scale
	_base_rotation = background.rotation
	_surface = Control.new()
	add_child(_surface)
	_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_surface.mouse_filter = Control.MOUSE_FILTER_STOP

func _process(delta: float) -> void:
	if phase in [Phase.FAILED, Phase.ENTERING]:
		return
	elapsed += delta
	# 叠加不同周期的起伏，避免每一步都完全相同；放大背景兜住画面边缘。
	var turn := 0.0
	if elapsed >= 3.0 and elapsed < 7.0:
		turn = -sin((elapsed - 3.0) / 4.0 * PI) * 0.045
	elif elapsed >= 7.0 and elapsed < 11.0:
		turn = sin((elapsed - 7.0) / 4.0 * PI) * 0.045
	background.pivot_offset = background.size * 0.5
	background.scale = _base_scale * 1.16
	background.rotation = _base_rotation + turn + sin(elapsed * 3.3) * 0.009 + sin(elapsed * 5.1) * 0.005
	background.position = _base_position + Vector2(sin(elapsed * 2.7) * 13.0, sin(elapsed * 4.2) * 10.0)
	if phase == Phase.RUNNING and elapsed >= 11.0:
		_show_lost_line()
	elif phase == Phase.QUESTION:
		remaining = maxf(0.0, remaining - delta)
		_countdown.text = "%.1f 秒" % remaining
		if remaining <= 0.0:
			_fail()

func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_surface.add_child(label)
	return label

func _style_option_button(button: Button) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color.BLACK
	style.border_color = Color("ff0000")
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate()
	hover.border_color = Color("ff6666")
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("hover_pressed", hover)
	button.add_theme_color_override("font_color", Color("ff0000"))
	button.add_theme_color_override("font_hover_color", Color("ff0000"))
	button.add_theme_color_override("font_pressed_color", Color("ff0000"))
	button.add_theme_color_override("font_focus_color", Color("ff0000"))

func _show_lost_line() -> void:
	phase = Phase.LOST
	var advance := Button.new()
	advance.flat = true
	advance.focus_mode = Control.FOCUS_NONE
	_surface.add_child(advance)
	advance.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Panel.new()
	advance.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_top = -230
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words := Label.new()
	words.text = "怎么找不到348，好像一直在这里转圈......鬼打墙？"
	words.add_theme_font_size_override("font_size", 48)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(words)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	advance.pressed.connect(func():
		advance.hide()
		advance.queue_free()
		_show_question()
	)

func _show_question() -> void:
	phase = Phase.QUESTION
	remaining = 5.0
	_question = _label("还喜欢文学吗", 57)
	_question.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_question.offset_top = 100
	_question.offset_bottom = 180
	_countdown = _label("5.0 秒", 28)
	_countdown.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_countdown.offset_top = 185
	_countdown.offset_bottom = 235
	_options = HBoxContainer.new()
	_options.add_theme_constant_override("separation", 60)
	_surface.add_child(_options)
	_options.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_options.position = get_viewport().get_visible_rect().size * Vector2(0.5, 0.78) - Vector2(270, 0)
	for caption in ["喜欢", "不"]:
		var button := Button.new()
		button.text = caption
		button.custom_minimum_size = Vector2(240, 80)
		button.add_theme_font_size_override("font_size", 34)
		_options.add_child(button)
		_style_option_button(button)
		if caption == "喜欢":
			button.pressed.connect(_reject_choice.bind(button))
		else:
			button.pressed.connect(_accept_choice)

func _reject_choice(button: Button) -> void:
	if phase != Phase.QUESTION:
		return
	if _shake != null:
		_shake.kill()
	button.pivot_offset = button.size * 0.5
	_shake = create_tween()
	for angle in [0.035, -0.035, 0.025, -0.025, 0.0]:
		_shake.tween_property(button, "rotation", angle, 0.06)

func _accept_choice() -> void:
	if phase != Phase.QUESTION or remaining <= 0.0:
		return
	phase = Phase.SECOND_QUESTION
	_question.text = "愿意为了幸福有所割舍吗"
	_countdown.hide()
	_options.hide()
	var answers := GridContainer.new()
	answers.columns = 2
	answers.add_theme_constant_override("h_separation", 40)
	answers.add_theme_constant_override("v_separation", 30)
	_surface.add_child(answers)
	answers.position = get_viewport().get_visible_rect().size * Vector2(0.5, 0.6) - Vector2(260, 0)
	for index in range(4):
		var button := _answer_button("愿意")
		answers.add_child(button)
		button.pressed.connect(func():
			if phase == Phase.SECOND_QUESTION:
				answers.hide()
				_show_third_question()
		)

func _answer_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(240, 100)
	button.add_theme_font_size_override("font_size", 34)
	_style_option_button(button)
	return button

func _show_third_question() -> void:
	phase = Phase.THIRD_QUESTION
	_question.text = "准备好成为天才了吗"
	var crowd := Control.new()
	_surface.add_child(crowd)
	crowd.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crowd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var viewport_size := get_viewport().get_visible_rect().size
	for index in range(25):
		var button := _answer_button("准备好了！")
		crowd.add_child(button)
		# 各选项独立散落并交叠，保留顶部问题的阅读空间。
		button.size = Vector2(randf_range(240, 340), randf_range(100, 150))
		button.pivot_offset = button.size * 0.5
		button.rotation = randf_range(-0.28, 0.28)
		button.position = Vector2(
			randf_range(35, viewport_size.x - button.size.x - 35),
			randf_range(270, viewport_size.y - button.size.y - 40)
		)
		button.pressed.connect(_approach_door)

func _approach_door() -> void:
	if phase != Phase.THIRD_QUESTION:
		return
	phase = Phase.ENTERING
	for child in _surface.get_children():
		child.hide()
	background.texture = load("res://screens/story/art/dorm_door.jpg")
	background.position = _base_position
	background.rotation = _base_rotation
	background.scale = _base_scale
	# 走一步、停一下，逐步靠近门口，停止楼道的连续摇动。
	var approach := create_tween()
	for zoom in [1.08, 1.18, 1.30, 1.44]:
		approach.tween_property(background, "scale", _base_scale * zoom, 0.35).set_trans(Tween.TRANS_SINE)
		approach.tween_interval(0.25)
	await approach.finished
	var black := ColorRect.new()
	black.color = Color.BLACK
	_surface.add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().create_timer(0.8).timeout
	background.texture = load("res://screens/story/art/dorm_room.png")
	background.scale = _base_scale
	var reveal := create_tween()
	reveal.tween_property(black, "color:a", 0.0, 0.6)
	await reveal.finished
	room_entered.emit()

func _fail() -> void:
	phase = Phase.FAILED
	for child in _surface.get_children():
		child.hide()
	var black := ColorRect.new()
	black.color = Color.BLACK
	_surface.add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var message := _label("宿管揪着你的脖子，把你扔出了校外", 36)
	message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().create_timer(2.0).timeout
	retry_requested.emit()

func _exit_tree() -> void:
	if is_instance_valid(background):
		background.position = _base_position
		background.scale = _base_scale
		background.rotation = _base_rotation
		background.pivot_offset = Vector2.ZERO
