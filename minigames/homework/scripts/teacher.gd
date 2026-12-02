extends Node2D
## 只管理老师自己的状态与外观；由主控按时间边界推进，保持低帧率判定一致。
signal state_changed(watching: bool)

const Config = preload("res://minigames/homework/scripts/homework_config.gd")

@export var config: Config = preload("res://minigames/homework/resources/game_config.tres")

var watching := false
var remaining_seconds := 0.0
var rng := RandomNumberGenerator.new()

@onready var back: Node2D = $Back
@onready var front: Node2D = $Front
@onready var status: Label = $Status/Text


func _ready() -> void:
	rng.randomize()
	reset()


func reset() -> void:
	watching = false
	_start_state()


func change_state() -> void:
	watching = not watching
	_start_state()


func advance(delta: float) -> void:
	remaining_seconds -= delta
	if remaining_seconds <= 0.0:
		change_state()


func _start_state() -> void:
	var duration := config.teacher_duration_range(watching)
	remaining_seconds = rng.randf_range(duration.x, duration.y)
	back.visible = not watching
	front.visible = watching
	status.text = "老师正在巡视" if watching else "老师正在板书"
	status.modulate = Color("dc705f") if watching else Color("b9ddbc")
	state_changed.emit(watching)
