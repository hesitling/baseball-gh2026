extends RefCounted
## 补作业表现层，将回合状态转换为 HUD 更新。

const HUD = preload("res://minigames/homework/scripts/homework_hud.gd")

var _hud: HUD


func setup(hud: HUD) -> void:
	_hud = hud


func configure(target_seconds: float) -> void:
	_hud.configure(target_seconds)


func reset() -> void:
	_hud.reset()


func set_paused(paused: bool) -> void:
	_hud.set_paused(paused)


func show_result(caught: bool, written_seconds: float) -> void:
	_hud.show_result(caught, written_seconds)


func update_progress(written_seconds: float) -> void:
	_hud.update_progress(written_seconds)


func update_actions(looking: bool, writing: bool) -> void:
	_hud.update_actions(looking, writing)


func update_result(ended: bool, result_age: float, can_restart: bool) -> void:
	_hud.update_result(ended, result_age, can_restart)
