extends Node
## 剧情界面控制器：管理倍速、历史弹窗和顶部按钮布局。

signal speed_changed(multiplier: float)
signal history_requested

var _speed_button: OptionButton
var _history_button: Button
var _history_dialog: AcceptDialog
var _history_text: Label
var _text_box: Panel
var _speeds: Array[float] = []


func setup(
		speed_button: OptionButton,
		history_button: Button,
		history_dialog: AcceptDialog,
		history_text: Label,
		text_box: Panel
	) -> void:
	_speed_button = speed_button
	_history_button = history_button
	_history_dialog = history_dialog
	_history_text = history_text
	_text_box = text_box
	_speed_button.pressed.connect(_show_speed_popup)
	_speed_button.item_selected.connect(_select_speed)
	_history_button.pressed.connect(history_requested.emit)
	_history_dialog.confirmed.connect(_history_dialog.hide)
	_text_box.resized.connect(_layout)
	_layout()


func set_speeds(speeds: Array) -> void:
	_speeds.clear()
	_speed_button.clear()
	for value in speeds:
		var speed := float(value)
		_speeds.append(speed)
		_speed_button.add_item("%.1f 倍" % speed)


func update_history(entries: Array[String]) -> void:
	_history_text.text = "\n".join(entries) if not entries.is_empty() else "暂无已播放对话"
	_history_dialog.popup_centered(Vector2i(900, 600))


func contains_input(position: Vector2) -> bool:
	return _speed_button.get_global_rect().has_point(position) or _history_button.get_global_rect().has_point(position)


func _show_speed_popup() -> void:
	_speed_button.show_popup()


func _select_speed(index: int) -> void:
	if index >= 0 and index < _speeds.size():
		speed_changed.emit(_speeds[index])


func _layout() -> void:
	var right_margin := _text_box.size.x * 0.02
	_speed_button.position = Vector2(_text_box.size.x - right_margin - _speed_button.size.x, 20.0)
	_history_button.position = Vector2(_speed_button.position.x - _history_button.size.x - 12.0, 20.0)
