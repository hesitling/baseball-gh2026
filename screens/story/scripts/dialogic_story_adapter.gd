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
	_drop_stale_portraits()
	Dialogic.start(path)


## 兜底：layout 已被释放、但 Portraits 仍留残留条目时先清掉，
## 否则 Dialogic 内部 clear() 会在已释放节点上报类型错误。
func _drop_stale_portraits() -> void:
	if not Dialogic.has_subsystem("Portraits"):
		return
	for identifier: String in Dialogic.Portraits.character_nodes.keys():
		if not is_instance_valid(Dialogic.Portraits.character_nodes[identifier]):
			Dialogic.Portraits.character_nodes.clear()
			Dialogic.Portraits.portraits.clear()
			return


## 兼容按时间线内 label 重播的调用（如幕八失败重试）。
func start_timeline_at(path: String, label: String) -> void:
	_drop_stale_portraits()
	Dialogic.start(path, label)

func end_timeline() -> void:
	# 必须先撤掉立绘再结束时间线。
	# end_behaviour=0 时 end_timeline() 会 queue_free 整个 layout，立绘容器和
	# 角色节点随之释放，但 Portraits.character_nodes 仍留着指向已释放对象的
	# 条目；下一次 clear() 的 _clear_state() 就会报
	# "previously freed is not a subclass of the expected argument class"。
	# 节点还有效时逐个下场，能让字典正常清空。
	# 注意：不能用 Portraits.get_joined_characters()，
	# 上游实现把 joined 判断写反了（返回的是未上场的角色）。
	if Dialogic.has_subsystem("Portraits"):
		for identifier: String in Dialogic.Portraits.portraits.keys():
			var info: Dictionary = Dialogic.Portraits.portraits[identifier]
			if info.get("joined", false):
				var character: DialogicCharacter = DialogicResourceUtil.get_character_resource(identifier)
				if character != null:
					Dialogic.Portraits.leave_character(character, "", 0.0)
	await Dialogic.end_timeline()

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
