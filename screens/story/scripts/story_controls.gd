extends Node
## 剧情界面控制器：管理倍速、历史弹窗和顶部按钮布局。

signal speed_changed(multiplier: float)
signal history_requested

var _speed_button: OptionButton
var _history_button: Button
var _history_dialog: Control
var _history_text: Label
var _text_box: Panel
var _speeds: Array[float] = []
var _hidden_for_history: Array[CanvasItem] = []


func _input(event: InputEvent) -> void:
	if _history_dialog != null and _history_dialog.visible and event.is_action_pressed("ui_cancel"):
		_close_history()
		get_viewport().set_input_as_handled()


func setup(
		speed_button: OptionButton,
		history_button: Button,
		history_dialog: Control,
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
	_history_dialog.get_node("Close").pressed.connect(_close_history)
	_speed_button.get_popup().add_theme_font_size_override("font_size", 36)
	_text_box.resized.connect(_layout)
	_speed_button.resized.connect(_layout)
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
	# 回顾层只保留背景；关闭时恢复打开前可见的剧情元素。
	_hidden_for_history.clear()
	for node_name in ["TextBox", "Speaker", "ProtagonistPortrait", "OtherPortrait", "BaseballBat"]:
		var item := _text_box.get_parent().get_node_or_null(NodePath(node_name)) as CanvasItem
		if item != null and item.visible:
			_hidden_for_history.append(item)
			item.hide()
	_history_dialog.show()
	_history_dialog.get_node("HistoryScroll").scroll_vertical = 0


func _close_history() -> void:
	_history_dialog.hide()
	for item in _hidden_for_history:
		if is_instance_valid(item):
			item.show()
	_hidden_for_history.clear()


func contains_input(position: Vector2) -> bool:
	return _speed_button.get_global_rect().has_point(position) or _history_button.get_global_rect().has_point(position)


func _show_speed_popup() -> void:
	_speed_button.show_popup()


func _select_speed(index: int) -> void:
	if index >= 0 and index < _speeds.size():
		speed_changed.emit(_speeds[index])


func _layout() -> void:
	_history_button.size = _speed_button.size
	var right_margin := _text_box.size.x * 0.02
	_speed_button.position = Vector2(_text_box.size.x - right_margin - _speed_button.size.x, 20.0)
	_history_button.position = Vector2(_speed_button.position.x - _history_button.size.x - 12.0, 20.0)
