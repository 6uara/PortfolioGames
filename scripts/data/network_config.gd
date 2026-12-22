class_name NetworkConfig
extends Resource
## Números de red y de medición (network.csv).
## Generado desde los CSV por tools/import_balance.gd. No editar los .tres a mano.

@export var tickrate: int = 0  ## ticks/s
@export var remote_interp_ticks: int = 0  ## ticks
@export var max_rewind_ms: float = 0.0  ## ms
@export var debuff_delay_ticks: int = 0  ## ticks
@export var correction_event_m: float = 0.0  ## m
@export var correction_clear_m: float = 0.0  ## m
@export var target_rtt_ms: float = 0.0  ## ms
@export var bench_base_rtt_ms: float = 0.0  ## ms
@export var bench_jitter_ms: float = 0.0  ## ms
@export var sim_loss_percent: float = 0.0  ## %
@export var state_history_ticks: int = 0  ## ticks
@export var near_debuff_window_s: float = 0.0  ## s
@export var render_clock_gain: float = 0.0  ## x
@export var final_state_delay_ticks: int = 0  ## ticks
