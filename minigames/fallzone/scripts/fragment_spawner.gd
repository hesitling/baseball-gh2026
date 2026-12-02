extends Node2D

const Fragment = preload("res://minigames/fallzone/scripts/fragment.gd")
const Config = preload("res://minigames/fallzone/scripts/game_config.gd")

signal drop_due
signal player_hit(body: Node2D)

@export var config: Config = preload("res://minigames/fallzone/resources/game_config.tres")
@export var fragment_scene: PackedScene

@onready var spawn_timer: Timer = $SpawnTimer
@onready var fragments: Node2D = $Fragments


func _ready() -> void:
	spawn_timer.wait_time = config.spawn_interval


func start() -> void:
	spawn_timer.start()


func stop() -> void:
	spawn_timer.stop()
	for fragment: Fragment in fragments.get_children():
		fragment.cancel_if_pending()


func clear() -> void:
	for fragment: Fragment in fragments.get_children():
		fragments.remove_child(fragment)
		fragment.queue_free()


func spawn(bounds: Rect2, target: Vector2, heading: Vector2, time_left: float) -> void:
	var fragment := fragment_scene.instantiate() as Fragment
	fragment.config = config
	if fragment.warning_duration() > time_left:
		fragment.free()
		return

	var radius := fragment.impact_radius()
	var allowed := bounds.grow(-radius)
	var center := target
	var choice := randf()
	if choice < config.random_target_chance:
		center = Vector2(randf_range(allowed.position.x, allowed.end.x),
			randf_range(allowed.position.y, allowed.end.y))
	elif choice < config.random_target_chance + config.forward_target_chance:
		var angle := heading.angle() + randf_range(-config.forward_angle_spread, config.forward_angle_spread)
		center += Vector2.from_angle(angle) * randf_range(config.forward_distance_min, config.forward_distance_max)

	fragment.position = fragments.to_local(center.clamp(allowed.position, allowed.end))
	fragment.hit.connect(player_hit.emit)
	fragments.add_child(fragment)


func _on_spawn_timer_timeout() -> void:
	drop_due.emit()
