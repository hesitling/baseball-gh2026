extends Control
## 剧情流程编排。具体内容放在 Dialogic 时间线，界面节点只负责呈现。

const INTRO_TIMELINE := "res://screens/story/timelines/intro.dtl"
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
var _history: Array[String] = []
var _story_adapter: DialogicStoryAdapter
var _story_controls: StoryControls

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
	speaker.hide()
	speaker.hide()
	text_box.hide()
	blackout.show()
	_story_adapter.start_timeline(INTRO_TIMELINE)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _story_controls.contains_input(event.position):
			return
		Dialogic.Inputs.handle_input()
		get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _story_controls.contains_input(event.position):
		Dialogic.Inputs.action_was_consumed = true

func _show_intro() -> void:
	blackout.show()
	intro_line.show()

func _show_text_box() -> void:
	blackout.hide()
	intro_line.hide()
	text_box.show()
	_show_line("", "")

func _finish_story() -> void:
	text_box.hide()
	protagonist_portrait.hide()
	other_portrait.hide()
	_story_adapter.end_timeline()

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
