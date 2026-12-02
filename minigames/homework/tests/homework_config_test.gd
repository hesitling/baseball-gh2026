extends SceneTree
## 验证 Resource 注入、数值生效、实例隔离和输入/结果计时。

const Scene = preload("res://minigames/homework/scenes/homework.tscn")
const DefaultConfig = preload("res://minigames/homework/resources/game_config.tres")

var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _key(game: Node, code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	game._input(event)


func _run() -> void:
	var config = DefaultConfig.duplicate(true)
	config.target_seconds = 1.5
	config.restart_delay = 0.9
	config.writing_duration = Vector2(4, 4)
	config.watching_duration = Vector2(2, 2)
	config.look_offset = Vector2(20, -200)
	config.look_speed = 2.0
	config.shake_strength = 9.0
	config.shake_frequency = TAU
	config.shake_duration = 0.5
	config.scribble_amplitude = Vector2(3, 6)
	config.scribble_speed = TAU
	config.ink_row_count = 6
	config.result_delay = 0.4
	config.death_flash_duration = 2.0
	config.death_flash_color = Color(0.8, 0.2, 0.1, 0.6)

	var game = Scene.instantiate()
	game.config = config
	root.add_child(game)
	game.set_process(false)
	var other = Scene.instantiate()
	root.add_child(other)
	other.set_process(false)

	for component in [game.teacher, game.camera, game.hud, game.writing_ink, game.hand]:
		_check(component.config == config, "所有组件应在 ready 前收到主场景配置")
	_check(game.teacher.remaining_seconds == 4.0, "首个板书状态应使用自定义时长")
	game.teacher.change_state()
	_check(game.teacher.remaining_seconds == 2.0, "巡视状态应使用自定义时长")
	_check(game.hud.progress.max_value == 1.5, "进度条上限应来自配置")
	_check(game.hud.target_text == "1.5", "HUD 应显示自定义目标时间")
	_check(game.writing_ink.ink_material.get_shader_parameter("row_count") == 6.0,
		"笔迹行数应在 ready 时来自配置")

	# 相机、手部和失败衰减不能保留旧的节点导出值。
	game.camera.update_view(0.25, true, false, 0.0)
	_check(game.camera.position.is_equal_approx(game.camera.rest_position + config.look_offset * 0.5),
		"抬头偏移和速度应来自配置")
	game.camera.reset()
	game.camera.update_view(0.0, false, true, 0.25)
	_check(game.camera.position.is_equal_approx(game.camera.rest_position + Vector2(-4.5, 0)),
		"震动频率、幅度和衰减时长应来自配置")
	game.camera.update_view(0.0, false, true, config.shake_duration)
	_check(game.camera.position.is_equal_approx(game.camera.rest_position), "震动应按配置时长结束")
	game.hand.update_view(0.25, true)
	_check(game.hand.position.is_equal_approx(game.hand.rest_position + config.scribble_amplitude),
		"抄写摆动的速度和幅度应来自配置")
	game.hand.update_view(0.0, false)
	_check(game.hand.position == game.hand.rest_position, "松开抄写后手部应复位")

	game._restart()
	var completed := [0]
	game.completed.connect(func(): completed[0] += 1)
	_key(game, KEY_ENTER, true)
	game._advance_game(1.0)
	game._update_view()
	_check(game.result == game.Result.PLAYING and is_equal_approx(game.written_seconds, 1.0),
		"未达到自定义目标时应继续游戏")
	_check(is_equal_approx(game.writing_ink.ink_material.get_shader_parameter("progress"), 2.0 / 3.0),
		"笔迹进度应除以自定义目标时间")
	game._advance_game(1.0)
	game._update_view()
	_check(game.result == game.Result.WON and game.written_seconds == 1.5,
		"达到配置目标后应立即获胜，不累计多余时间")
	_check(completed[0] == 1, "成功信号应只触发一次")
	game._process(0.39)
	_check(not game.hud.result_overlay.visible, "配置的结果延迟前不应显示结算")
	_check(is_zero_approx(game.hud.get_node("DeathFlash").color.a), "获胜不应触发失败闪屏")
	game._process(0.02)
	_check(game.hud.result_overlay.visible, "配置的结果延迟后应显示结算")
	_check(not game.hud.get_node("ResultOverlay/Panel/RestartHint").visible,
		"重开提示应等待配置的重开延迟")
	_key(game, KEY_ENTER, false)
	_key(game, KEY_ENTER, true)
	_check(game.result == game.Result.WON, "延迟前按 Enter 不应重开")
	game._process(0.5)
	_check(game.hud.get_node("ResultOverlay/Panel/RestartHint").visible, "延迟后应出现重开提示")
	_key(game, KEY_ENTER, true)
	_check(game.result == game.Result.WON, "按住的 Enter 不应自动重开")
	_key(game, KEY_ENTER, false)
	_key(game, KEY_ENTER, true)
	_check(game.result == game.Result.PLAYING and game.written_seconds == 0.0,
		"松开重按后应按配置延迟重开")
	_check(game.action == game.Action.IDLE, "重开按键不应同时开始抄写")
	_key(game, KEY_ENTER, false)

	# 输入互斥、失焦清键与暂停，保持 PR 原有行为。
	_key(game, KEY_W, true)
	_key(game, KEY_ENTER, true)
	_check(game.action == game.Action.LOOK, "观察和抄写必须互斥")
	_key(game, KEY_W, false)
	_check(game.action == game.Action.IDLE, "被互斥挡住的 Enter 不应自动生效")
	_key(game, KEY_ENTER, false)
	_key(game, KEY_ENTER, true)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var remaining: float = game.teacher.remaining_seconds
	game._process(2.0)
	_check(game.action == game.Action.IDLE and game.held_keys.is_empty(), "失焦应清除按键和动作")
	_check(game.teacher.remaining_seconds == remaining and game.written_seconds == 0.0,
		"失焦时不应推进老师或抄写计时")
	_check(game.hud.pause_overlay.visible, "失焦应显示暂停提示")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_check(not game.hud.pause_overlay.visible, "恢复焦点应关闭暂停提示")

	game.teacher.change_state()
	_key(game, KEY_ENTER, true)
	_check(game.result == game.Result.CAUGHT, "巡视期间开始抄写应立即失败")
	game._update_view()
	_check(game.hud.get_node("DeathFlash").color.is_equal_approx(config.death_flash_color),
		"失败闪屏初始颜色和透明度应来自配置")
	game._process(0.5)
	_check(is_equal_approx(game.hud.get_node("DeathFlash").color.a, 0.45),
		"失败闪屏应按配置时长衰减")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._process(2.0)
	_check(game.result_age == 0.5 and is_equal_approx(game.hud.get_node("DeathFlash").color.a, 0.45),
		"失焦时结算、重开和闪屏计时均应暂停")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	game._process(1.5)
	_check(is_zero_approx(game.hud.get_node("DeathFlash").color.a), "闪屏应在配置时长结束时消失")
	game._restart()
	_check(not game.hud.result_overlay.visible and game.result_age == 0.0, "重开应清空结果表现")

	# 不修改磁盘默认资源；两个实例的进度、状态与 shader 参数不串扰。
	_check(DefaultConfig.target_seconds == 30.0 and DefaultConfig.writing_duration == Vector2(3, 10),
		"自定义规则不应改写默认资源")
	_check(other.config == DefaultConfig and other.teacher.config == DefaultConfig,
		"另一个实例应保留默认配置")
	_check(other.hud.progress.max_value == 30.0 and other.written_seconds == 0.0,
		"实例之间不应共享运行时进度")
	_check(game.writing_ink.ink_material != other.writing_ink.ink_material, "笔迹材质必须按场景实例隔离")
	_check(other.writing_ink.ink_material.get_shader_parameter("row_count") == 8.0
		and is_zero_approx(other.writing_ink.ink_material.get_shader_parameter("progress")),
		"另一个实例的笔迹参数不应受自定义规则影响")

	game.free()
	other.free()
	print("Homework config: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
