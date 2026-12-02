class_name HomeworkConfig
extends Resource
## 补作业小游戏的只读数值配置。复制 .tres 可创建独立规则，不要在玩法中修改共享资源。

@export_group("Round")
@export_range(0.1, 600.0, 0.1, "or_greater", "suffix:s") var target_seconds := 30.0
@export_range(0.0, 10.0, 0.1, "or_greater", "suffix:s") var restart_delay := 1.2

@export_group("Teacher")
## x/y 为随机时长上下限（秒）；运行时会修正倒置、非正数和非有限值。
@export var writing_duration := Vector2(3.0, 10.0)
@export var watching_duration := Vector2(3.0, 7.0)

@export_group("Camera")
@export var look_offset := Vector2(0.0, -570.0)
@export_range(0.1, 20.0, 0.1, "or_greater") var look_speed := 3.8
@export_range(0.0, 100.0, 0.1, "or_greater", "suffix:px") var shake_strength := 13.0
@export_range(0.0, 100.0, 0.1, "or_greater") var shake_frequency := 65.0
@export_range(0.01, 10.0, 0.01, "or_greater", "suffix:s") var shake_duration := 1.0

@export_group("Writing")
@export var scribble_amplitude := Vector2(8.0, 4.0)
@export_range(0.0, 100.0, 0.1, "or_greater") var scribble_speed := 36.0
@export_range(1, 64, 1) var ink_row_count := 8

@export_group("HUD")
@export_range(0.0, 10.0, 0.01, "or_greater", "suffix:s") var result_delay := 0.8
@export_range(0.01, 10.0, 0.01, "or_greater", "suffix:s") var death_flash_duration := 0.8
@export var death_flash_color := Color(0.65, 0.13, 0.09, 0.45)


func teacher_duration_range(watching: bool) -> Vector2:
	var duration := watching_duration if watching else writing_duration
	# 安全下限是算法保护，不随难度配置变化，保证计时循环始终向前推进。
	if not duration.is_finite():
		return Vector2(0.1, 0.1)
	var lower := maxf(0.1, minf(duration.x, duration.y))
	return Vector2(lower, maxf(lower, maxf(duration.x, duration.y)))
