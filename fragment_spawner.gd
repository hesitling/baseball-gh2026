extends Node2D

const Fragment = preload("res://fragment.gd")

signal drop_due
signal player_hit(body: Node2D)

@export var fragment_scene: PackedScene

@onready var spawn_timer: Timer = $SpawnTimer
@onready var fragments: Node2D = $Fragments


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
	if fragment.warning_duration() > time_left:
		fragment.free()
		return

	var radius := fragment.impact_radius()
	var allowed := bounds.grow(-radius)
	var center := target
	var choice := randf()
	if choice < 0.15:
		center = Vector2(randf_range(allowed.position.x, allowed.end.x),
			randf_range(allowed.position.y, allowed.end.y))
	elif choice < 0.55:
		var angle := heading.angle() + randf_range(-1.15, 1.15)
		center += Vector2.from_angle(angle) * randf_range(110.0, 285.0)

	fragment.position = fragments.to_local(center.clamp(allowed.position, allowed.end))
	fragment.hit.connect(player_hit.emit)
	fragments.add_child(fragment)


func _on_spawn_timer_timeout() -> void:
	drop_due.emit()
