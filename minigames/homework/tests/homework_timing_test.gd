extends SceneTree
## 运行：godot --headless --path . --script res://minigames/homework/tests/homework_timing_test.gd

var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var game = load("res://minigames/homework/scenes/homework.tscn").instantiate()
	game.config = game.config.duplicate(true)
	root.add_child(game)
	game.set_process(false)
	var teacher = game.teacher

	# 两种状态都是零时长时，整段时间推进仍能返回，并保持有效倒计时。
	teacher.config.writing_duration = Vector2.ZERO
	teacher.config.watching_duration = Vector2.ZERO
	game._restart()
	_check(teacher.remaining_seconds > 0.0, "零时长应修正为正数")
	game._advance_game(1.05)
	_check(teacher.remaining_seconds > 0.0, "连续零时长状态不应卡死")
	_check(game.result == game.Result.PLAYING, "空闲时老师切换不应判负")

	# 负数、部分为负和倒置范围均可通过编辑器输入。
	for duration in [Vector2(-3, -1), Vector2(-1, 2), Vector2(10, 3)]:
		teacher.config.writing_duration = duration
		teacher.config.watching_duration = duration
		var lower := maxf(0.1, minf(duration.x, duration.y))
		var upper := maxf(lower, maxf(duration.x, duration.y))
		for index in range(20):
			teacher.change_state()
			_check(teacher.remaining_seconds >= lower - 0.000001
				and teacher.remaining_seconds <= upper + 0.000001,
				"非法范围修正后应在正数上下限内")

	# 非有限数值不能污染剩余时间，否则逐段推进无法终止。
	for duration in [Vector2(NAN, 1.0), Vector2(1.0, INF)]:
		teacher.config.writing_duration = duration
		teacher.config.watching_duration = duration
		game._restart()
		game._advance_game(1.05)
		_check(is_finite(teacher.remaining_seconds) and teacher.remaining_seconds > 0.0,
			"非有限时长应修正为有效倒计时")

	# 直接修改运行时倒计时也不应让循环停在零步长或负步长。
	for remaining in [0.0, -1.0]:
		teacher.remaining_seconds = remaining
		game._advance_game(0.05)
		_check(teacher.remaining_seconds > 0.0, "非正倒计时应恢复有效状态")

	# 默认范围与跨帧死亡判定保持原有行为。
	teacher.config.writing_duration = Vector2(3, 10)
	teacher.config.watching_duration = Vector2(3, 7)
	game._restart()
	_check(teacher.remaining_seconds >= 3.0 and teacher.remaining_seconds <= 10.0,
		"默认板书时长应为 3–10 秒")
	teacher.change_state()
	_check(teacher.remaining_seconds >= 3.0 and teacher.remaining_seconds <= 7.0,
		"默认巡视时长应为 3–7 秒")
	game._restart()
	game._round_state.begin_action(game.Action.WRITE)
	teacher.remaining_seconds = 0.25
	game._advance_game(1.0)
	_check(game.result == game.Result.CAUGHT, "跨过老师转身时间应立即判负")
	_check(is_equal_approx(game.written_seconds, 0.25), "只累计转身前的抄写时间")

	game.free()
	print("Homework timing: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
