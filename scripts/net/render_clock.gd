class_name RenderClock
extends Node
## Qué tick de los rivales se está mostrando (spec §8). Es un solo valor por PC: con
## él se dibuja y con él se dispara, así que "lo que vi" es un número exacto.

static var current: RenderClock

var render_tick: float = 0.0

var _started: bool = false
## Cuántos ticks atrás llega el último estado, suavizado.
var _arrival_lag: float = 0.0


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


## Corre antes que las vistas y que la próxima lectura de entrada.
func _process(delta: float) -> void:
	var newest: int = _newest_common_tick()
	if newest < 0:
		_started = false
		return
	var now: float = NetworkTime.tick + NetworkTime.tick_factor
	var lag: float = now - newest
	if not _started:
		_started = true
		_arrival_lag = lag
		render_tick = now - lag - Balance.NETWORK.remote_interp_ticks
		return
	_arrival_lag = lerpf(_arrival_lag, lag, Balance.NETWORK.render_clock_gain)
	render_tick = advance(render_tick, now - _arrival_lag - Balance.NETWORK.remote_interp_ticks,
		delta * NetworkTime.tickrate, Balance.NETWORK.render_clock_gain)


## Avanza parejo con el tiempo y corrige de a poco: nunca retrocede y nunca corrige
## más de un tick por frame. Un desfase enorme (una pausa) se salta de una vez.
static func advance(from: float, target: float, step: float, gain: float) -> float:
	var error: float = target - (from + step)
	if absf(error) > Balance.NETWORK.state_history_ticks * 0.5:
		return target
	return from + step + clampf(error * gain, -step, 1.0)


## El más atrasado entre los rivales: así todos tienen dato en `render_tick`.
func _newest_common_tick() -> int:
	var result: int = -1
	var own_id: int = multiplayer.get_unique_id()
	for target: HitTarget in HitTarget.all(get_tree()):
		if target.owner_id == own_id or target.fixed_pose != null \
				or target.history.newest_tick() < 0:
			continue
		var newest: int = target.history.newest_tick()
		result = newest if result < 0 else mini(result, newest)
	return result
