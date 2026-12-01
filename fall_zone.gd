extends Node2D

const Arena = preload("res://arena.gd")
const FragmentSpawner = preload("res://fragment_spawner.gd")
const Player = preload("res://player.gd")
const HUD = preload("res://hud.gd")

enum State { READY, PLAYING, PAUSED, WON, LOST }

var state := State.READY

@onready var arena: Arena = $Arena
@onready var spawner: FragmentSpawner = arena.fragment_spawner
@onready var player: Player = $Player
@onready var round_timer: Timer = $RoundTimer
@onready var hud: HUD = $Interface/HUD


func _ready() -> void:
	spawner.drop_due.connect(_on_drop_due)
	spawner.player_hit.connect(_on_fragment_hit)
	hud.configure(round_timer.wait_time, player.max_health)
	hud.update_time(round_timer.wait_time)
	hud.show_overlay("坠落区", "红圈扩满时碎片落地，撑过 %s 秒即可通关。" % round_timer.wait_time, "开始游戏")
	player.reset(arena.player_spawn.global_position)


func _process(_delta: float) -> void:
	if state == State.PLAYING:
		hud.update_time(round_timer.time_left)


func _on_action_requested() -> void:
	match state:
		State.READY, State.WON, State.LOST:
			_start_round()
		State.PAUSED:
			_on_pause_requested()


func _start_round() -> void:
	spawner.clear()
	player.reset(arena.player_spawn.global_position)
	state = State.PLAYING
	player.set_active(true)
	round_timer.start()
	spawner.start()
	hud.update_time(round_timer.time_left)
	hud.hide_overlay()


func _on_pause_requested() -> void:
	match state:
		State.PLAYING:
			state = State.PAUSED
			get_tree().paused = true
			hud.show_overlay("已暂停", "继续后，倒计时和碎片预警将恢复。", "继续游戏", &"secondary")
		State.PAUSED:
			get_tree().paused = false
			state = State.PLAYING
			hud.hide_overlay()


func _on_drop_due() -> void:
	spawner.spawn(arena.play_bounds(), player.global_position, player.facing, round_timer.time_left)


func _on_fragment_hit(body: Node2D) -> void:
	if state == State.PLAYING and body == player:
		player.take_damage()


func _on_health_changed(lives: int) -> void:
	hud.update_health(lives)
	if state != State.PLAYING or lives > 0:
		return
	var survived := round_timer.wait_time - round_timer.time_left
	_finish_round(State.LOST, round_timer.time_left)
	hud.show_overlay("挑战失败", "已存活 %.1f / %s 秒" % [survived, round_timer.wait_time], "再试一次", &"error")


func _on_round_timeout() -> void:
	_finish_round(State.WON, 0.0)
	hud.show_overlay("成功通关", "撑过了 %s 秒，剩余 %d 点生命。" % [round_timer.wait_time, player.health], "再玩一次", &"tertiary")


func _finish_round(result: State, time_left: float) -> void:
	state = result
	player.set_active(false)
	spawner.stop()
	round_timer.stop()
	hud.update_time(time_left)
