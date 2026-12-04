extends Node2D

const Arena = preload("res://minigames/fallzone/scripts/arena.gd")
const FragmentSpawner = preload("res://minigames/fallzone/scripts/fragment_spawner.gd")
const Player = preload("res://minigames/fallzone/scripts/player.gd")
const HUD = preload("res://minigames/fallzone/scripts/hud.gd")
const Config = preload("res://minigames/fallzone/scripts/game_config.gd")
const RoundState = preload("res://minigames/fallzone/scripts/fall_zone_round_state.gd")
const State = RoundState.State

@export var config: Config = preload("res://minigames/fallzone/resources/game_config.tres")

var _round_state := RoundState.new()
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
	hud.configure(round_timer.wait_time, player.max_health)
	hud.update_time(round_timer.wait_time)
	hud.show_overlay("坠落区", "躲避碎片 %s 秒后，在 %s 秒内抵达顶部安全区。" % [round_timer.wait_time, escape_timer.wait_time], "开始游戏")
	player.reset(arena.player_spawn.global_position)


func _process(_delta: float) -> void:
	if state == State.PLAYING:
		hud.update_time(round_timer.time_left)
	elif state == State.ESCAPING:
		hud.update_time(escape_timer.time_left)


func _physics_process(_delta: float) -> void:
	if state == State.ESCAPING:
		_try_escape()


func _on_action_requested() -> void:
	match state:
		State.READY, State.WON, State.LOST:
			_start_round()
		State.PAUSED:
			if _round_state.resume():
				get_tree().paused = false
				hud.hide_overlay()


func _start_round() -> void:
	if not _round_state.start():
		return
	escape_timer.stop()
	arena.safe_zone.hide()
	hud.set_phase(round_timer.wait_time, false)
	spawner.clear()
	player.reset(arena.player_spawn.global_position)
	player.set_active(true)
	round_timer.start()
	spawner.start()
	hud.update_time(round_timer.time_left)
	hud.hide_overlay()


func _on_pause_requested() -> void:
	match state:
		State.PLAYING, State.ESCAPING:
			if _round_state.pause():
				get_tree().paused = true
				hud.show_overlay("已暂停", "继续后，倒计时和碎片预警将恢复。", "继续游戏", &"secondary")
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
	hud.update_health(lives)
	if lives > 0 or (state != State.PLAYING and state != State.ESCAPING):
		return
	var time_left := round_timer.time_left if state == State.PLAYING else escape_timer.time_left
	var survived := round_timer.wait_time - time_left
	if state == State.ESCAPING:
		survived += escape_timer.wait_time
	_finish_round(State.LOST, time_left)
	hud.show_overlay("挑战失败", "已存活 %.1f 秒，生命耗尽。" % survived, "再试一次", &"error")


func _on_round_timeout() -> void:
	if not _round_state.begin_escape():
		return
	arena.safe_zone.show()
	escape_timer.start()
	hud.set_phase(escape_timer.wait_time, true)
	hud.update_time(escape_timer.time_left)
	_try_escape()


func _try_escape() -> bool:
	if not arena.safe_zone_bounds().has_point(player.global_position):
		return false
	_finish_round(State.WON, escape_timer.time_left)
	hud.show_overlay("成功通关", "成功抵达安全区，剩余 %d 点生命。" % player.health, "再玩一次", &"tertiary")
	return true


func _on_escape_timeout() -> void:
	if state != State.ESCAPING or _try_escape():
		return
	arena.safe_zone.hide()
	_finish_round(State.LOST, 0.0)
	hud.show_overlay("挑战失败", "未能在 %s 秒内抵达安全区。" % escape_timer.wait_time, "再试一次", &"error")


func _finish_round(result: State, time_left: float) -> void:
	if not _round_state.finish(result):
		return
	player.set_active(false)
	spawner.stop()
	round_timer.stop()
	escape_timer.stop()
	hud.update_time(time_left)
