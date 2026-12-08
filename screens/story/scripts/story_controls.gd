extends Node
## 剧情界面控制器：管理倍速按钮与历史按钮。
## 历史记录本身由 Dialogic 的 History 子系统维护与展示。

signal speed_changed(multiplier: float)
signal history_requested

var _speed_button: OptionButton
var _history_button: Button
var _speeds: Array[float] = []


func setup(speed_button: OptionButton, history_button: Button) -> void:
	_speed_button = speed_button
	_history_button = history_button
	_speed_button.pressed.connect(_show_speed_popup)
	_speed_button.item_selected.connect(_select_speed)
	_history_button.pressed.connect(history_requested.emit)
	_speed_button.get_popup().add_theme_font_size_override("font_size", 36)
	_speed_button.resized.connect(_layout)
	_layout()


func set_speeds(speeds: Array) -> void:
	_speeds.clear()
	_speed_button.clear()
	for value in speeds:
		var speed := float(value)
		_speeds.append(speed)
		_speed_button.add_item("%.1f 倍" % speed)


func contains_input(position: Vector2) -> bool:
	if not _speed_button.visible and not _history_button.visible:
		return false
	return _speed_button.get_global_rect().has_point(position) or _history_button.get_global_rect().has_point(position)


func _show_speed_popup() -> void:
	_speed_button.show_popup()


func _select_speed(index: int) -> void:
	if index >= 0 and index < _speeds.size():
		speed_changed.emit(_speeds[index])


func _layout() -> void:
	# 按钮贴在屏幕右下角，位于原生文本框之上。
	var viewport_width := _speed_button.get_viewport_rect().size.x
	var viewport_height := _speed_button.get_viewport_rect().size.y
	_speed_button.size = Vector2(247, 50)
	_history_button.size = Vector2(170, 50)
	_speed_button.position = Vector2(viewport_width - 20 - _speed_button.size.x, viewport_height - 280 + 20)
	_history_button.position = Vector2(_speed_button.position.x - _history_button.size.x - 12.0, _speed_button.position.y)
