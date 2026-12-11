extends Control
## 剧情流程编排。具体内容放在 Dialogic 时间线，界面节点只负责呈现。

const INTRO_TIMELINE := "res://screens/story/timelines/intro.dtl"
const CAR_TIMELINE := "res://screens/story/timelines/car.dtl"
const CLASSROOM_TIMELINE := "res://screens/story/timelines/classroom.dtl"
const CHAPTER_FOUR_TIMELINE := "res://screens/story/timelines/chapter_four.dtl"
const CHAPTER_FIVE_TIMELINE := "res://screens/story/timelines/chapter_five.dtl"
const DEBUG_SKIP_HOMEWORK_META := "debug_skip_homework"
const DEBUG_SKIP_FALLZONE_META := "debug_skip_fallzone"
const DEBUG_PLAYER_NAME := "何晖"
const CHAPTER_SIX_TIMELINE := "res://screens/story/timelines/chapter_six.dtl"
const RETALIATION_TIMELINE := "res://screens/story/timelines/retaliation.dtl"
const CHAPTER_SEVEN_ONE := "res://screens/story/timelines/chapter_seven_one.dtl"
const CHAPTER_SEVEN_TWO := "res://screens/story/timelines/chapter_seven_two.dtl"
const TEXT_SIX_AND_CHAPTER_EIGHT := "res://screens/story/timelines/text_six_and_chapter_eight.dtl"
const CHAPTER_NINE := "res://screens/story/timelines/chapter_nine.dtl"
@export var baseball_bat_texture: Texture2D = preload("res://screens/story/art/baseball_bat.png")
const IntrusiveTextOverlay = preload("res://screens/story/scripts/intrusive_text_overlay.gd")
const DiaryView = preload("res://screens/story/scripts/diary_view.gd")
const DiaryShortcut = preload("res://screens/story/scripts/diary_shortcut.gd")
const EndingPlayer = preload("res://screens/story/scripts/ending_player.gd")
const CorridorRun = preload("res://screens/story/scripts/corridor_run.gd")
const DORM_ENTRY_TIMELINE := "res://screens/story/timelines/dorm_entry.dtl"
const DialogicStoryAdapter = preload("res://screens/story/scripts/dialogic_story_adapter.gd")
const StoryControls = preload("res://screens/story/scripts/story_controls.gd")
const SPEEDS := [1.0, 1.5, 2.0, 3.0]
## 原生文本框在 layout 中的顶部 y（视口高 1080，框高 250，底部边距 20）。
const NATIVE_TEXTBOX_TOP := 810.0
const SCENE_FADE_DURATION := 0.35
@onready var blackout: ColorRect = %Blackout
@onready var intro_line: Label = %IntroLine
@onready var name_card: Control = %NameCard
@onready var name_input: LineEdit = %NameInput
@onready var confirm_name: Button = %ConfirmName
@onready var mother_prompt: Control = %MotherPrompt
@onready var _name_card_design_scale: Vector2 = name_card.scale
var _history: Array[String] = []
var _story_adapter: DialogicStoryAdapter
var _story_controls: StoryControls
## 玩家昵称。与 Dialogic 的 player_name 变量保持同步（默认值见 project.godot 的 dialogic/variables）。
var player_name := "何晖"
var _story_finished := false
var _text_speed := 1.0
var _fallzone: MinigameSession
var _classroom_playing := false
var _effect_playing := false
var _diary_pending := false
var _diary_open := false
var _chapter_four_playing := false
var _chapter_five_playing := false
var _chapter_six_playing := false
var _retaliation_playing := false
var _choices: VBoxContainer
var _diary_progress := 0
var _diary_access: DiaryShortcut
var _diary_hidden_items: Array[Node] = []
var _diary_buttons_visible := true
var _history_story_controls_visible := false
var _history_diary_visible := false
var _note: TextureRect
var _chapter_eight_playing := false
var _corridor_run: CorridorRun
var _inside_dorm := false
var _dorm_entry_playing := false
var _chapter_nine_playing := false
var _ending_open := false
var _scene_transitioning := false
var _transition_layer: CanvasLayer
var _transition_overlay: ColorRect
var _bat: TextureRect
var _homework: MinigameSession

