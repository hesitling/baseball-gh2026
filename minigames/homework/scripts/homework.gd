extends MinigameSession
## 独立小游戏：实例化此场景，通过 completed 信号接入主游戏。

const Config = preload("res://minigames/homework/scripts/homework_config.gd")
const RoundState = preload("res://minigames/homework/scripts/homework_round_state.gd")
const Presenter = preload("res://minigames/homework/scripts/homework_presenter.gd")
const Action = RoundState.Action
const Result = RoundState.Result
const DEATH_MESSAGE_SECONDS := 3.0

@export var config: Config = preload("res://minigames/homework/resources/game_config.tres")

var _round_state := RoundState.new()
var _presenter := Presenter.new()
var action: int:
	get:
		return _round_state.action
var result: int:
	get:
		return _round_state.result
var written_seconds := 0.0
var result_age := 0.0
var focused := true
var held_keys: Dictionary = {}
# 场景引用只在主控层组装；老师节点不读取玩家或 HUD。
@onready var teacher = $World/Teacher
@onready var camera = $PlayerCamera
@onready var hud = $HUD/Interface
@onready var player_desk: Node2D = $World/PlayerDesk
@onready var writing_ink = $World/PlayerDesk/WritingInk
@onready var hand = $World/PlayerDesk/WritingHand

var _teacher_home_position := Vector2.ZERO
var _desk_home_position := Vector2.ZERO


func _enter_tree() -> void:
	# 在子节点 _ready 前分发同一配置，避免首帧仍使用默认值。
	$World/Teacher.config = config
	$PlayerCamera.config = config
	$HUD/Interface.config = config
	$World/PlayerDesk/WritingInk.config = config
	$World/PlayerDesk/WritingHand.config = config


func _ready() -> void:
	_teacher_home_position = teacher.position
	_desk_home_position = player_desk.position
	get_viewport().size_changed.connect(_sync_foreground_to_viewport_center)
	_sync_foreground_to_viewport_center()
	teacher.state_changed.connect(_on_teacher_state_changed)
	_presenter.setup(hud)
	_presenter.configure(config.target_seconds)
	_presenter.set_paused(not focused)
	_restart()


func _sync_foreground_to_viewport_center() -> void:
	# 视口扩展时按缩放比例移动前景，避免内容向画面边缘偏移。
	var base_size := Vector2(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height")
	)
	var screen_offset := (get_viewport().get_visible_rect().size - base_size) * 0.5
	var world_offset: Vector2 = screen_offset / camera.zoom
	teacher.position = _teacher_home_position + world_offset
	player_desk.position = _desk_home_position + world_offset


func _restart() -> void:
	reset_completion()
	_round_state.restart()
	teacher.reset()
	written_seconds = 0.0
	camera.reset()
	hand.reset()
	result_age = 0.0
	_presenter.reset()
	# 重开时仍按住的键要先释放，防止 Enter 直接开始抄写。
	_update_view()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused = false
		if is_node_ready():
			_presenter.set_paused(true)
		_round_state.release_action(Action.LOOK)
		_round_state.release_action(Action.WRITE)
		held_keys.clear()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focused = true
		if is_node_ready():
			_presenter.set_paused(false)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or event.echo:
		return
	var key := (event as InputEventKey).physical_keycode
	if key not in [KEY_W, KEY_ENTER, KEY_KP_ENTER]:
		return
	get_viewport().set_input_as_handled()
	if not event.pressed:
		held_keys.erase(key)
		if (key == KEY_W and action == Action.LOOK) or (
			key in [KEY_ENTER, KEY_KP_ENTER] and action == Action.WRITE
		):
			_round_state.release_action(Action.LOOK if key == KEY_W else Action.WRITE)
		return
	if held_keys.has(key) or not focused:
		return
	held_keys[key] = true
	if result != Result.PLAYING:
		if result == Result.WON and key in [KEY_ENTER, KEY_KP_ENTER] and result_age >= config.restart_delay:
			_restart()
		return
	if key == KEY_W:
		if not _round_state.begin_action(Action.LOOK):
			return
	else:
		if not _round_state.begin_action(Action.WRITE):
			return
		if teacher.watching:
			_finish(Result.CAUGHT)


func _process(delta: float) -> void:
	if not focused:
		_update_view()
		return
	if result == Result.PLAYING:
		_advance_game(delta)
	else:
		result_age += delta
		if result == Result.CAUGHT and result_age >= DEATH_MESSAGE_SECONDS:
			_restart()
			return
	_update_view(delta)


func _advance_game(delta: float) -> void:
	# 按状态切换的时间边界分段，避免低帧率让抄写跨过老师转身的瞬间。
	var remaining := delta
	while remaining > 0.0 and result == Result.PLAYING:
		if teacher.watching and action == Action.WRITE:
			_finish(Result.CAUGHT)
			return
		var step := minf(remaining, teacher.remaining_seconds)
		# 运行中计时被改为非正数时，先切换到有效状态，避免零步长循环。
		if step <= 0.0:
			teacher.change_state()
			continue
		if action == Action.WRITE:
			var needed := config.target_seconds - written_seconds
			if needed <= step:
				written_seconds = config.target_seconds
				_finish(Result.WON)
				return
			written_seconds += step
		remaining -= step
		teacher.advance(step)


func _finish(next_result: Result) -> void:
	if not _round_state.finish(next_result):
		return
	result_age = 0.0
	_presenter.show_result(result == Result.CAUGHT, written_seconds)
	if result == Result.WON:
		report_completed()


func _on_teacher_state_changed(watching: bool) -> void:
	if watching and action == Action.WRITE and result == Result.PLAYING:
		_finish(Result.CAUGHT)


func _update_view(delta: float = 0.0) -> void:
	var caught := result == Result.CAUGHT
	camera.update_view(delta, action == Action.LOOK or caught, caught, result_age)
	writing_ink.set_progress(written_seconds / config.target_seconds)
	_presenter.update_progress(written_seconds)
	_presenter.update_actions(action == Action.LOOK, action == Action.WRITE)
	hand.update_view(delta, action == Action.WRITE)
	var ended := result != Result.PLAYING
	_presenter.update_result(ended, result_age, ended and result_age >= config.restart_delay)
