class_name FallZoneRoundState
extends RefCounted
## 坠落区回合状态机，只负责状态切换，不操作场景节点。

enum State { READY, PLAYING, ESCAPING, PAUSED, WON, LOST }

var state := State.READY
var paused_state := State.PLAYING


func start() -> bool:
	if state not in [State.READY, State.WON, State.LOST]:
		return false
	state = State.PLAYING
	return true


func pause() -> bool:
	if state not in [State.PLAYING, State.ESCAPING]:
		return false
	paused_state = state
	state = State.PAUSED
	return true


func resume() -> bool:
	if state != State.PAUSED:
		return false
	state = paused_state
	return true


func begin_escape() -> bool:
	if state != State.PLAYING:
		return false
	state = State.ESCAPING
	return true


func finish(result: State) -> bool:
	if result not in [State.WON, State.LOST] or state not in [State.PLAYING, State.ESCAPING]:
		return false
	state = result
	return true
