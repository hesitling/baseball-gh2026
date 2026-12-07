class_name GameConfig
extends Resource
## Shared, read-only gameplay tuning. Duplicate this resource for a different ruleset.

@export_group("Round")
@export_range(0.1, 600.0, 0.1, "or_greater", "suffix:s") var survival_duration := 40.0
@export_range(0.1, 600.0, 0.1, "or_greater", "suffix:s") var escape_duration := 20.0

@export_group("Arena")
@export var arena_position := Vector2.ZERO
## Leave at zero to fill the viewport.
@export var arena_size := Vector2.ZERO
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
## Radius shared by the fully grown shadow and the impact collision.
@export_range(1.0, 500.0, 1.0, "or_greater", "suffix:px") var shadow_radius := 24.0
@export_range(0.0, 1.0, 0.01) var random_target_chance := 0.15
## Remaining probability targets the player's current position.
@export_range(0.0, 1.0, 0.01) var forward_target_chance := 0.4
@export_range(0.0, 3.14159, 0.01, "radians_as_degrees") var forward_angle_spread := 1.15
@export_range(0.0, 1000.0, 1.0, "or_greater", "suffix:px") var forward_distance_min := 110.0
@export_range(0.0, 1000.0, 1.0, "or_greater", "suffix:px") var forward_distance_max := 285.0

@export_group("Fragment Visuals")
## Longest side of the debris sprite at full size, including transparent padding.
@export_range(2.0, 1000.0, 1.0, "or_greater", "suffix:px") var debris_size := 150.0
## Starting position relative to the impact center, in game coordinates.
@export var fall_origin_offset := Vector2(240.0, -180.0)
@export_range(0.01, 1.0, 0.01) var debris_start_scale := 0.16
@export_range(0.01, 5.0, 0.01, "or_greater") var fall_easing := 1.35
@export_range(0.0, 1.0, 0.01) var shadow_opacity := 0.6431373
@export_range(0.0, 1000.0, 1.0, "or_greater", "suffix:px") var trail_length := 130.0
## Full-size trail width as a fraction of debris_size.
@export_range(0.0, 1.0, 0.01) var trail_width_ratio := 0.08
## Normalized flight progress at which the trail starts fading.
@export_range(0.0, 0.99, 0.01) var trail_fade_start := 0.9
@export_range(0.01, 5.0, 0.01, "or_greater", "suffix:s") var impact_hold_duration := 0.25

@export_group("HUD")
@export_range(0.01, 5.0, 0.01, "or_greater", "suffix:s") var damage_flash_duration := 0.5
@export_range(0.0, 1.0, 0.01) var damage_flash_opacity := 0.5
@export_range(0.0, 1.0, 0.01) var spent_health_opacity := 0.26
@export_range(0.0, 60.0, 0.1, "or_greater", "suffix:s") var time_warning_threshold := 10.0


## Compatibility with resources saved before debris_size was introduced.
var impact_radius: float:
	get:
		return debris_size * 0.5
	set(value):
		debris_size = value * 2.0
