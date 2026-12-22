class_name StatusSim
extends Node
## Lento y Aturdido. Guardan ticks de inicio y fin: nunca un temporizador.

const SLOW: int = 0
const STUN: int = 1
const NAMES: Array[String] = ["slow", "stun"]

# --- Estado registrado (spec §4). El intervalo es [inicio, fin) ---
var slow_start_tick: int = -1
var slow_end_tick: int = -1
var stun_start_tick: int = -1
var stun_end_tick: int = -1


func reset_state() -> void:
	slow_start_tick = -1
	slow_end_tick = -1
	stun_start_tick = -1
	stun_end_tick = -1


static func config(kind: int) -> StatusConfig:
	return Balance.STUN if kind == STUN else Balance.SLOW


static func duration_ticks(kind: int) -> int:
	return roundi(config(kind).duration_s * Balance.NETWORK.tickrate)


## El mismo estado no se acumula: queda el que termina más tarde.
func apply(kind: int, start_tick: int) -> void:
	var end_tick: int = start_tick + duration_ticks(kind)
	if kind == SLOW and end_tick > slow_end_tick:
		slow_start_tick = start_tick
		slow_end_tick = end_tick
	elif kind == STUN and end_tick > stun_end_tick:
		stun_start_tick = start_tick
		stun_end_tick = end_tick


func is_slowed(tick: int) -> bool:
	return tick >= slow_start_tick and tick < slow_end_tick


func is_stunned(tick: int) -> bool:
	return tick >= stun_start_tick and tick < stun_end_tick


func speed_multiplier(tick: int) -> float:
	return Balance.SLOW.speed_multiplier if is_slowed(tick) else 1.0


## Tick de inicio del último debuff, para separar correcciones en las métricas.
func latest_start_tick() -> int:
	return maxi(slow_start_tick, stun_start_tick)
