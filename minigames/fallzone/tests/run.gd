extends SceneTree

const PlayerScene := preload("res://minigames/fallzone/scenes/player.tscn")
const FragmentScene := preload("res://minigames/fallzone/scenes/fragment.tscn")
const GameScene := preload("res://minigames/fallzone/scenes/fall_zone.tscn")
const Player = preload("res://minigames/fallzone/scripts/player.gd")
const Fragment = preload("res://minigames/fallzone/scripts/fragment.gd")
const Game = preload("res://minigames/fallzone/scripts/fall_zone.gd")
const Config = preload("res://minigames/fallzone/scripts/game_config.gd")
const DefaultConfig = preload("res://minigames/fallzone/resources/game_config.tres")
const PHYSICS_FPS := 60

var _suite := ""
var _checks := 0
var _failures := 0
var _deadline := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var suites := {
		"player": _test_player,
		"fragment": _test_fragment,
		"round": _test_round,
		"escape": _test_escape,
		"config": _test_config,
	}
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		args = PackedStringArray(suites.keys())
	for name in args:
		if not suites.has(name):
			printerr("[FAIL] Unknown suite: %s. Choose player, fragment, round, escape, or config." % name)
			quit(2)
			return

	Engine.physics_ticks_per_second = PHYSICS_FPS
	physics_frame.connect(_check_deadline)
	for name in args:
		_suite = name
		_deadline = Engine.get_physics_frames() + 7200
		var suite: Callable = suites[name]
		var previous_failures := _failures
		var previous_checks := _checks
		print("[RUN] %s" % name)
		await suite.call()
		if _failures == previous_failures:
			print("[PASS] %s (%d checks)" % [name, _checks - previous_checks])

	print("[RESULT] %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _check_deadline() -> void:
	if Engine.get_physics_frames() >= _deadline:
		printerr("[FAIL] %s timed out waiting for physics frames" % _suite)
		quit(1)


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("[FAIL] %s | %s" % [_suite, message])


func _ticks(count: int) -> void:
	for index in range(count):
		await physics_frame


func _test_config() -> void:
	var config := DefaultConfig.duplicate() as Config
	config.survival_duration = 0.25
	config.escape_duration = 0.35
	config.arena_position = Vector2(100, 150)
	config.arena_size = Vector2(1200, 700)
	config.wall_thickness = 24.0
	config.safe_zone_size_ratio = Vector2(0.2, 0.25)
	config.player_speed = 300.0
	config.player_max_health = 5
	config.player_size = Vector2(32, 32)
	config.spawn_interval = 0.1
	config.warning_duration = 0.2
	config.shadow_radius = 32.0
	config.debris_size = 80.0
	config.fall_origin_offset = Vector2(120, -90)
	config.debris_start_scale = 0.25
	config.shadow_opacity = 0.4
	config.random_target_chance = 0.0
	config.forward_target_chance = 1.0
	config.forward_angle_spread = 0.0
	config.forward_distance_min = 100.0
	config.forward_distance_max = 100.0
	config.damage_flash_duration = 0.2
	config.damage_flash_opacity = 0.7
	config.spent_health_opacity = 0.1
	config.time_warning_threshold = 0.1
	var game := GameScene.instantiate() as Game
	game.config = config
	root.add_child(game)
	var arena := game.arena
	var player := game.player
	var hud := game.hud
	var spawner := game.spawner
	_expect(arena.config == config and player.config == config and hud.config == config and spawner.config == config,
		"Root config must be shared by all modules before their ready callbacks")
	_expect(game.round_timer.wait_time == 0.25 and game.escape_timer.wait_time == 0.35,
		"Both phase timers must use the Resource")
	_expect(arena.play_bounds() == Rect2(config.arena_position, config.arena_size),
		"Arena bounds must use the Resource")
	_expect(arena.player_spawn.position == config.arena_size * 0.5,
		"Player spawn must follow the configured arena center")
	var floor_sprite: Sprite2D = arena.get_node("Floor")
	_expect((floor_sprite.texture.get_size() * floor_sprite.scale).is_equal_approx(config.arena_size),
		"Floor rendering must follow the configured arena size")
	var east_wall: CollisionShape2D = arena.get_node("Walls/East")
	_expect(east_wall.position == Vector2(1212, 350) and east_wall.shape.size == Vector2(24, 700),
		"Wall collision positions and shapes must follow arena size and thickness")
	_expect(arena.safe_zone_bounds().size.is_equal_approx(Vector2(240, 175)),
		"Safe zone must use the configured width and height ratios")
	_expect(player.health == 5 and player.speed == 300.0 and hud.health_bar.max_value == 5 and hud.health_bar.value == 5,
		"Player properties and HUD lives must use the Resource")
	_expect(player.get_node("CollisionShape2D").shape.size == Vector2(32, 32),
		"Player collision size must use the Resource")
	_expect(spawner.spawn_timer.wait_time == 0.1, "Spawn interval must use the Resource")
	var shade: ColorRect = hud.get_node("RoundOverlay/Shade")
	_expect(shade.get_rect() == Rect2(config.arena_position, config.arena_size),
		"Round shade must follow the configured playable area")
	hud.update_time(0.15)
	_expect(hud.time_label.theme_type_variation == &"", "Time warning must honor the configured threshold")
	hud.update_time(0.05)
	_expect(hud.time_label.theme_type_variation == &"WarningLabel", "Configured time warning must activate")
	spawner.spawn(arena.play_bounds(), player.global_position, Vector2.RIGHT, 1.0)
	var fragment := spawner.fragments.get_child(0) as Fragment
	_expect(fragment.config == config and fragment.warning_timer.wait_time == 0.2,
		"Spawned fragments must inherit the Resource and warning duration")
	var debris_size := fragment.debris_visual.texture.get_size() * fragment.debris_visual.scale
	_expect(is_equal_approx(maxf(debris_size.x, debris_size.y), config.debris_size)
		and is_equal_approx(fragment.impact_shape.shape.radius, config.shadow_radius),
		"Debris size and impact radius must follow their respective Resource values")
	_expect(fragment.falling_visual.position.is_equal_approx(config.fall_origin_offset)
		and is_equal_approx(fragment.falling_visual.scale.x, config.debris_start_scale)
		and is_equal_approx(fragment.shadow_visual.modulate.a, config.shadow_opacity),
		"Fragment visuals must use the configured starting offset, scale, and shadow opacity")
	_expect(fragment.global_position.is_equal_approx(player.global_position + Vector2(100, 0)),
		"Target selection must use configured probabilities, angle, and distances")
	var default_game := GameScene.instantiate() as Game
	root.add_child(default_game)
	_expect(default_game.player.get_node("CollisionShape2D").shape.size == DefaultConfig.player_size,
		"Custom collision shapes must not mutate another scene instance")
	_expect(default_game.round_timer.wait_time == 40.0 and DefaultConfig.player_max_health == 3,
		"Custom config must not mutate the default Resource")
	default_game.queue_free()
	await process_frame
	spawner.stop()
	await physics_frame
	var start := player.position
	Input.action_press(&"move_right")
	await _ticks(6)
	Input.action_release(&"move_right")
	_expect(absf(player.position.x - start.x - 30.0) < 0.01, "Movement must use configured speed")
	player.take_damage()
	_expect(is_equal_approx(hud.damage_flash.color.a, 0.7), "Damage flash must use configured opacity")
	var health_background := hud.health_bar.get_theme_stylebox(&"background") as StyleBoxFlat
	_expect(is_equal_approx(health_background.bg_color.a, 0.1), "Empty health bar must use configured opacity")
	await _ticks(7)
	_expect(hud.damage_flash.color.a > 0.2 and hud.damage_flash.color.a < 0.4,
		"Damage flash must use configured fade duration")
	await _ticks(5)
	_expect(game.state == Game.State.ESCAPING and hud.time_bar.max_value == 0.35,
		"Configured survival duration must trigger escape with the configured HUD duration")
	await _ticks(22)
	_expect(game.state == Game.State.LOST and is_zero_approx(hud.damage_flash.color.a),
		"Configured escape duration must trigger timeout failure")
	game.queue_free()
	await process_frame


func _test_player() -> void:
	var player := PlayerScene.instantiate() as Player
	root.add_child(player)
	var health_updates: Array[int] = []
	player.health_changed.connect(func(lives: int) -> void: health_updates.append(lives))
	player.reset(Vector2(240, 240))
	var shape: RectangleShape2D = player.get_node("CollisionShape2D").shape
	_expect(shape.size == DefaultConfig.player_size, "Player collision shape must match the configured size")
	_expect(player.health == 3, "Player must start with three lives")

	var movement := {
		&"move_left": [KEY_A, KEY_LEFT],
		&"move_right": [KEY_D, KEY_RIGHT],
		&"move_up": [KEY_W, KEY_UP],
		&"move_down": [KEY_S, KEY_DOWN],
	}
	for action in movement:
		var key := InputEventKey.new()
		key.physical_keycode = movement[action][0]
		_expect(InputMap.action_has_event(action, key), "%s must have a WASD binding" % action)
		key.physical_keycode = 0
		key.keycode = movement[action][1]
		_expect(InputMap.action_has_event(action, key), "%s must have an arrow-key binding" % action)

	await physics_frame
	var start := player.global_position
	player.set_active(true)
	Input.action_press(&"move_right")
	Input.action_press(&"move_down")
	await _ticks(24)
	Input.action_release(&"move_right")
	Input.action_release(&"move_down")
	var displacement := player.global_position - start
	_expect(is_equal_approx(displacement.x, displacement.y), "Diagonal movement must follow both axes")
	var expected_distance := DefaultConfig.player_speed * 24.0 / PHYSICS_FPS
	_expect(absf(displacement.length() - expected_distance) < 0.01,
		"Expected %.2f px in 24 ticks, got %.2f px" % [expected_distance, displacement.length()])

	for index in range(4):
		player.take_damage()
	_expect(health_updates == [3, 2, 1, 0], "Health signals must report each hit once and stop at zero")
	player.reset(Vector2(440, 300))
	_expect(player.health == 3 and player.position == Vector2(440, 300) and player.velocity == Vector2.ZERO,
		"Reset must restore lives, position, and velocity")
	player.queue_free()
	await process_frame


func _test_fragment() -> void:
	var player := PlayerScene.instantiate() as Player
	player.position = Vector2(300, 300)
	root.add_child(player)
	var victims: Array[Node2D] = []
	var fragment := _add_fragment(root, player.position)
	var edge_distance := player.config.player_size.x * 0.5 + fragment.impact_radius()
	fragment.hit.connect(func(body: Node2D) -> void: victims.append(body))
	_expect(is_equal_approx(fragment.warning_duration(), 0.85), "Warning duration must be 0.85 s")
	_expect(is_equal_approx(fragment.impact_radius(), 24.0), "Impact radius must match the current 48 px shadow")
	var start := fragment.falling_visual.global_position
	var start_offset := start - fragment.impact_shape.global_position
	_expect(start_offset.x > 0.0 and start_offset.y < 0.0,
		"Debris must start above and to the right of the impact center")
	var start_scale := fragment.falling_visual.scale.x
	_expect(start_scale > 0.0 and start_scale < 0.2, "Debris must start small")
	var shadow_scale := fragment.shadow_visual.scale.x
	_expect(shadow_scale < 0.0001 and fragment.shadow_visual.visible,
		"Shadow must start at zero size and grow visibly during the warning")
	await _ticks(40)
	_expect(victims.is_empty() and fragment.falling_visual.visible, "Warning must not deal damage")
	var remaining_distance := fragment.falling_visual.global_position.distance_to(fragment.impact_shape.global_position)
	_expect(remaining_distance > 1.0 and remaining_distance < start_offset.length(),
		"Debris must move toward the impact center before landing")
	_expect(fragment.falling_visual.scale.x > start_scale and fragment.falling_visual.scale.x < 1.0,
		"Debris must grow during its flight")
	_expect(fragment.shadow_visual.global_position.is_equal_approx(fragment.impact_shape.global_position)
		and fragment.shadow_visual.scale.x > shadow_scale, "Shadow must grow in place at the impact center")
	var tail := fragment.trail_visual.get_point_position(0)
	var head := fragment.trail_visual.get_point_position(1)
	_expect(head.is_equal_approx(fragment.falling_visual.position) and not tail.is_equal_approx(head)
		and tail.distance_to(fragment.to_local(start)) < head.distance_to(fragment.to_local(start))
		and fragment.trail_visual.modulate.a > 0.0, "The trail must extend behind the moving debris")

	# Move out before impact to check that the query uses the landing-time position.
	player.position.x += edge_distance + 2.0
	await _ticks(15)
	_expect(victims.is_empty() and fragment.warning_timer.is_stopped(), "Moving out during the warning must dodge the impact")
	_expect(fragment.falling_visual.global_position.is_equal_approx(fragment.impact_shape.global_position)
		and is_zero_approx(fragment.trail_visual.modulate.a),
		"Debris must reach the impact center and its trail must disappear on landing")
	var shadow_diameter := fragment.shadow_visual.get_rect().size * fragment.shadow_visual.scale
	var collision_diameter := Vector2.ONE * (fragment.impact_shape.shape as CircleShape2D).radius * 2.0
	_expect(shadow_diameter.is_equal_approx(collision_diameter), "Collision must match the shadow at full size")
	var shadow_color := fragment.shadow_visual.modulate
	var debris_color := fragment.debris_visual.modulate
	await _ticks(9)
	_expect(is_instance_valid(fragment) and fragment.falling_visual.visible
		and fragment.falling_visual.scale == Vector2.ONE
		and fragment.shadow_visual.modulate == shadow_color and fragment.debris_visual.modulate == debris_color,
		"Landed debris and shadow must hold at full size without fading")
	await _ticks(4)
	_expect(not is_instance_valid(fragment), "Landed debris must disappear after 0.25 s")

	fragment = _add_fragment(root, player.position - Vector2(edge_distance - 1.0, 0))
	var second_start_offset := fragment.falling_visual.global_position - fragment.impact_shape.global_position
	_expect(second_start_offset.is_equal_approx(start_offset),
		"Debris must start at the same offset from different impact centers")
	fragment.hit.connect(func(body: Node2D) -> void: victims.append(body))
	await _ticks(54)
	_expect(victims == [player], "The circle must hit an overlapping edge of the player once")
	await _ticks(30)
	_expect(victims.size() == 1, "Landed debris must not repeat damage")
	player.queue_free()
	await process_frame


func _test_round() -> void:
	var game := GameScene.instantiate() as Game
	root.add_child(game)
	var player := game.player
	var spawner := game.spawner
	var timer := game.round_timer
	var hud := game.hud
	var bounds := game.arena.play_bounds()
	_expect(game.state == Game.State.PLAYING and not hud.overlay.visible and hud.pause_button.visible,
		"Game must start playing immediately without a start screen")
	_expect(not timer.is_stopped() and not spawner.spawn_timer.is_stopped() and player.is_physics_processing(),
		"Auto-start must enable movement and start both timers")
	_expect(bounds == root.get_visible_rect(), "Default arena must fill the viewport")
	_expect(hud.get_node("ArenaHUD").get_rect() == bounds, "Floating HUD must align with the arena")
	_expect(timer.wait_time == 40.0 and spawner.spawn_timer.wait_time == 0.5, "Round and spawn timers must be 40 s and 0.5 s")
	_expect(hud.health_bar.max_value == 3 and hud.health_bar.value == 3, "HUD health bar must start full at three lives")
	_expect(hud.damage_flash.color == Color(1, 0, 0, 0), "Damage flash must start transparent red")
	_expect(hud.damage_flash.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Damage flash must not block input")

	await _ticks(34)
	var fragments := spawner.fragments
	_expect(fragments.get_child_count() == 1, "First warning must spawn after 0.5 s")
	if fragments.get_child_count() > 0:
		var fragment := fragments.get_child(0) as Fragment
		var pause_time := timer.time_left
		var pause_warning := fragment.warning_timer.time_left
		hud.pause_button.pressed.emit()
		await _ticks(30)
		_expect(game.state == Game.State.PAUSED and paused, "Pause button must pause the round")
		var pause_card: Panel = hud.get_node("RoundOverlay/Card")
		var enter_hint: Label = pause_card.get_node("EnterHint")
		_expect(hud.overlay.visible and hud.overlay_title.text == "已暂停" and hud.action_button.text == "继续游戏"
			and not hud.overlay_description.visible and not enter_hint.visible,
			"Pause card must show only its title and resume button")
		_expect(pause_card.size.y < enter_hint.get_rect().end.y
			and pause_card.get_rect().get_center().is_equal_approx(bounds.get_center()),
			"Pause card must be compact and centered")
		_expect(timer.time_left == pause_time and fragment.warning_timer.time_left == pause_warning,
			"Pause must freeze both round and fragment timers")
		hud.action_button.pressed.emit()
		_expect(game.state == Game.State.PLAYING and not paused, "Overlay button must resume the round")
	await _ticks(30)
	_expect(fragments.get_child_count() == 2, "The next warning must follow at the same interval")

	spawner.stop()
	_expect(hud.damage_flash.size == hud.get_viewport_rect().size, "Damage flash must cover the entire viewport")
	player.take_damage()
	_expect(hud.damage_flash.color.a == 0.5, "Damage must immediately flash at 50% opacity")
	await _ticks(15)
	_expect(absf(hud.damage_flash.color.a - 0.25) < 0.04, "Damage flash must fade linearly over 0.5 s")
	var paused_alpha := hud.damage_flash.color.a
	hud.pause_button.pressed.emit()
	await _ticks(15)
	_expect(hud.damage_flash.color.a == paused_alpha, "Pause must freeze the damage flash")
	hud.action_button.pressed.emit()
	player.take_damage()
	_expect(hud.damage_flash.color.a == 0.5, "Repeated damage must restart the flash at 50% opacity")
	await _ticks(31)
	_expect(is_zero_approx(hud.damage_flash.color.a), "Damage flash must be transparent after 0.5 s")
	player.reset(player.global_position)
	_expect(is_zero_approx(hud.damage_flash.color.a), "Restoring health must not trigger a damage flash")
	var east_limit := bounds.end.x - player.config.player_size.x * 0.5
	var wall_ticks := ceili((east_limit - player.position.x) / player.speed * PHYSICS_FPS) + 2
	Input.action_press(&"move_right")
	await _ticks(wall_ticks)
	Input.action_release(&"move_right")
	_expect(absf(player.position.x - east_limit) < 0.25, "The east wall must stop the player at the arena edge")

	for expected_health in [2, 1, 0]:
		var fragment := _add_fragment(fragments, player.global_position - Vector2(40, 0))
		fragment.hit.connect(spawner.player_hit.emit)
		await _ticks(54)
		_expect(player.health == expected_health, "Impact must reduce health to %d" % expected_health)
		_expect(hud.damage_flash.color.a > 0.4, "Fragment impacts, including lethal damage, must trigger the flash")
		_expect(hud.health_bar.value == expected_health, "HUD health bar must show %d remaining lives" % expected_health)
	_expect(game.state == Game.State.LOST and hud.overlay_title.text == "挑战失败", "Third impact must end the round")

	hud.action_button.pressed.emit()
	_expect(player.health == 3 and hud.health_bar.ratio == 1.0 and fragments.get_child_count() == 0 and player.position == game.arena.player_spawn.global_position,
		"Retry must reset the player and remove old fragments")
	_expect(is_zero_approx(hud.damage_flash.color.a), "Retry must clear any remaining damage flash")
	# Keep the real spawn and warning timers running while making this round deterministic.
	fragments.child_entered_tree.connect(func(fragment: Fragment) -> void: fragment.position = Vector2(200, 200))
	await _ticks(2340)
	_expect(game.state == Game.State.PLAYING and player.health == 3, "Round must still be active at 39 s")
	await _ticks(61)
	_expect(game.state == Game.State.ESCAPING and game.arena.safe_zone.visible and not hud.overlay.visible,
		"Surviving 40 s must reveal the safe zone without ending the round")
	_expect(hud.time_bar.max_value == 20.0 and game.escape_timer.time_left > 19.9,
		"Escape phase must start a fresh 20 s countdown")
	_expect(not spawner.spawn_timer.is_stopped(), "Fragments must keep spawning during escape")
	await _ticks(1140)
	_expect(game.state == Game.State.ESCAPING, "Player must still have a chance to escape at 19 s")
	await _ticks(61)
	_expect(game.state == Game.State.LOST and hud.time_label.text == "00.00" and not game.arena.safe_zone.visible,
		"Missing the safe zone for 20 s must fail the round and hide the zone")
	_expect(player.health == 3 and hud.overlay_description.is_visible_in_tree() and hud.overlay_description.text.contains("安全区"),
		"Escape timeout must fail even at full health and explain the reason")
	hud.action_button.pressed.emit()
	_expect(game.state == Game.State.PLAYING and not hud.overlay.visible and not game.arena.safe_zone.visible,
		"Retry after escape timeout must hide the zone and start a fresh survival phase")
	_expect(game.escape_timer.is_stopped() and hud.time_bar.max_value == 40.0,
		"Retry must stop the escape timer and restore the 40 s HUD")
	game.queue_free()
	await process_frame


func _test_escape() -> void:
	var game := GameScene.instantiate() as Game
	root.add_child(game)
	var player := game.player
	var hud := game.hud
	var spawner := game.spawner
	var zone := game.arena.safe_zone_bounds()
	var field := game.arena.play_bounds()
	_expect(zone.size.is_equal_approx(field.size * 0.15), "Safe zone width and height must each be 15% of the arena")
	_expect(is_equal_approx(zone.get_center().x, field.get_center().x) and zone.position.y == field.position.y,
		"Safe zone must sit at the top center of the playable area")
	_expect(not game.arena.safe_zone.visible, "Safe zone must be hidden before the escape phase")
	player.position = zone.get_center()
	await _ticks(2)
	_expect(game.state == Game.State.PLAYING, "Entering the future zone before 40 s must not win")
	player.reset(game.arena.player_spawn.global_position)
	# Other cases use the real 40 s timer; accelerate only setup for escape-specific checks.
	var pending_fragment := _add_fragment(spawner.fragments, Vector2(200, 200))
	game.round_timer.stop()
	game.round_timer.timeout.emit()
	_expect(pending_fragment.falling_visual.visible and not pending_fragment.warning_timer.is_stopped(),
		"Existing fragment warnings must continue across the survival-to-escape transition")
	await _ticks(34)
	_expect(spawner.fragments.get_child_count() > 0, "Escape must actually generate fragment warnings")
	var fragment := spawner.fragments.get_child(0) as Fragment
	var pause_warning := fragment.warning_timer.time_left
	var pause_time := game.escape_timer.time_left
	hud.pause_button.pressed.emit()
	await _ticks(30)
	_expect(game.state == Game.State.PAUSED and game.escape_timer.time_left == pause_time,
		"Pause must freeze the escape countdown")
	_expect(fragment.warning_timer.time_left == pause_warning, "Pause during escape must freeze fragment warnings")
	hud.action_button.pressed.emit()
	_expect(game.state == Game.State.ESCAPING and not paused, "Resume must restore the escape phase, not survival")
	spawner.stop()
	spawner.clear()
	fragment = _add_fragment(spawner.fragments, player.global_position)
	fragment.hit.connect(spawner.player_hit.emit)
	await _ticks(54)
	_expect(player.health == 2 and hud.damage_flash.color.a > 0.4,
		"Fragment impacts during escape must still deal damage and flash red")
	player.position = Vector2(zone.position.x - 1.0, zone.get_center().y)
	await _ticks(2)
	_expect(game.state == Game.State.ESCAPING, "Standing outside the safe zone must not win")
	player.position = game.arena.player_spawn.global_position
	var travel_ticks := ceili((player.position.y - zone.end.y) / player.speed * PHYSICS_FPS) + 2
	# Keep spawning active without random hits interrupting the movement check.
	spawner.fragments.child_entered_tree.connect(func(drop: Fragment) -> void: drop.position = Vector2(200, 200))
	spawner.start()
	Input.action_press(&"move_up")
	await _ticks(travel_ticks)
	Input.action_release(&"move_up")
	_expect(game.state == Game.State.WON and zone.has_point(player.global_position),
		"Moving into the safe zone before the deadline must immediately win")
	_expect(hud.overlay_title.text == "成功通关" and game.escape_timer.is_stopped() and spawner.spawn_timer.is_stopped(),
		"Successful escape must stop both the countdown and spawning")
	hud.action_button.pressed.emit()
	_expect(not game.arena.safe_zone.visible and game.state == Game.State.PLAYING,
		"Replay after successful escape must reset the safe zone")
	game.round_timer.stop()
	game.round_timer.timeout.emit()
	for index in range(3):
		spawner.player_hit.emit(player)
	_expect(game.state == Game.State.LOST and player.health == 0 and game.escape_timer.is_stopped(),
		"Lethal fragment damage during escape must fail the round")
	hud.action_button.pressed.emit()
	player.position = zone.get_center()
	game.round_timer.stop()
	game.round_timer.timeout.emit()
	_expect(game.state == Game.State.WON, "Already standing in the zone when it appears must count as arrival")
	game.queue_free()
	await process_frame


func _add_fragment(parent: Node, world_position: Vector2) -> Fragment:
	var fragment := FragmentScene.instantiate() as Fragment
	var canvas_parent := parent as Node2D
	fragment.position = canvas_parent.to_local(world_position) if canvas_parent else world_position
	parent.add_child(fragment)
	return fragment
