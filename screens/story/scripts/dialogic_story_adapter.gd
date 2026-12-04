extends Node
## 将 Dialogic 的字符串事件转换为剧情层可消费的信号。

signal intro_show_requested
signal intro_next_requested
signal intro_end_requested
signal line_received(speaker: String, words: String)


func _ready() -> void:
	Dialogic.signal_event.connect(_on_dialogic_signal)


func _exit_tree() -> void:
	if Dialogic.signal_event.is_connected(_on_dialogic_signal):
		Dialogic.signal_event.disconnect(_on_dialogic_signal)


func start_timeline(path: String) -> void:
	Dialogic.start_timeline(path)


func end_timeline() -> void:
	Dialogic.end_timeline()


func _on_dialogic_signal(argument: Variant) -> void:
	var event := str(argument)
	match event:
		"intro_show":
			intro_show_requested.emit()
		"intro_next":
			intro_next_requested.emit()
		"intro_end":
			intro_end_requested.emit()
		"line|":
			line_received.emit("", "")
		_:
			if not event.begins_with("line|"):
				return
			var parts := event.split("|", true, 2)
			if parts.size() == 3:
				line_received.emit(parts[1], parts[2])
