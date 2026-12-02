extends Sprite2D
## 只负责笔迹的逐行显露，不参与抄写时间或胜负判定。

const Config = preload("res://minigames/homework/scripts/homework_config.gd")

@export var config: Config = preload("res://minigames/homework/resources/game_config.tres")

@onready var ink_material: ShaderMaterial = material


func _ready() -> void:
	# 使用当前笔迹纹理的尺寸，替换素材后无需同步修改 shader。
	ink_material.set_shader_parameter("ink_size", texture.get_size())
	ink_material.set_shader_parameter("row_count", float(config.ink_row_count))
	set_progress(0.0)


func set_progress(value: float) -> void:
	ink_material.set_shader_parameter("progress", clampf(value, 0.0, 1.0))
