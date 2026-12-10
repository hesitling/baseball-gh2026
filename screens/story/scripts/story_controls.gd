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
	# 剧情按钮只响应鼠标，不参与键盘焦点导航，避免回车再次触发按钮。
	_speed_button.focus_mode = Control.FOCUS_NONE
	_history_button.focus_mode = Control.FOCUS_NONE
	# OptionButton 自带弹出菜单，不需要也不响应 pressed 信号。
	# 直接用其 popup 的 id_pressed 拿到选中项。
	_speed_button.get_popup().id_pressed.connect(_select_speed_id)
	_history_button.pressed.connect(_on_history_pressed)
	_speed_button.get_popup().add_theme_font_size_override("font_size", 36)
	_speed_button.resized.connect(_layout)
	_speed_button.get_viewport().size_changed.connect(_layout)
	_layout()


func set_speeds(speeds: Array) -> void:
	_speeds.clear()
	_speed_button.clear()
	for value in speeds:
		var speed := float(value)
		_speeds.append(speed)
		_speed_button.add_item("%.1f 倍" % speed, _speeds.size() - 1)


func contains_input(position: Vector2) -> bool:
	if not _speed_button.visible and not _history_button.visible:
		return false
	return _speed_button.get_global_rect().has_point(position) or _history_button.get_global_rect().has_point(position)


func _on_history_pressed() -> void:
	_history_button.release_focus()
	history_requested.emit()


## id_pressed 传的是 item 的 id（我们从 0 开始按顺序添加，id 即索引）。
func _select_speed_id(id: int) -> void:
	if id >= 0 and id < _speeds.size():
		_speed_button.release_focus()
		speed_changed.emit(_speeds[id])


func _layout() -> void:
	# 按钮贴在屏幕右下角，位于原生文本框之上。
	var viewport_width := _speed_button.get_viewport_rect().size.x
	var viewport_height := _speed_button.get_viewport_rect().size.y
	# 两个控件的字体大小不同，主题会因此产生不同的最小高度；只设置 size 会被最小尺寸覆盖。
	var button_height: float = maxf(_speed_button.get_combined_minimum_size().y, _history_button.get_combined_minimum_size().y)
	var button_size := Vector2(247, button_height)
	_speed_button.custom_minimum_size = button_size
	_history_button.custom_minimum_size = button_size
	_speed_button.size = button_size
	_history_button.size = button_size
	# 文本框高度为 250，底部边距为 20；按钮放在文本框上方并留出 10 像素间距。
	var button_y := viewport_height - 20.0 - 250.0 - 10.0 - _speed_button.size.y
	_speed_button.position = Vector2(viewport_width - 20 - _speed_button.size.x, button_y)
	_history_button.position = Vector2(_speed_button.position.x - _history_button.size.x - 12.0, _speed_button.position.y)
