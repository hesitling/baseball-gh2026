class_name MinigameSession
extends Node2D
## 小游戏对外生命周期边界，内部结果状态由具体小游戏自行管理。

signal completed

var _completion_reported := false


func reset_completion() -> void:
	_completion_reported = false


func report_completed() -> void:
	if _completion_reported:
		return
	_completion_reported = true
	completed.emit()