## 出字由 Dialogic 文本节点负责（event_text.gd + node_dialog_text.gd），这里不再逐帧驱动。
func _create_transition_overlay() -> void:
	_transition_layer = CanvasLayer.new()
	_transition_layer.layer = 1000
	_transition_overlay = ColorRect.new()
	_transition_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	_transition_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_transition_layer.add_child(_transition_overlay)
	_transition_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_transition_overlay.hide()
	# _ready 阶段 root 仍在装配子节点，延迟挂载避免 add_child 失败。
	get_tree().root.add_child.call_deferred(_transition_layer)


func _exit_tree() -> void:
	if is_instance_valid(_transition_layer):
		_transition_layer.queue_free()


func _run_scene_transition(change: Callable) -> void:
	if _scene_transitioning:
		return
	_scene_transitioning = true
	_transition_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	_transition_overlay.show()
	var fade_out := create_tween()
	fade_out.tween_property(_transition_overlay, "color:a", 1.0, SCENE_FADE_DURATION)
	await fade_out.finished
	change.call()
	# 等待一帧，让新背景先完成布局，再开始渐亮。
	await get_tree().process_frame
	var fade_in := create_tween()
	fade_in.tween_property(_transition_overlay, "color:a", 0.0, SCENE_FADE_DURATION)
	await fade_in.finished
	_transition_overlay.hide()
	_scene_transitioning = false
	_sync_story_controls_to_textbox()


func _ready() -> void:
	_create_transition_overlay()
	_story_adapter = DialogicStoryAdapter.new()
	var skip_homework := OS.is_debug_build() and get_tree().has_meta(DEBUG_SKIP_HOMEWORK_META) and bool(get_tree().get_meta(DEBUG_SKIP_HOMEWORK_META))
	var skip_fallzone := OS.is_debug_build() and get_tree().has_meta(DEBUG_SKIP_FALLZONE_META) and bool(get_tree().get_meta(DEBUG_SKIP_FALLZONE_META))
	if skip_homework:
		get_tree().remove_meta(DEBUG_SKIP_HOMEWORK_META)
	if skip_fallzone:
		get_tree().remove_meta(DEBUG_SKIP_FALLZONE_META)
	add_child(_story_adapter)
	_story_adapter.intro_show_requested.connect(_show_intro)
	_story_adapter.intro_next_requested.connect(_show_text_box)
	_story_adapter.intro_end_requested.connect(_finish_story)
	# 台词由 Dialogic 的文本事件直接绘制到 layout，不再经过 line_received。
	_story_adapter.fallzone_requested.connect(_enter_fallzone)
	_story_adapter.timeline_finished.connect(_on_timeline_finished)
	_story_adapter.diary_event_received.connect(_on_diary_event)
	_story_adapter.dorm_corridor_requested.connect(func(): _chapter_eight_playing = true)
	_story_adapter.dorm_door_approach_requested.connect(_approach_dorm_door)
	_story_controls = StoryControls.new()
	add_child(_story_controls)
	_story_controls.setup(%SpeedButton, %HistoryButton)
	_story_controls.set_speeds(SPEEDS)
	_story_controls.speed_changed.connect(_set_speed)
	_story_controls.history_requested.connect(_open_history)
	_diary_access = DiaryShortcut.new()
	add_child(_diary_access)
	_diary_access.opened.connect(_begin_diary_presentation)
	_diary_access.closed.connect(_restore_diary_presentation)
	if Dialogic.has_subsystem("History"):
		Dialogic.History.open_requested.connect(_on_history_opened)
		Dialogic.History.close_requested.connect(_on_history_closed)
	Dialogic.Inputs.dialogic_action_priority.connect(_block_history_advance)
	Dialogic.Text.about_to_show_text.connect(_on_about_to_show_text)
	Dialogic.Text.textbox_visibility_changed.connect(_on_textbox_visibility_changed)
	_speed_button_visible(false)
	confirm_name.pressed.connect(_confirm_player_name)
	resized.connect(_layout_name_card)
	_layout_name_card()
	blackout.show()
	if skip_homework:
		_start_after_homework.call_deferred()
	elif skip_fallzone:
		_start_after_fallzone.call_deferred()
	else:
		_story_adapter.start_timeline(INTRO_TIMELINE)


