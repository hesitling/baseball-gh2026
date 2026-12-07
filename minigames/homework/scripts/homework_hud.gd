extends Control
## 只负责界面和闪屏表现；玩法状态、计时和重开权限由主控传入。

const Config = preload("res://minigames/homework/scripts/homework_config.gd")

@export var config: Config = preload("res://minigames/homework/resources/game_config.tres")

var target_text := ""
var caught_result := false
var _death_layer: CanvasLayer

@onready var progress: ProgressBar = %WritingProgress
@onready var progress_label: Label = %ProgressLabel
@onready var result_overlay: Control = %ResultOverlay
@onready var pause_overlay: Control = %PauseOverlay


func _ready() -> void:
	_death_layer = CanvasLayer.new()
	_death_layer.layer = 200
	add_child(_death_layer)
	var black := ColorRect.new()
	black.color = Color.BLACK
	_death_layer.add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var message := Label.new()
	message.text = "老师发现你没有完成作业，命令你回家写完再来"
	message.add_theme_font_size_override("font_size", 40)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	black.add_child(message)
	message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	message.anchor_left = 0.1
	message.anchor_right = 0.9
	_death_layer.hide()


func configure(target_seconds: float) -> void:
	progress.max_value = target_seconds
	target_text = String.num(target_seconds).trim_suffix(".0")


func reset() -> void:
	caught_result = false
	_death_layer.hide()
	%DeathFlash.color.a = 0.0
	result_overlay.hide()
	%RestartHint.hide()


func update_progress(written_seconds: float) -> void:
	progress.value = written_seconds
	progress_label.text = "%02d / %s 秒" % [int(written_seconds), target_text]


func update_actions(looking: bool, writing: bool) -> void:
	%LookKey.modulate = Color("b9ddbc") if looking else Color.WHITE
	%WriteKey.modulate = Color("b9ddbc") if writing else Color.WHITE


func set_paused(paused: bool) -> void:
	pause_overlay.visible = paused


func show_result(caught: bool, written_seconds: float) -> void:
	_death_layer.visible = caught
	%ResultTitle.text = "被老师发现了！" if caught else "作业，补完了！"
	%ResultTitle.modulate = Color("dc705f") if caught else Color("b9ddbc")
	%ResultMessage.text = "“这位同学，把笔放下。”" if caught else "最后一笔落下，终于可以安心听课了。"
	%ResultProgress.text = "已抄写 %.1f / %s 秒" % [written_seconds, target_text]
	%RestartHint.text = "按 Enter 再试一次" if caught else "按 Enter 再玩一次"
	caught_result = caught


func update_result(ended: bool, result_age: float, can_restart: bool) -> void:
	result_overlay.visible = ended and not caught_result and result_age >= config.result_delay
	%RestartHint.visible = can_restart and not caught_result
	# 与主控的结果计时共用时间轴，失焦暂停时闪屏也会停住。
	var flash := config.death_flash_color
	flash.a *= clampf(1.0 - result_age / config.death_flash_duration, 0.0, 1.0) if ended and caught_result else 0.0
	%DeathFlash.color = flash
