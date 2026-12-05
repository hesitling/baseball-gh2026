extends Control
## 剧情流程编排。具体内容放在 Dialogic 时间线，界面节点只负责呈现。

const INTRO_TIMELINE := "res://screens/story/timelines/intro.dtl"
const CAR_TIMELINE := "res://screens/story/timelines/car.dtl"
const CLASSROOM_TIMELINE := "res://screens/story/timelines/classroom.dtl"
const CHAPTER_FOUR_TIMELINE := "res://screens/story/timelines/chapter_four.dtl"
const CHAPTER_FIVE_TIMELINE := "res://screens/story/timelines/chapter_five.dtl"
const CHAPTER_SIX_TIMELINE := "res://screens/story/timelines/chapter_six.dtl"
const RETALIATION_TIMELINE := "res://screens/story/timelines/retaliation.dtl"
const ClassroomBackground = preload("res://screens/story/scripts/classroom_background.gd")
const IntrusiveTextOverlay = preload("res://screens/story/scripts/intrusive_text_overlay.gd")
const DiaryView = preload("res://screens/story/scripts/diary_view.gd")
const CarBackground = preload("res://screens/story/scripts/car_background.gd")
const DialogicStoryAdapter = preload("res://screens/story/scripts/dialogic_story_adapter.gd")
const StoryControls = preload("res://screens/story/scripts/story_controls.gd")
const SPEEDS := [1.0, 1.5, 2.0, 3.0]
const LETTER_INTERVAL := 0.04
@onready var blackout: ColorRect = %Blackout
@onready var text_box: Panel = %TextBox
@onready var line: Label = %Line
@onready var intro_line: Label = %IntroLine
@onready var speaker: Label = %Speaker
@onready var protagonist_portrait: TextureRect = %ProtagonistPortrait
@onready var other_portrait: TextureRect = %OtherPortrait
@onready var name_card: Control = %NameCard
@onready var name_input: LineEdit = %NameInput
@onready var confirm_name: Button = %ConfirmName
@onready var mother_prompt: Control = %MotherPrompt
@onready var _name_card_design_scale: Vector2 = name_card.scale
var _history: Array[String] = []
var _story_adapter: DialogicStoryAdapter
var _story_controls: StoryControls
var player_name := ""
var _story_finished := false
var _text_speed := 1.0
var _letter_elapsed := 0.0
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
var _homework: MinigameSession

func _process(delta: float) -> void:
	if not text_box.visible or not _is_revealing() or %HistoryDialog.visible:
		return
	_letter_elapsed += delta * _text_speed
	var count := int(_letter_elapsed / LETTER_INTERVAL)
	if count > 0:
		_letter_elapsed -= count * LETTER_INTERVAL
		line.visible_characters = mini(line.visible_characters + count, line.get_total_character_count())

func _is_revealing() -> bool:
	return line.visible_characters >= 0 and line.visible_characters < line.get_total_character_count()

func _ready() -> void:
	_story_adapter = DialogicStoryAdapter.new()
	add_child(_story_adapter)
	_story_adapter.intro_show_requested.connect(_show_intro)
	_story_adapter.intro_next_requested.connect(_show_text_box)
	_story_adapter.intro_end_requested.connect(_finish_story)
	_story_adapter.line_received.connect(_show_line)
	_story_adapter.school_arrival_requested.connect(_show_school_background)
	_story_adapter.fallzone_requested.connect(_enter_fallzone)
	_story_adapter.timeline_finished.connect(_on_timeline_finished)
	_story_adapter.branch_classroom_requested.connect(_return_to_classroom)
	_story_controls = StoryControls.new()
	add_child(_story_controls)
	_story_controls.setup(%SpeedButton, %HistoryButton, %HistoryDialog, %HistoryText, text_box)
	_story_controls.set_speeds(SPEEDS)
	_story_controls.speed_changed.connect(_set_speed)
	_story_controls.history_requested.connect(_open_history)
	confirm_name.pressed.connect(_confirm_player_name)
	resized.connect(_layout_name_card)
	_layout_name_card()
	text_box.item_rect_changed.connect(_align_portraits)
	_align_portraits()
	protagonist_portrait.hide()
	other_portrait.hide()
	speaker.hide()
	text_box.hide()
	blackout.show()
	_story_adapter.start_timeline(INTRO_TIMELINE)

func _align_portraits() -> void:
	for portrait: TextureRect in [protagonist_portrait, other_portrait]:
		# 按素材比例确定高度，避免居中缩放留下底部空隙。
		if portrait.texture != null:
			var texture_size := portrait.texture.get_size()
			portrait.size.y = portrait.size.x * texture_size.y / texture_size.x
		portrait.position.y = text_box.position.y - portrait.size.y

func _input(event: InputEvent) -> void:
	if is_instance_valid(_choices):
		# 选择阶段交给按钮处理，点击不推进已结束的时间线。
		return
	if _diary_open:
		return
	if _diary_pending and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_diary_pending = false
		_diary_open = true
		var diary := DiaryView.new()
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
	if %HistoryDialog.visible:
		return
	# 出字过程中点击只补全当前句，避免同一次点击跳到下一句。
	if _is_revealing():
		line.visible_characters = -1
		Dialogic.Inputs.action_was_consumed = true
		get_viewport().set_input_as_handled()
		return
	Dialogic.Inputs.handle_input()
	get_viewport().set_input_as_handled()

