extends CanvasLayer
## 回看入口独立暂停当前环节，关闭时不触发任何剧情跳转。

signal opened
signal closed

const DiaryView = preload("res://screens/story/scripts/diary_view.gd")
var unlocked_updates := 0
var _button: Button
var _reader: DiaryView
var _was_paused := false

func _ready() -> void:
	layer = 110
	_button = Button.new()
	_button.name = "DiaryButton"
	_button.position = Vector2(24, 24)
	_button.custom_minimum_size = Vector2(144, 144)
	_button.expand_icon = true
	_button.add_theme_constant_override("icon_max_width", 101)
	var border := StyleBoxFlat.new()
	border.bg_color = Color.TRANSPARENT
	border.border_color = Color.BLACK
	border.set_border_width_all(4)
	_button.add_theme_stylebox_override("normal", border)
	_button.icon = preload("res://screens/story/art/diary_cover.png")
	_button.tooltip_text = "查看日记本"
	_button.pressed.connect(_open)
	add_child(_button)
	hide()

func unlock() -> void:
	show()

func contains_pointer() -> bool:
	return visible and _button.visible and _button.get_global_rect().has_point(_button.get_global_mouse_position())

func _open() -> void:
	if is_instance_valid(_reader):
		return
	_reader = DiaryView.new()
	_reader.process_mode = Node.PROCESS_MODE_ALWAYS
	_reader.unlocked_updates = unlocked_updates
	_reader.open_latest = true
	_reader.closed.connect(_close)
	_was_paused = get_tree().paused
	get_tree().paused = true
	_button.hide()
	opened.emit()
	add_child(_reader)
	_reader.layer = 111

func _close() -> void:
	_reader = null
	get_tree().paused = _was_paused
	_button.show()
	closed.emit()
