extends Node
## 将 Dialogic 的字符串事件转换为剧情层可消费的信号。

const DialogicPortraitsGuard = preload("res://screens/story/scripts/dialogic_portraits_guard.gd")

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
	drop_stale_portraits()
	Dialogic.start(path)


## 兜底：清理 Dialogic 立绘子系统里指向已释放对象的残留。
## 两种残留都会让上游在解引用时崩：
##   - character_nodes 条目整体失效（layout 被 queue_free 之后）
##   - character_nodes 有效，但 animation_node 元数据指向已释放的动画节点
## 后者会让 `Dialogic.paused = true`（打开历史面板时）在
## subsystem_portraits.gd::_pause() 里崩。细节见 DialogicPortraitsGuard。
func drop_stale_portraits() -> void:
	DialogicPortraitsGuard.drop_stale_entries(Dialogic)
	DialogicPortraitsGuard.sanitize_animation_meta(Dialogic)

## 兼容按时间线内 label 重播的调用（如幕八失败重试）。
func start_timeline_at(path: String, label: String) -> void:
	drop_stale_portraits()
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
