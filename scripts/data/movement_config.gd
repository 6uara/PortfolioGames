class_name MovementConfig
extends Resource
## Números del movimiento base (movement.csv).
## Generado desde los CSV por tools/import_balance.gd. No editar los .tres a mano.

@export var base_move_speed: float = 0.0  ## m/s
@export var acceleration: float = 0.0  ## m/s2
@export var friction: float = 0.0  ## m/s2
@export var jump_velocity: float = 0.0  ## m/s
@export var gravity: float = 0.0  ## m/s2
@export var air_control: float = 0.0  ## m/s2
@export var fall_gravity_scale: float = 0.0  ## x
@export var jump_cut_multiplier: float = 0.0  ## x
@export var coyote_time: float = 0.0  ## s
@export var jump_buffer_time: float = 0.0  ## s
@export var slide_boost: float = 0.0  ## m/s
@export var slide_friction: float = 0.0  ## m/s2
@export var slide_min_speed: float = 0.0  ## m/s
@export var slide_turn_rate: float = 0.0  ## rad/s
@export var slope_accel_scale: float = 0.0  ## x
@export var slide_head_drop: float = 0.0  ## m
@export var head_rest_height: float = 0.0  ## m
@export var head_height_time: float = 0.0  ## s
@export var dash_speed: float = 0.0  ## m/s
@export var dash_duration: float = 0.0  ## s
@export var dash_charges_max: int = 0  ## cargas
@export var dash_cooldown: float = 0.0  ## s
@export var dash_exit_speed_fraction: float = 0.0  ## x
@export var mantle_reach: float = 0.0  ## m
@export var mantle_chest_height: float = 0.0  ## m
@export var mantle_clear_height: float = 0.0  ## m
@export var mantle_boost: float = 0.0  ## m/s
@export var mantle_max_rise_speed: float = 0.0  ## m/s
@export var dash_wall_stop_dot: float = 0.0  ## x