func _input(event: InputEvent) -> void:
	if _scene_transitioning:
		Dialogic.Inputs.action_was_consumed = true
		get_viewport().set_input_as_handled()
		return
	# 历史面板打开时，输入完全交给它的关闭按钮与滚动条，
	# 这里既不能推进时间线，也不能 set_input_as_handled()。
	if _native_history_open():
		return
	if _diary_open or _diary_access.contains_pointer():
		return
	if _ending_open:
		return
	if is_instance_valid(_corridor_run):
		return
	if is_instance_valid(_note):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_note.queue_free()
			_note = null
			_diary_access.unlock()
			Dialogic.Text.show_textbox()
			Dialogic.Inputs.handle_input()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(_choices):
		# 选择阶段交给按钮处理，点击不推进已结束的时间线。
		return
	if _diary_open:
		return
	if _diary_pending and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_diary_pending = false
		_diary_open = true
		var diary := DiaryView.new()
		_prepare_diary(diary)
		diary.closed.connect(_start_chapter_four)
		add_child(diary)
		get_viewport().set_input_as_handled()
		return
	if _effect_playing:
		Dialogic.Inputs.action_was_consumed = true
		get_viewport().set_input_as_handled()
		return
	# 姓名输入阶段由原生控件处理鼠标和键盘，不再推进时间线。
	if _story_finished:
		return
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	if _story_controls.contains_input(event.position):
		Dialogic.Inputs.action_was_consumed = true
		return
	# 出字中点击补全当前句由 event_text.gd 自己处理，这里只转发一次输入。
	Dialogic.Inputs.handle_input()
	get_viewport().set_input_as_handled()

func _on_textbox_visibility_changed(visible: bool) -> void:
	if _diary_open or _ending_open or _scene_transitioning:
		return
	_speed_button_visible(visible)


func _sync_story_controls_to_textbox() -> void:
	if _diary_open or _ending_open or _scene_transitioning:
		_speed_button_visible(false)
		return
	if Dialogic.has_subsystem("Text"):
		_speed_button_visible(Dialogic.Text.is_textbox_visible())


func _show_intro() -> void:
	_speed_button_visible(false)
	blackout.show()
	intro_line.show()

func _show_text_box() -> void:
	blackout.hide()
	_sync_story_controls_to_textbox.call_deferred()
	intro_line.hide()
func _finish_story() -> void:
	_story_finished = true
	_hide_native_textbox()
	name_card.show()
	mother_prompt.show()
	_story_adapter.end_timeline()
	name_input.grab_focus()

func _confirm_player_name() -> void:
	player_name = name_input.text.strip_edges()
	if player_name.is_empty():
		name_input.grab_focus()
		return
	# 同步到 Dialogic 变量系统，供 .dtl 时间线里的 {player_name} 解析。
	Dialogic.VAR.set_variable("player_name", player_name)
	# 确认后结束编辑并释放焦点，避免输入光标继续闪烁。
	name_input.release_focus()
	name_input.editable = false
	_run_scene_transition(_start_car_scene)


func _start_car_scene() -> void:
	name_card.hide()
	mother_prompt.hide()
	_story_finished = false
	_show_text_box()
	# 延后启动，避免确认按钮的同一次点击推进第二幕。
	_story_adapter.start_timeline.call_deferred(CAR_TIMELINE)


func _layout_name_card() -> void:
	# 保留编辑器设定的缩放，仅在空间不足时等比缩小。
	var available_height := maxf(1.0, size.y - 184.0)
	var design_size := name_card.size * _name_card_design_scale
	var fit_ratio := minf(1.0, minf(maxf(1.0, size.x - 80.0) / design_size.x, available_height / design_size.y))
	name_card.scale = _name_card_design_scale * fit_ratio
	name_card.position.y = available_height * 0.5 - name_card.size.y * 0.5
	var card_width := name_card.size.x * name_card.scale.x
	mother_prompt.size.x = card_width
	mother_prompt.position.x = (size.x - card_width) * 0.5


