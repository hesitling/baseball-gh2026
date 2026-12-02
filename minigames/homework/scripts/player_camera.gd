extends Camera2D
## 只负责抬头过渡和失败震动；观察状态与时间由主控传入。

const Config = preload("res://minigames/homework/scripts/homework_config.gd")

@export var config: Config = preload("res://minigames/homework/resources/game_config.tres")

var look_amount := 0.0

# 使用编辑器中配置的位置作为低头视角，换素材时可直接调整节点。
@onready var rest_position := position


func reset() -> void:
	look_amount = 0.0
	position = rest_position


func update_view(delta: float, looking: bool, caught: bool, result_age: float) -> void:
	look_amount = move_toward(look_amount, 1.0 if looking else 0.0, delta * config.look_speed)
	var shake := 0.0
	if caught:
		var decay := clampf(1.0 - result_age / config.shake_duration, 0.0, 1.0)
		shake = sin(result_age * config.shake_frequency) * decay * config.shake_strength
	position = rest_position + config.look_offset * smoothstep(0.0, 1.0, look_amount) + Vector2(-shake, 0.0)
