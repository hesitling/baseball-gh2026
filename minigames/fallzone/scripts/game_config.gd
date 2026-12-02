class_name GameConfig
extends Resource
## Shared, read-only gameplay tuning. Duplicate this resource for a different ruleset.

@export_group("Round")
@export_range(0.1, 600.0, 0.1, "or_greater", "suffix:s") var survival_duration := 40.0
@export_range(0.1, 600.0, 0.1, "or_greater", "suffix:s") var escape_duration := 20.0

@export_group("Arena")
@export var arena_position := Vector2(40, 110)
@export var arena_size := Vector2(1760, 920)
@export_range(1.0, 200.0, 1.0, "or_greater", "suffix:px") var wall_thickness := 40.0
## Width and height as fractions of the playable area.
@export var safe_zone_size_ratio := Vector2(0.15, 0.15)

@export_group("Player")
@export_range(1.0, 2000.0, 1.0, "or_greater", "suffix:px/s") var player_speed := 475.0
@export_range(1, 10, 1, "or_greater") var player_max_health := 3
@export var player_size := Vector2(48, 48)

@export_group("Fragments")
@export_range(0.01, 10.0, 0.01, "or_greater", "suffix:s") var spawn_interval := 0.5
@export_range(0.01, 10.0, 0.01, "or_greater", "suffix:s") var warning_duration := 0.85
@export_range(1.0, 500.0, 1.0, "or_greater", "suffix:px") var impact_radius := 75.0
@export_range(0.0, 1.0, 0.01) var random_target_chance := 0.15
## Remaining probability targets the player's current position.
@export_range(0.0, 1.0, 0.01) var forward_target_chance := 0.4
@export_range(0.0, 3.14159, 0.01, "radians_as_degrees") var forward_angle_spread := 1.15
@export_range(0.0, 1000.0, 1.0, "or_greater", "suffix:px") var forward_distance_min := 110.0
@export_range(0.0, 1000.0, 1.0, "or_greater", "suffix:px") var forward_distance_max := 285.0

@export_group("HUD")
@export_range(0.01, 5.0, 0.01, "or_greater", "suffix:s") var damage_flash_duration := 0.5
@export_range(0.0, 1.0, 0.01) var damage_flash_opacity := 0.5
@export_range(0.0, 1.0, 0.01) var spent_health_opacity := 0.26
@export_range(0.0, 60.0, 0.1, "or_greater", "suffix:s") var time_warning_threshold := 10.0
