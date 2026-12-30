class_name MatchConfig
extends Resource
## Reglas de la partida 2v2 (match.csv).
## Generado desde los CSV por tools/import_balance.gd. No editar los .tres a mano.

@export var rounds_to_win: int = 0  ## rondas
@export var prep_time: float = 0.0  ## s
@export var round_end_time: float = 0.0  ## s
@export var match_end_time: float = 0.0  ## s
@export var closing_enabled: bool = false  ## 0/1
@export var reveal_time: float = 0.0  ## s
@export var closing_time: float = 0.0  ## s
@export var closing_end_time: float = 0.0  ## s
@export var closing_start_radius: float = 0.0  ## m
@export var closing_end_radius: float = 0.0  ## m
@export var closing_damage: float = 0.0  ## hp/s
@export var attrition_time: float = 0.0  ## s
@export var original_reveal_time: float = 0.0  ## s
@export var original_attrition_time: float = 0.0  ## s
@export var attrition_damage: float = 0.0  ## hp/s
@export var attrition_pause: float = 0.0  ## s
@export var kill_refund_enabled: bool = false  ## 0/1
@export var vaquita_enabled: bool = false  ## 0/1
@export var vaquita_announce_time: float = 0.0  ## s
@export var vaquita_time: float = 0.0  ## s
@export var vaquita_health: float = 0.0  ## hp
@export var vaquita_heal: float = 0.0  ## hp
@export var vaquita_heal_cap: float = 0.0  ## hp
@export var event_lead_ticks: int = 0  ## ticks
