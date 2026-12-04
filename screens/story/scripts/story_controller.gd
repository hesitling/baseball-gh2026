extends Control
## 剧情流程编排。具体内容放在 Dialogic 时间线，界面节点只负责呈现。

const INTRO_TIMELINE := "res://screens/story/timelines/intro.dtl"
const DialogicStoryAdapter = preload("res://screens/story/scripts/dialogic_story_adapter.gd")
const SPEEDS := [1.0, 1.5, 2.0, 3.0]
@onready var blackout: ColorRect = %Blackout
@onready var text_box: Panel = %TextBox
@onready var line: Label = %Line
@onready var intro_line: Label = %IntroLine
@onready var speaker: Label = %Speaker
@onready var protagonist_portrait: Control = %ProtagonistPortrait
@onready var other_portrait: Control = %OtherPortrait
@onready var speed_button: OptionButton = %SpeedButton
@onready var history_button: Button = %HistoryButton
@onready var history_dialog: AcceptDialog = %HistoryDialog
@onready var history_text: Label = %HistoryText
var _speed_index := 0
var _history: Array[String] = []
var _story_adapter: DialogicStoryAdapter

func _ready() -> void:
	_story_adapter = DialogicStoryAdapter.new()
	add_child(_story_adapter)
	_story_adapter.intro_show_requested.connect(_show_intro)
	_story_adapter.intro_next_requested.connect(_show_text_box)
	_story_adapter.intro_end_requested.connect(_finish_story)
	_story_adapter.line_received.connect(_show_line)
	speed_button.pressed.connect(_cycle_speed)
	history_button.pressed.connect(_open_history)
	history_dialog.confirmed.connect(history_dialog.hide)
	speed_button.item_selected.connect(_select_speed)
	speaker.hide()
	text_box.resized.connect(_layout_controls)
	_layout_controls()
	speaker.hide()
	for speed in SPEEDS:
		speed_button.add_item("%.1f 倍" % speed)
	text_box.hide()
	blackout.show()
	_story_adapter.start_timeline(INTRO_TIMELINE)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if speed_button.get_global_rect().has_point(event.position) or history_button.get_global_rect().has_point(event.position):
			return
		Dialogic.Inputs.handle_input()
		get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and (speed_button.get_global_rect().has_point(event.position) or history_button.get_global_rect().has_point(event.position)):
		Dialogic.Inputs.action_was_consumed = true

func _layout_controls() -> void:
	var right_margin := text_box.size.x * 0.02
	speed_button.position = Vector2(text_box.size.x - right_margin - speed_button.size.x, 20.0)
	history_button.position = Vector2(speed_button.position.x - history_button.size.x - 12.0, 20.0)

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

func _cycle_speed() -> void:
	speed_button.show_popup()

func _select_speed(index: int) -> void:
	_speed_index = index
	var speed: float = SPEEDS[index]
	# Dialogic.Settings 通过动态属性写入并同步保存用户设置。
	Dialogic.Settings.text_speed = 1.0 / speed

func _open_history() -> void:
	history_text.text = "\n".join(_history) if not _history.is_empty() else "暂无已播放对话"
	history_dialog.popup_centered(Vector2i(900, 600))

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
