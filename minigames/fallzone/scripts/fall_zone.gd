extends MinigameSession

const Arena = preload("res://minigames/fallzone/scripts/arena.gd")
const FragmentSpawner = preload("res://minigames/fallzone/scripts/fragment_spawner.gd")
const Fragment = preload("res://minigames/fallzone/scripts/fragment.gd")
const Player = preload("res://minigames/fallzone/scripts/player.gd")
const HUD = preload("res://minigames/fallzone/scripts/hud.gd")
const Config = preload("res://minigames/fallzone/scripts/game_config.gd")
const RoundState = preload("res://minigames/fallzone/scripts/fall_zone_round_state.gd")
const Presenter = preload("res://minigames/fallzone/scripts/fall_zone_presenter.gd")
const State = RoundState.State
const FAILURE_RESTART_DELAY := 4.0

@export var config: Config = preload("res://minigames/fallzone/resources/game_config.tres")

var _round_state := RoundState.new()
var _failure_restart_pending := false
var _presenter := Presenter.new()
var state:
	get:
		return _round_state.state

@onready var arena: Arena = $Arena
@onready var spawner: FragmentSpawner = arena.fragment_spawner
@onready var player: Player = $Player
@onready var round_timer: Timer = $RoundTimer
@onready var escape_timer: Timer = $EscapeTimer
@onready var hud: HUD = $Interface/HUD


func _enter_tree() -> void:
	$Arena.config = config
	$Player.config = config
	$Interface/HUD.config = config


func _ready() -> void:
	round_timer.wait_time = config.survival_duration
	escape_timer.wait_time = config.escape_duration
	spawner.drop_due.connect(_on_drop_due)
	spawner.player_hit.connect(_on_fragment_hit)
	_presenter.setup(hud)
	hud.set_arena_bounds(arena.play_bounds())
	if config.arena_size == Vector2.ZERO:
		get_viewport().size_changed.connect(_on_viewport_size_changed)
	_start_round()


func _on_viewport_size_changed() -> void:
	arena.layout()
	var bounds := arena.play_bounds()
	hud.set_arena_bounds(bounds)
	var player_margin := config.player_size * 0.5
	player.global_position = player.global_position.clamp(bounds.position + player_margin, bounds.end - player_margin)
	for fragment: Fragment in spawner.fragments.get_children():
		var fragment_bounds := bounds.grow(-fragment.impact_radius())
		fragment.global_position = fragment.global_position.clamp(fragment_bounds.position, fragment_bounds.end)


func _process(_delta: float) -> void:
	if state == State.PLAYING:
		_presenter.update_time(round_timer.time_left)
	elif state == State.ESCAPING:
		_presenter.update_time(escape_timer.time_left)


func _physics_process(_delta: float) -> void:
	if state == State.ESCAPING:
		_try_escape()


func _on_action_requested() -> void:
	match state:
		State.READY, State.WON, State.LOST:
			_failure_restart_pending = false
			_start_round()
		State.PAUSED:
			if _round_state.resume():
				get_tree().paused = false
				_presenter.hide_overlay()


func _start_round() -> void:
	if not _round_state.start():
		return
	reset_completion()
	escape_timer.stop()
	arena.safe_zone.hide()
	_presenter.show_playing(round_timer.wait_time, player.max_health)
	spawner.clear()
	player.reset(arena.player_spawn.global_position)
	player.set_active(true)
	round_timer.start()
	spawner.start()
	_presenter.update_time(round_timer.time_left)


func _on_pause_requested() -> void:
	match state:
		State.PLAYING, State.ESCAPING:
			if _round_state.pause():
				get_tree().paused = true
				_presenter.show_paused()
		State.PAUSED:
			_on_action_requested()


func _on_drop_due() -> void:
	if state == State.PLAYING or state == State.ESCAPING:
		var time_left := escape_timer.time_left
		if state == State.PLAYING:
			time_left = round_timer.time_left + escape_timer.wait_time
		spawner.spawn(arena.play_bounds(), player.global_position, player.facing, time_left)


func _on_fragment_hit(body: Node2D) -> void:
	if (state == State.PLAYING or state == State.ESCAPING) and body == player:
		player.take_damage()


func _on_health_changed(lives: int) -> void:
	_presenter.update_health(lives)
	if lives > 0 or (state != State.PLAYING and state != State.ESCAPING):
		return
	var time_left := round_timer.time_left if state == State.PLAYING else escape_timer.time_left
	var survived := round_timer.wait_time - time_left
	if state == State.ESCAPING:
		survived += escape_timer.wait_time
	_finish_round(State.LOST, time_left)
	_presenter.show_lost("已存活 %.1f 秒，生命耗尽。" % survived, time_left)
	_schedule_failure_restart()


func _schedule_failure_restart() -> void:
	if _failure_restart_pending:
		return
	_failure_restart_pending = true
	await get_tree().create_timer(FAILURE_RESTART_DELAY).timeout
	if not is_inside_tree():
		return
	if _failure_restart_pending and state == State.LOST:
		_failure_restart_pending = false
		_start_round()


func _on_round_timeout() -> void:
	if not _round_state.begin_escape():
		return
	arena.safe_zone.show()
	escape_timer.start()
	_presenter.show_escaping(escape_timer.wait_time)
	_presenter.update_time(escape_timer.time_left)
	_try_escape()


func _try_escape() -> bool:
	if not arena.safe_zone_bounds().has_point(player.global_position):
		return false
	_finish_round(State.WON, escape_timer.time_left)
	_presenter.show_won(player.health, escape_timer.time_left)
	report_completed()
	return true


func _on_escape_timeout() -> void:
	if state != State.ESCAPING or _try_escape():
		return
	arena.safe_zone.hide()
	_finish_round(State.LOST, 0.0)
	_presenter.show_lost("未能在 %s 秒内抵达安全区。" % escape_timer.wait_time, 0.0)
	_schedule_failure_restart()


func _finish_round(result: State, time_left: float) -> void:
	if not _round_state.finish(result):
		return
	player.set_active(false)
	spawner.stop()
	round_timer.stop()
	escape_timer.stop()
	_presenter.update_time(time_left)
