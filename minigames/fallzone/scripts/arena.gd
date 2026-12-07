extends Node2D

const Config = preload("res://minigames/fallzone/scripts/game_config.gd")

@export var config: Config = preload("res://minigames/fallzone/resources/game_config.tres")

var field_size := Vector2.ZERO

@onready var player_spawn: Marker2D = $PlayerSpawn
@onready var fragment_spawner = $FragmentSpawner
@onready var safe_zone: Control = $SafeZone


func _enter_tree() -> void:
	position = config.arena_position
	$FragmentSpawner.config = config


func _ready() -> void:
	layout()


func layout() -> void:
	field_size = config.arena_size
	if field_size == Vector2.ZERO:
		field_size = get_viewport_rect().size - position
	$Floor.scale = field_size / $Floor.texture.get_size()
	player_spawn.position = field_size * 0.5
	var thickness := config.wall_thickness
	_configure_wall($Walls/North, Vector2(field_size.x * 0.5, -thickness * 0.5),
		Vector2(field_size.x + thickness * 2.0, thickness))
	_configure_wall($Walls/South, Vector2(field_size.x * 0.5, field_size.y + thickness * 0.5),
		Vector2(field_size.x + thickness * 2.0, thickness))
	_configure_wall($Walls/West, Vector2(-thickness * 0.5, field_size.y * 0.5),
		Vector2(thickness, field_size.y))
	_configure_wall($Walls/East, Vector2(field_size.x + thickness * 0.5, field_size.y * 0.5),
		Vector2(thickness, field_size.y))
	safe_zone.size = field_size * config.safe_zone_size_ratio
	safe_zone.position = Vector2((field_size.x - safe_zone.size.x) * 0.5, 0.0)


func _configure_wall(wall: CollisionShape2D, center: Vector2, dimensions: Vector2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = dimensions
	wall.shape = shape
	wall.position = center


func safe_zone_bounds() -> Rect2:
	return safe_zone.get_global_rect()


func play_bounds() -> Rect2:
	return Rect2(to_global(Vector2.ZERO), field_size)
