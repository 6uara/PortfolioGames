class_name WeaponConfig
extends Resource
## Un arma: una columna de weapons.csv.
## Generado desde los CSV por tools/import_balance.gd. No editar los .tres a mano.

@export var damage: float = 0.0  ## hp
@export var headshot_multiplier: float = 0.0  ## x
@export var fire_rate: float = 0.0  ## disparos/s
@export var automatic: bool = false  ## 0/1
@export var magazine_size: int = 0  ## balas
@export var reload_time: float = 0.0  ## s
@export var max_distance: float = 0.0  ## m
@export var spread_degrees: float = 0.0  ## grados
