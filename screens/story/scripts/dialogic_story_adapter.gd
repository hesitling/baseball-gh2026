extends Node
## 将 Dialogic 的字符串事件转换为剧情层可消费的信号。

signal intro_show_requested
signal intro_next_requested
signal intro_end_requested
signal line_received(speaker: String, words: String)
signal school_arrival_requested
signal fallzone_requested
signal timeline_finished
signal branch_classroom_requested
signal diary_event_received(event: String)
signal dorm_corridor_requested


func _ready() -> void:
	Dialogic.signal_event.connect(_on_dialogic_signal)
	Dialogic.timeline_ended.connect(_on_timeline_ended)


func _exit_tree() -> void:
	if Dialogic.signal_event.is_connected(_on_dialogic_signal):
		Dialogic.signal_event.disconnect(_on_dialogic_signal)
	if Dialogic.timeline_ended.is_connected(_on_timeline_ended):
		Dialogic.timeline_ended.disconnect(_on_timeline_ended)

func _on_timeline_ended() -> void:
	timeline_finished.emit()


func start_timeline(path: String) -> void:
	Dialogic.start(path)


## 兼容按时间线内 label 重播的调用（如幕八失败重试）。
func start_timeline_at(path: String, label: String) -> void:
	Dialogic.start(path, label)

func end_timeline() -> void:
	Dialogic.end_timeline()


func _on_dialogic_signal(argument: Variant) -> void:
	var event := str(argument)
	match event:
		"dorm_corridor":
			dorm_corridor_requested.emit()
		"note_show", "diary_second", "diary_third":
			diary_event_received.emit(event)
		"branch_classroom":
			branch_classroom_requested.emit()
		"school_arrival":
			school_arrival_requested.emit()
		"fallzone_start":
			fallzone_requested.emit()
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
