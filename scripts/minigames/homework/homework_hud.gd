extends Control
## 只负责界面和闪屏表现；玩法状态、计时和重开权限由主控传入。

var target_text := ""
var resume_flash := false

@onready var progress: ProgressBar = %WritingProgress
@onready var progress_label: Label = %ProgressLabel
@onready var result_overlay: Control = %ResultOverlay
@onready var pause_overlay: Control = %PauseOverlay
@onready var death_animation: AnimationPlayer = $DeathAnimation


func configure(target_seconds: float) -> void:
	progress.max_value = target_seconds
	target_text = String.num(target_seconds).trim_suffix(".0")


func reset() -> void:
	death_animation.stop()
	resume_flash = false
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
	if pause_overlay.visible == paused:
		return
	pause_overlay.visible = paused
	if paused:
		resume_flash = death_animation.is_playing()
		death_animation.pause()
	elif resume_flash:
		death_animation.play()
		resume_flash = false


func show_result(caught: bool, written_seconds: float) -> void:
	%ResultTitle.text = "被老师发现了！" if caught else "作业，补完了！"
	%ResultTitle.modulate = Color("dc705f") if caught else Color("b9ddbc")
	%ResultMessage.text = "“这位同学，把笔放下。”" if caught else "最后一笔落下，终于可以安心听课了。"
	%ResultProgress.text = "已抄写 %.1f / %s 秒" % [written_seconds, target_text]
	%RestartHint.text = "按 Enter 再试一次" if caught else "按 Enter 再玩一次"
	if caught:
		death_animation.play("caught")


func update_result(ended: bool, result_age: float, can_restart: bool) -> void:
	result_overlay.visible = ended and result_age >= 0.8
	%RestartHint.visible = can_restart
