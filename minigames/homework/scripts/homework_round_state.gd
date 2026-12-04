class_name HomeworkRoundState
extends RefCounted
## 补作业回合状态机，只负责动作和结果状态切换。

enum Action { IDLE, LOOK, WRITE }
enum Result { PLAYING, CAUGHT, WON }

var action := Action.IDLE
var result := Result.PLAYING


func restart() -> void:
	action = Action.IDLE
	result = Result.PLAYING


func begin_action(next_action: Action) -> bool:
	if result != Result.PLAYING or action != Action.IDLE or next_action == Action.IDLE:
		return false
	action = next_action
	return true


func release_action(released_action: Action) -> void:
	if action == released_action:
		action = Action.IDLE


func finish(next_result: Result) -> bool:
	if result != Result.PLAYING or next_result == Result.PLAYING:
		return false
	result = next_result
	action = Action.IDLE
	return true
