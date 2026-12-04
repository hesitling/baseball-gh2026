extends Control
## 只负责开始界面底部台词的循环与淡出。

const LINES := ["闺女，起床了没", "我这就起……这就起……"]
@onready var text_label: Label = %Text
var _line_index := 0
var _cycle: Tween

func _ready() -> void:
	start_cycle()

func start_cycle() -> void:
	if is_instance_valid(_cycle):
		_cycle.kill()
	text_label.text = LINES[_line_index]
	text_label.modulate.a = 1.0
	_cycle = create_tween()
	_cycle.tween_interval(3.0)
	_cycle.tween_property(text_label, "modulate:a", 0.0, 0.65)
	_cycle.tween_callback(func():
		_line_index = (_line_index + 1) % LINES.size()
		start_cycle()
	)

func stop_cycle() -> void:
	if is_instance_valid(_cycle):
		_cycle.kill()
