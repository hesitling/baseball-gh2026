extends Control
## 只负责界面表现；玩法状态、计时和重开权限由主控传入。

const Config = preload("res://minigames/homework/scripts/homework_config.gd")
const CAUGHT_MESSAGE_FADE_SECONDS := 1.0

@export var config: Config = preload("res://minigames/homework/resources/game_config.tres")

var target_text := ""

@onready var progress: ProgressBar = %WritingProgress
@onready var progress_label: Label = %ProgressLabel
@onready var result_overlay: Control = %ResultOverlay
@onready var pause_overlay: Control = %PauseOverlay
@onready var caught_overlay: ColorRect = %CaughtOverlay
@onready var caught_message: Label = %CaughtMessage


func configure(target_seconds: float) -> void:
	progress.max_value = target_seconds
	target_text = String.num(target_seconds).trim_suffix(".0")


func reset() -> void:
	caught_overlay.hide()
	caught_message.modulate.a = 0.0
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
	if caught:
		caught_overlay.show()
		return
	%ResultProgress.text = "已抄写 %.1f / %s 秒" % [written_seconds, target_text]


func update_result(ended: bool, result_age: float, can_restart: bool) -> void:
	if caught_overlay.visible:
		# 与自动重开共用结果计时，失焦时一同暂停。
		caught_message.modulate.a = clampf(result_age / CAUGHT_MESSAGE_FADE_SECONDS, 0.0, 1.0)
		return
	result_overlay.visible = ended and result_age >= config.result_delay
	%RestartHint.visible = can_restart
