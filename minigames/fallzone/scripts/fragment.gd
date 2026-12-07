extends Node2D

const Config = preload("res://minigames/fallzone/scripts/game_config.gd")
const FRAGMENT_TEXTURES: Array[Texture2D] = [
	preload("res://minigames/fallzone/art/frag1.png"),
	preload("res://minigames/fallzone/art/frag2.png"),
	preload("res://minigames/fallzone/art/frag3.png"),
]

signal hit(body: Node2D)

@export var config: Config = preload("res://minigames/fallzone/resources/game_config.tres")

var _shadow_full_scale: Vector2

@onready var warning_timer: Timer = $WarningTimer
@onready var falling_visual: Node2D = $FallingVisual
@onready var debris_visual: Sprite2D = $FallingVisual/DebrisVisual
@onready var shadow_visual: Sprite2D = $Shadow
@onready var trail_visual: Line2D = $Trail
@onready var impact_area: Area2D = $ImpactArea
@onready var impact_shape: CollisionShape2D = $ImpactArea/CollisionShape2D


func warning_duration() -> float:
	return config.warning_duration


func impact_radius() -> float:
	return config.shadow_radius


func _ready() -> void:
	warning_timer.wait_time = config.warning_duration
	var shape := CircleShape2D.new()
	shape.radius = impact_radius()
	impact_shape.shape = shape
	_shadow_full_scale = Vector2.ONE * (shape.radius * 2.0) / shadow_visual.get_rect().size
	shadow_visual.modulate.a = config.shadow_opacity
	debris_visual.texture = FRAGMENT_TEXTURES.pick_random()
	var texture_size := debris_visual.texture.get_size()
	debris_visual.scale = Vector2.ONE * (config.debris_size / maxf(texture_size.x, texture_size.y))
	_update_falling_visual(0.0)
	warning_timer.start()


func _process(_delta: float) -> void:
	var progress := 1.0 - warning_timer.time_left / warning_timer.wait_time
	_update_falling_visual(clampf(progress, 0.0, 1.0))


func _update_falling_visual(progress: float) -> void:
	var impact_center := to_local(impact_shape.global_position)
	var origin := impact_center + config.fall_origin_offset
	var debris_scale := lerpf(config.debris_start_scale, 1.0, progress)
	falling_visual.position = origin.lerp(impact_center, ease(progress, config.fall_easing))
	falling_visual.scale = Vector2.ONE * debris_scale
	shadow_visual.scale = _shadow_full_scale * progress

	var head := falling_visual.position
	var tail := head.move_toward(origin, config.trail_length * debris_scale)
	trail_visual.set_point_position(0, tail)
	trail_visual.set_point_position(1, head)
	trail_visual.width = config.debris_size * config.trail_width_ratio * debris_scale
	trail_visual.modulate.a = 1.0 - smoothstep(config.trail_fade_start, 1.0, progress)


func cancel_if_pending() -> void:
	if not warning_timer.is_stopped():
		warning_timer.stop()
		hide()
		queue_free()


func _on_warning_elapsed() -> void:
	set_process(false)
	_update_falling_visual(1.0)
	get_tree().create_timer(config.impact_hold_duration, false).timeout.connect(queue_free)

	# Query the current physics positions once, on the physics timer's timeout.
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = impact_shape.shape
	query.transform = impact_shape.global_transform
	query.collision_mask = impact_area.collision_mask
	var already_hit: Dictionary[Node2D, bool] = {}
	for result in get_world_2d().direct_space_state.intersect_shape(query):
		if already_hit.has(result.collider):
			continue
		already_hit[result.collider] = true
		hit.emit(result.collider)
