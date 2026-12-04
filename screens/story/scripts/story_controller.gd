extends Control
## 剧情流程编排。具体内容放在 Dialogic 时间线，界面节点只负责呈现。

const INTRO_TIMELINE := "res://screens/story/timelines/intro.dtl"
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

func _ready() -> void:
	Dialogic.signal_event.connect(_on_dialogic_signal)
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
	Dialogic.start_timeline(INTRO_TIMELINE)

func _exit_tree() -> void:
	if Dialogic.signal_event.is_connected(_on_dialogic_signal):
		Dialogic.signal_event.disconnect(_on_dialogic_signal)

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

func _on_dialogic_signal(argument: Variant) -> void:
	match str(argument):
		"intro_show":
			blackout.show()
			intro_line.show()
		"intro_next":
			blackout.hide()
			intro_line.hide()
			text_box.show()
			_show_line("", "")
		"intro_end":
			text_box.hide()
			protagonist_portrait.hide()
			other_portrait.hide()
			Dialogic.end_timeline()
		"line|":
			_show_line("", "")
		_:
			if str(argument).begins_with("line|"):
				var parts := str(argument).split("|", true, 2)
				_show_line(parts[1], parts[2])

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
