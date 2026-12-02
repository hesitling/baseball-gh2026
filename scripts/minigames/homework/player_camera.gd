extends Camera2D
## 只负责抬头过渡和失败震动；观察状态与时间由主控传入。

@export var look_offset := Vector2(0.0, -570.0)
@export_range(0.1, 20.0, 0.1) var look_speed := 3.8
@export var shake_strength := 13.0
@export var shake_frequency := 65.0

var look_amount := 0.0

# 使用编辑器中配置的位置作为低头视角，换素材时可直接调整节点。
@onready var rest_position := position


func reset() -> void:
	look_amount = 0.0
	position = rest_position


func update_view(delta: float, looking: bool, caught: bool, result_age: float) -> void:
	look_amount = move_toward(look_amount, 1.0 if looking else 0.0, delta * look_speed)
	var shake := sin(result_age * shake_frequency) * maxf(0.0, 1.0 - result_age) * shake_strength if caught else 0.0
	position = rest_position + look_offset * smoothstep(0.0, 1.0, look_amount) + Vector2(-shake, 0.0)
