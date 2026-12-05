extends Control
## 剧情流程编排。具体内容放在 Dialogic 时间线，界面节点只负责呈现。

const INTRO_TIMELINE := "res://screens/story/timelines/intro.dtl"
const CAR_TIMELINE := "res://screens/story/timelines/car.dtl"
const CarBackground = preload("res://screens/story/scripts/car_background.gd")
const DialogicStoryAdapter = preload("res://screens/story/scripts/dialogic_story_adapter.gd")
const StoryControls = preload("res://screens/story/scripts/story_controls.gd")
const SPEEDS := [1.0, 1.5, 2.0, 3.0]
@onready var blackout: ColorRect = %Blackout
@onready var text_box: Panel = %TextBox
@onready var line: Label = %Line
@onready var intro_line: Label = %IntroLine
@onready var speaker: Label = %Speaker
@onready var protagonist_portrait: Control = %ProtagonistPortrait
@onready var other_portrait: Control = %OtherPortrait
@onready var name_card: Control = %NameCard
@onready var name_input: LineEdit = %NameInput
@onready var confirm_name: Button = %ConfirmName
@onready var mother_prompt: Control = %MotherPrompt
var _history: Array[String] = []
var _story_adapter: DialogicStoryAdapter
var _story_controls: StoryControls
var player_name := ""
var _story_finished := false

func _ready() -> void:
	_story_adapter = DialogicStoryAdapter.new()
	add_child(_story_adapter)
	_story_adapter.intro_show_requested.connect(_show_intro)
	_story_adapter.intro_next_requested.connect(_show_text_box)
	_story_adapter.intro_end_requested.connect(_finish_story)
	_story_adapter.line_received.connect(_show_line)
	_story_controls = StoryControls.new()
	add_child(_story_controls)
	_story_controls.setup(%SpeedButton, %HistoryButton, %HistoryDialog, %HistoryText, text_box)
	_story_controls.set_speeds(SPEEDS)
	_story_controls.speed_changed.connect(_set_speed)
	_story_controls.history_requested.connect(_open_history)
	confirm_name.pressed.connect(_confirm_player_name)
	speaker.hide()
	text_box.hide()
	blackout.show()
	_story_adapter.start_timeline(INTRO_TIMELINE)

func _input(event: InputEvent) -> void:
	# 姓名输入阶段由原生控件处理鼠标和键盘，不再推进时间线。
	if _story_finished:
		return
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	if _story_controls.contains_input(event.position):
		Dialogic.Inputs.action_was_consumed = true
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

func _set_speed(speed: float) -> void:
	# Dialogic.Settings 通过动态属性写入并同步保存用户设置。
	Dialogic.Settings.text_speed = 1.0 / speed

func _open_history() -> void:
	_story_controls.update_history(_history)

func _show_line(who: String, words: String) -> void:
	speaker.text = who
	line.text = words
	if not who.is_empty() and not words.is_empty():
		_history.append("%s：%s" % [who, words])
	var has_speaker := not who.is_empty()
	speaker.visible = has_speaker
	speaker.visible = has_speaker
	protagonist_portrait.visible = has_speaker and who == "你"
	other_portrait.visible = has_speaker and who != "你"
