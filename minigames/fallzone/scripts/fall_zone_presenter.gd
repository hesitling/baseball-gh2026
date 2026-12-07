extends RefCounted
## 坠落区表现层，将回合状态转换为 HUD 展示。

const HUD = preload("res://minigames/fallzone/scripts/hud.gd")

var _hud: HUD


func setup(hud: HUD) -> void:
	_hud = hud


func show_playing(duration: float, max_health: int) -> void:
	_hud.configure(duration, max_health)
	_hud.set_phase(duration, false)
	_hud.hide_overlay()


func hide_overlay() -> void:
	_hud.hide_overlay()


func show_paused() -> void:
	_hud.show_overlay("已暂停", "", "继续游戏", &"secondary")


func show_escaping(duration: float) -> void:
	_hud.set_phase(duration, true)


func show_won(health: int, time_left: float) -> void:
	_hud.update_time(time_left)
	_hud.show_overlay("成功通关", "成功抵达安全区，剩余 %d 点生命。" % health, "再玩一次", &"tertiary")


func show_lost(message: String, time_left: float) -> void:
	_hud.update_time(time_left)
	_hud.show_overlay("挑战失败", message, "再试一次", &"error")


func update_time(seconds: float) -> void:
	_hud.update_time(seconds)


func update_health(lives: int) -> void:
	_hud.update_health(lives)