func _show_intro() -> void:
	blackout.show()
	intro_line.show()

func _show_text_box() -> void:
	blackout.hide()
	intro_line.hide()
	text_box.show()
	_show_line("", "")

func _finish_story() -> void:
	_story_finished = true
	text_box.hide()
	speaker.hide()
	protagonist_portrait.hide()
	other_portrait.hide()
	name_card.show()
	mother_prompt.show()
	_story_adapter.end_timeline()
	name_input.grab_focus()

func _confirm_player_name() -> void:
	player_name = name_input.text.strip_edges()
	if player_name.is_empty():
		name_input.grab_focus()
		return
	# 确认后结束编辑并释放焦点，避免输入光标继续闪烁。
	name_input.release_focus()
	name_input.editable = false
	name_card.hide()
	mother_prompt.hide()
	$BedroomBackground.hide()
	blackout.hide()
	intro_line.hide()
	# 背景放在 UI 之前，避免遮住剧情框和人物。
	var car_background := CarBackground.new()
	car_background.name = "CarBackground"
	add_child(car_background)
	move_child(car_background, 0)
	car_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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

func _show_school_background() -> void:
	$CarBackground.hide()
	var background := TextureRect.new()
	background.name = "SchoolBackground"
	background.texture = load("res://screens/story/art/school_field.jpg")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	move_child(background, 0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _enter_fallzone() -> void:
	_story_finished = true
	_story_adapter.end_timeline()
	# 在事件回调结束后切换，避免释放正在执行时间线的场景。
	_change_to_fallzone.call_deferred()

func _change_to_fallzone() -> void:
	# 保留剧情场景和昵称、回顾记录，小游戏只通过 completed 信号返回。
	_fallzone = load("res://minigames/fallzone/scenes/fall_zone.tscn").instantiate()
	_fallzone.completed.connect(_resume_in_classroom, CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	hide()
	get_tree().root.add_child(_fallzone)

func _resume_in_classroom() -> void:
	_fallzone.queue_free()
	_fallzone = null
	$SchoolBackground.hide()
	var background := ClassroomBackground.new()
	background.name = "ClassroomBackground"
	add_child(background)
	move_child(background, 0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	show()
	_story_finished = false
	_show_text_box()
	_classroom_playing = true
	_story_adapter.start_timeline(CLASSROOM_TIMELINE)

func _on_timeline_finished() -> void:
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
	_effect_playing = false
	_diary_pending = true

func _set_speed(speed: float) -> void:
	_text_speed = speed

func _start_chapter_four() -> void:
	_diary_open = false
	_chapter_four_playing = true
	_show_text_box()
	# 等关闭按钮的本次输入结束，再开始新的时间线。
	_story_adapter.start_timeline.call_deferred(CHAPTER_FOUR_TIMELINE)

func _enter_homework() -> void:
	# 剧情保留昵称、回顾和教室背景，小游戏仅通过通关信号返回。
	_homework = load("res://minigames/homework/scenes/homework.tscn").instantiate()
	_homework.completed.connect(_start_chapter_five, CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	hide()
	get_tree().root.add_child(_homework)

func _start_chapter_five() -> void:
	_homework.queue_free()
	_homework = null
	show()
	_story_finished = false
	_show_text_box()
	_chapter_five_playing = true
	_story_adapter.start_timeline(CHAPTER_FIVE_TIMELINE)

func _start_chapter_six() -> void:
	$ClassroomBackground.hide()
	var background := TextureRect.new()
	background.name = "CafeteriaBackground"
	background.texture = load("res://screens/story/art/cafeteria.jpg")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	move_child(background, 0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
		_choices.add_child(button)

func _preview_choice(words: String) -> void:
	# 悬停只预览，不将未选择的独白写入剧情回顾。
	_show_line("你", words, false)

func _choose_retaliation() -> void:
	_choices.hide()
	_choices.queue_free()
	_choices = null
	_retaliation_playing = true
	_story_adapter.start_timeline.call_deferred(RETALIATION_TIMELINE)

func _return_to_classroom() -> void:
	$CafeteriaBackground.hide()
	$ClassroomBackground.show()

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
	title.text = "死亡结局"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	shade.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().create_timer(2.0).timeout
	get_tree().change_scene_to_file("res://screens/start/scenes/start_screen.tscn")

func _open_history() -> void:
	_story_controls.update_history(_history)

func _show_line(who: String, words: String, record_history: bool = true) -> void:
	words = words.replace("{player_name}", player_name)
	speaker.text = who
	line.text = words
	line.visible_characters = 0
	_letter_elapsed = 0.0
	if record_history and not who.is_empty() and not words.is_empty():
		_history.append("%s：%s" % [who, words])
	var has_speaker := not who.is_empty()
	speaker.visible = has_speaker
	speaker.visible = has_speaker
	# 未配置素材时不显示立绘；父母仅通过台词呈现。
	protagonist_portrait.visible = who == "你" and protagonist_portrait.texture != null
	other_portrait.visible = has_speaker and who not in ["你", "父亲", "母亲"] and other_portrait.texture != null
