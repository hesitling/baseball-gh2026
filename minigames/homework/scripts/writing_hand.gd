extends Sprite2D
## 只负责抄写时的手部摆动，是否正在抄写由主控决定。

const Config = preload("res://minigames/homework/scripts/homework_config.gd")

@export var config: Config = preload("res://minigames/homework/resources/game_config.tres")

var elapsed := 0.0

# 以场景中配置的位置为基准，替换手部素材后可直接在编辑器中对齐。
@onready var rest_position := position


func reset() -> void:
	elapsed = 0.0
	position = rest_position


func update_view(delta: float, writing: bool) -> void:
	elapsed += delta
	var movement := sin(elapsed * config.scribble_speed) if writing else 0.0
	position = rest_position + config.scribble_amplitude * movement
