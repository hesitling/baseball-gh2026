extends Node2D
## 只管理老师自己的状态与外观；由主控按时间边界推进，保持低帧率判定一致。
signal state_changed(watching: bool)

const MIN_STATE_SECONDS := 0.1

@export var writing_duration := Vector2(3.0, 10.0)
@export var watching_duration := Vector2(3.0, 7.0)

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
	var duration := watching_duration if watching else writing_duration
	# 编辑器可自由填写范围；修正倒置和非正数，确保每次切换都能推进时间。
	var lower := maxf(MIN_STATE_SECONDS, minf(duration.x, duration.y))
	var upper := maxf(lower, maxf(duration.x, duration.y))
	remaining_seconds = rng.randf_range(lower, upper)
	back.visible = not watching
	front.visible = watching
	status.text = "老师正在巡视" if watching else "老师正在板书"
	status.modulate = Color("dc705f") if watching else Color("b9ddbc")
	state_changed.emit(watching)