func _enter_fallzone() -> void:
	_story_finished = true
	_story_adapter.end_timeline()
	# 在事件回调结束后切换，避免释放正在执行时间线的场景。
	_change_to_fallzone.call_deferred()

func _change_to_fallzone() -> void:
	_run_scene_transition(_apply_change_to_fallzone)


func _apply_change_to_fallzone() -> void:
	# 保留剧情场景和昵称、回顾记录，小游戏只通过 completed 信号返回。
	_fallzone = load("res://minigames/fallzone/scenes/fall_zone.tscn").instantiate()
	Dialogic.Audio.stop_all_channels()
	_fallzone.completed.connect(_resume_in_classroom, CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	_speed_button_visible(false)
	hide()
	Dialogic.Styles.get_layout_node().hide()
	get_tree().root.add_child(_fallzone)


func _resume_in_classroom() -> void:
	_run_scene_transition(_apply_resume_in_classroom)


func _apply_resume_in_classroom() -> void:
	_fallzone.queue_free()
	_fallzone = null
	show()
	_story_finished = false
	_show_text_box()
	_classroom_playing = true
	_story_adapter.start_timeline(CLASSROOM_TIMELINE)


func _on_timeline_finished() -> void:
	if _dorm_entry_playing:
		_dorm_entry_playing = false
		_start_chapter_nine.call_deferred()
		return
	if _chapter_nine_playing:
		_chapter_nine_playing = false
		_show_ending_choices.call_deferred()
		return
	if _chapter_eight_playing:
		_chapter_eight_playing = false
		_start_corridor_run.call_deferred()
		return
	if _retaliation_playing:
		_retaliation_playing = false
		_show_death_ending.call_deferred()
		return
	if _chapter_six_playing:
		_chapter_six_playing = false
		_show_choices.call_deferred()
		return
	if _chapter_five_playing:
		_chapter_five_playing = false
		_start_chapter_six.call_deferred()
		return
	if _chapter_four_playing:
		_chapter_four_playing = false
		_story_finished = true
		_enter_homework.call_deferred()
		return
	if not _classroom_playing:
		return
	_classroom_playing = false
	_effect_playing = true
	var focused_control := get_viewport().gui_get_focus_owner()
	if focused_control != null:
		focused_control.release_focus()
	var overlay := IntrusiveTextOverlay.new()
	add_child(overlay)
	await overlay.play()
	overlay.queue_free()
	_effect_playing = false
	_diary_pending = true

func _set_speed(speed: float) -> void:
	_text_speed = speed
	# 原生文本节点的速度由 Dialogic 按 user_speed 缩放，倍速按钮继续生效。
	Dialogic.Text.update_text_speed(-1, false, -1, speed)

func _start_after_homework() -> void:
	# 调试跳转模拟抄作业小游戏已通关，直接进入其后的剧情。
	player_name = DEBUG_PLAYER_NAME
	Dialogic.VAR.set_variable("player_name", player_name)
	_story_finished = false
	# 跳过的第四幕入口原本会解锁日记回看，这里补齐该状态，不提前解锁后续日记。
	_diary_access.unlock()
	_show_text_box()
	_chapter_five_playing = true
	_story_adapter.start_timeline(CHAPTER_FIVE_TIMELINE)


func _start_after_fallzone() -> void:
	# 调试跳转模拟 Fallzone 已完成，直接进入返回教室后的剧情。
	player_name = DEBUG_PLAYER_NAME
	Dialogic.VAR.set_variable("player_name", player_name)
	_story_finished = false
	_show_text_box()
	_classroom_playing = true
	_story_adapter.start_timeline(CLASSROOM_TIMELINE)

func _start_chapter_four() -> void:
	_diary_open = false
	_diary_access.unlock()
	_chapter_four_playing = true
	_show_text_box()
	# 等关闭按钮的本次输入结束，再开始新的时间线。
	_story_adapter.start_timeline.call_deferred(CHAPTER_FOUR_TIMELINE)

func _enter_homework() -> void:
	_run_scene_transition(_apply_enter_homework)


func _apply_enter_homework() -> void:
	# 剧情保留昵称、回顾和教室背景，小游戏仅通过通关信号返回。
	_speed_button_visible(false)
	_homework = load("res://minigames/homework/scenes/homework.tscn").instantiate()
	Dialogic.Audio.stop_all_channels()
	_homework.completed.connect(_start_chapter_five, CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	hide()
	Dialogic.Styles.get_layout_node().hide()
	get_tree().root.add_child(_homework)


func _start_chapter_five() -> void:
	_run_scene_transition(_apply_start_chapter_five)


func _apply_start_chapter_five() -> void:
	_homework.queue_free()
	_homework = null
	show()
	_story_finished = false
	_show_text_box()
	_chapter_five_playing = true
	_story_adapter.start_timeline(CHAPTER_FIVE_TIMELINE)


func _start_chapter_six() -> void:
	_run_scene_transition(_apply_start_chapter_six)


func _apply_start_chapter_six() -> void:
	_show_text_box()
	_chapter_six_playing = true
	_story_adapter.start_timeline(CHAPTER_SIX_TIMELINE)


func _show_choices() -> void:
	_choices = VBoxContainer.new()
	_choices.name = "StoryChoices"
	_choices.z_index = 10
	_choices.add_theme_constant_override("separation", 24)
	add_child(_choices)
	_choices.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_choices.position = Vector2(size.x * 0.64, size.y * 0.34)
	for index in range(2):
		var button := Button.new()
		button.text = "A  不理睬" if index == 0 else "B  反击回去"
		button.custom_minimum_size = Vector2(300, 70)
		button.add_theme_font_size_override("font_size", 30)
		var preview := "算了，懒得鸟这些人这些事，没力气" if index == 0 else "我都高三了，还让着她，忍受这口气？"
		button.mouse_entered.connect(_preview_choice.bind(preview))
		button.focus_entered.connect(_preview_choice.bind(preview))
		if index == 1:
			button.pressed.connect(_choose_retaliation)
		else:
			button.pressed.connect(_choose_ignore)
		_choices.add_child(button)

func _preview_choice(words: String) -> void:
	# 悬停只预览，不将未选择的独白写入剧情回顾。
	_show_native_line("player", words)

func _choose_retaliation() -> void:
	_choices.hide()
	_choices.queue_free()
	_choices = null
	_retaliation_playing = true
	_story_adapter.start_timeline.call_deferred(RETALIATION_TIMELINE)

func _choose_ignore() -> void:
	_choices.hide()
	_choices.queue_free()
	_choices = null
	_story_adapter.start_timeline.call_deferred(CHAPTER_SEVEN_ONE)

func _on_diary_event(event: String) -> void:
	match event:
		"note_show":
			_diary_access.hide()
			_hide_native_textbox()
			_note = TextureRect.new()
			_note.name = "DormNote"
			_note.z_index = 50
			_note.texture = load("res://screens/story/art/dorm_note.png")
			_note.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_note.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(_note)
			_note.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		"diary_second", "diary_third":
			_diary_open = true
			_diary_access.hide()
			# 线索只在幕七实际打开日记时写入，此前回看不泄露后续内容。
			_diary_progress = 1 if event == "diary_second" else 2
			_diary_access.unlocked_updates = _diary_progress
			var diary := DiaryView.new()
			diary.unlocked_updates = _diary_progress
			diary.open_latest = true
			_prepare_diary(diary)
			if event == "diary_second":
				diary.animate_progress_two = true
				diary.text_speed = _text_speed
				diary.interruption_requested.connect(_show_diary_interruption)
				diary.interruption_advanced.connect(_hide_diary_interruption)
				diary.closed.connect(_start_chapter_seven_two)
			else:
				diary.closed.connect(_start_text_six)
			add_child(diary)

func _prepare_diary(diary: DiaryView) -> void:
	diary.bottom_margin = size.y - NATIVE_TEXTBOX_TOP
	_begin_diary_presentation()
	diary.closed.connect(_restore_diary_presentation)

func _begin_diary_presentation() -> void:
	_diary_open = true
	_diary_buttons_visible = %SpeedButton.visible
	_diary_hidden_items.clear()
	# 阅读时保留背景，其他剧情界面在关闭后按原可见状态恢复。
	for item in get_children():
		if item == Dialogic.Styles.get_layout_node():
			# Dialogic 背景与前景共享 layout，阅读日记时只隐藏前景层。
			for foreground in item.get_layers():
				if foreground is CanvasItem and foreground.name != "BackgroundLayer" and foreground.visible:
					_diary_hidden_items.append(foreground)
					foreground.hide()
			continue
		if item is EndingPlayer:
			for foreground in item._root.get_children():
				if foreground.visible:
					_diary_hidden_items.append(foreground)
					foreground.hide()
			continue
		if (item is CanvasItem or item is CanvasLayer) and not "Background" in item.name and item.visible:
			_diary_hidden_items.append(item)
			item.hide()
	if is_instance_valid(_homework):
		for path in ["World/Teacher", "World/PlayerDesk", "HUD"]:
			var foreground := _homework.get_node(path)
			if foreground.visible:
				_diary_hidden_items.append(foreground)
				foreground.hide()

func _restore_diary_presentation() -> void:
	_hide_diary_interruption()
	_speed_button_visible(_diary_buttons_visible)
	for item in _diary_hidden_items:
		if is_instance_valid(item):
			item.show()
	_diary_hidden_items.clear()
	_diary_open = false

func _show_diary_interruption() -> void:
	_show_native_line("chenjie", "*/*///%￥#~，？")

func _hide_diary_interruption() -> void:
	_hide_native_textbox()

func _start_chapter_seven_two() -> void:
	_diary_open = false
	_diary_access.unlock()
	_story_adapter.start_timeline.call_deferred(CHAPTER_SEVEN_TWO)

func _start_text_six() -> void:
	_diary_open = false
	_diary_access.unlock()
	_show_text_box()
	# 关闭按钮本次输入处理完毕后，再播放文本6和幕八。
	_story_adapter.start_timeline.call_deferred(TEXT_SIX_AND_CHAPTER_EIGHT)

## 门口演出中的背景和等待时间由时间线编排，脚本只负责镜头推进。
func _start_dorm_entry() -> void:
	_dorm_entry_playing = true
	_story_adapter.start_timeline(DORM_ENTRY_TIMELINE)


func _approach_dorm_door() -> void:
	_corridor_run.approach_door()

func _start_corridor_run() -> void:
	_story_finished = true
	_hide_native_textbox()
	_corridor_run = CorridorRun.new()
	_corridor_run.background = Dialogic.Backgrounds.get_background_node().image_node
	_corridor_run.retry_requested.connect(_retry_chapter_eight)
	_corridor_run.door_approach_requested.connect(_start_dorm_entry, CONNECT_DEFERRED)
	add_child(_corridor_run)

func _start_chapter_nine() -> void:
	_run_scene_transition(_apply_start_chapter_nine)


func _apply_start_chapter_nine() -> void:
	_corridor_run.queue_free()
	_corridor_run = null
	_inside_dorm = true
	_story_finished = false
	_show_text_box()
	_chapter_nine_playing = true
	_story_adapter.start_timeline(CHAPTER_NINE)


func _show_ending_choices() -> void:
	_hide_native_textbox()
	_choices = VBoxContainer.new()
	_choices.name = "EndingChoices"
	_choices.z_index = 10
	_choices.add_theme_constant_override("separation", 14)
	add_child(_choices)
	_choices.position = Vector2((size.x - 280) * 0.5, _bat.position.y + _bat.size.y + 12)
	for use_bat in [true, false]:
		var button := Button.new()
		button.text = "使用" if use_bat else "不使用"
		button.custom_minimum_size = Vector2(280, 65)
		button.add_theme_font_size_override("font_size", 30)
		_choices.add_child(button)
		button.pressed.connect(_play_ending.bind(use_bat))

func _play_ending(use_bat: bool) -> void:
	if _ending_open:
		return
	_ending_open = true
	_choices.hide()
	_choices.queue_free()
	_choices = null
	_bat.hide()
	var player := EndingPlayer.new()
	player.ending = "genius" if use_bat else "ordinary"
	player.text_speed = _text_speed
	player.line_shown.connect(func(who: String, words: String): _history.append("%s：%s" % [who, words] if not who.is_empty() else words))
	player.finished.connect(func(): get_tree().change_scene_to_file("res://screens/start/scenes/start_screen.tscn"))
	add_child(player)

func _show_baseball_bat() -> void:
	_bat = TextureRect.new()
	_bat.name = "BaseballBat"
	_bat.texture = baseball_bat_texture
	_bat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bat.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bat.size = Vector2(264, 504)
	if baseball_bat_texture != null:
		var texture_size := baseball_bat_texture.get_size()
		_bat.size.x = _bat.size.y * texture_size.x / texture_size.y
	add_child(_bat)
	_bat.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	if baseball_bat_texture == null:
		# 简单棍形供物品出现时使用，正式素材可直接替换纹理。
		var shape := Polygon2D.new()
		shape.polygon = PackedVector2Array([Vector2(90, 420), Vector2(130, 420), Vector2(121, 260), Vector2(145, 80), Vector2(140, 25), Vector2(125, 5), Vector2(95, 5), Vector2(80, 25), Vector2(75, 80), Vector2(99, 260)])
		shape.color = Color("ba8e59")
		_bat.add_child(shape)

func _retry_chapter_eight() -> void:
	_corridor_run.queue_free()
	_corridor_run = null
	_story_finished = false
	_chapter_eight_playing = true
	_show_text_box()
	# 从幕八标签重播，不重复教室内的文本6。
	_story_adapter.start_timeline_at.call_deferred(TEXT_SIX_AND_CHAPTER_EIGHT, "chapter_eight")


func _show_death_ending() -> void:
	_effect_playing = true
	var ending := CanvasLayer.new()
	ending.layer = 1024
	add_child(ending)
	var shade := ColorRect.new()
	shade.color = Color.BLACK
	ending.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := Label.new()
	title.text = "你回家反省了一日"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	shade.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().create_timer(2.0).timeout
	get_tree().change_scene_to_file("res://screens/start/scenes/start_screen.tscn")

func _on_history_opened() -> void:
	# 历史层打开后只保留历史层自己的“返回”按钮。
	_history_story_controls_visible = %SpeedButton.visible
	_history_diary_visible = is_instance_valid(_diary_access) and _diary_access.visible
	_speed_button_visible(false)
	if _history_diary_visible:
		_diary_access.hide()
	var layout: Node = Dialogic.Styles.get_layout_node()
	if layout != null:
		var close_button: Button = layout.find_child("HideHistory", true, false) as Button
		if close_button != null and not close_button.pressed.is_connected(_on_history_closed):
			# 默认历史层的“返回”按钮直接调用关闭方法，不会发出 close_requested。
			close_button.pressed.connect(_on_history_closed)


func _on_history_closed() -> void:
	_speed_button_visible(_history_story_controls_visible)
	if _history_diary_visible and is_instance_valid(_diary_access):
		_diary_access.show()
	_history_story_controls_visible = false
	_history_diary_visible = false


func _speed_button_visible(value: bool) -> void:
	if not value:
		%SpeedButton.release_focus()
		%HistoryButton.release_focus()
	%SpeedButton.visible = value
	%HistoryButton.visible = value


func _open_history() -> void:
	if not Dialogic.has_subsystem("History"):
		return
	if _native_history_open():
		Dialogic.History.close_history()
		return
	# 历史记录由 Dialogic History 子系统维护，这里只负责切换其历史层。
	# 打开会设 Dialogic.paused = true，进而遍历各子系统的 _pause()；
	# 若 Portraits 里还留着指向已释放节点的条目，_pause() 会崩。先清一遍。
	_story_adapter.drop_stale_portraits()
	Dialogic.History.open_history()

func _block_history_advance() -> void:
	if _native_history_open() or _diary_open or is_instance_valid(_note) or _diary_access.contains_pointer():
		Dialogic.Inputs.action_was_consumed = true

## 在原生文本框里临时显示一句台词（用于悬停预览与日记插叙）。
## 不写入历史，也不推进时间线。
func _show_native_line(who: String, words: String) -> void:
	words = words.replace("{player_name}", player_name)
	var text_node: Node = Dialogic.Styles.get_first_node_in_layout("dialogic_dialog_text")
	if text_node == null:
		return
	Dialogic.Text.update_name_label(null if who.is_empty() else _get_or_make_character(who))
	Dialogic.Text.update_dialog_text(words, true)
	text_node.visible_characters = -1
	Dialogic.Text.show_textbox(true)


func _hide_native_textbox() -> void:
	Dialogic.Text.hide_textbox(true)
	_speed_button_visible(false)


## 原生 layout 里没有角色资源时，用运行时角色显示名字（与 event_text.gd 的行为一致）。
func _get_or_make_character(name: String) -> DialogicCharacter:
	var ch: DialogicCharacter = DialogicResourceUtil.get_character_resource(name)
	if ch == null:
		ch = DialogicCharacter.new()
		ch.display_name = name
		ch.set_identifier(name)
	return ch


## 立绘位置策略：主角在左，其余角色在右。
## Dialogic 的文本事件只会驱动 SPEAKER 模式容器，这里主动安排位置容器里的立绘。
## 台词里带的差分（portrait）也在这里生效：切表情时复用同一角色节点，不会重复入场。
const PORTRAITS_HIDDEN_SPEAKERS := ["父亲", "母亲"]
const PROTAGONIST_NAME := "player"
## 台词身份与立绘身份分开：名字和历史记录仍使用原角色，立绘共用同一节点。
const PORTRAIT_CHARACTER_ALIASES := {"mystery": "huangyao"}


func _sync_portraits(character: DialogicCharacter, info_portrait: String) -> void:
	if not Dialogic.has_subsystem("Portraits"):
		return
	# 旁白不改变场上立绘，避免画面闪空。
	if character == null:
		return
	var portrait_identifier: String = PORTRAIT_CHARACTER_ALIASES.get(character.get_identifier(), "")
	if not portrait_identifier.is_empty():
		character = DialogicResourceUtil.get_character_resource(portrait_identifier)
	if character.portraits.is_empty():
		Dialogic.Portraits.leave_all_characters("Instant Out", 0.0)
		return
	# 父母只靠台词呈现，宿舍内也不显示人物。
	if _inside_dorm or character.display_name in PORTRAITS_HIDDEN_SPEAKERS:
		Dialogic.Portraits.leave_all_characters("Instant Out", 0.0)
		return
	var speaker_slot := "left" if character.get_identifier() == PROTAGONIST_NAME else "right"
	# 同一位置换了人，先让上一位下场，避免叠在一起。
	for other: DialogicCharacter in Dialogic.Portraits.get_joined_characters():
		if other != character and Dialogic.Portraits.portraits.get(other.get_identifier(), {}).get("position_id", "") == speaker_slot:
			Dialogic.Portraits.leave_character(other, "Instant Out", 0.0)
	var wanted_portrait := str(info_portrait).strip_edges()
	if wanted_portrait.is_empty() or not wanted_portrait in character.portraits:
		wanted_portrait = character.default_portrait
	Dialogic.Portraits.join_character(character, wanted_portrait, speaker_slot, false, 1, "", "", 0.0)

func _on_about_to_show_text(info: Dictionary) -> void:
	# Dialogic 的文本框在非动画显示路径上不会发出可见性信号，
	# 因此以即将显示台词作为显示自定义按钮的可靠时机。
	if not _diary_open and not _ending_open and not _scene_transitioning:
		_speed_button_visible(true)
	_sync_portraits(info.get("character") as DialogicCharacter, str(info.get("portrait", "")))
	# 宿舍内那句棒球棍独白出现时，把物品图放到画面中。
	if not _inside_dorm or is_instance_valid(_bat):
		return
	var text: String = str(info.get("text", ""))
	if text.begins_with("（——这根可以彻底改变"):
		_show_baseball_bat()

func _native_history_open() -> bool:
	if not Dialogic.has_subsystem("History"):
		return false
	var layer: Node = Dialogic.Styles.get_layout_node()
	if layer == null:
		return false
	var node: Node = layer.find_child("HistoryBox", true, false)
	return node != null and (node as CanvasItem).visible
