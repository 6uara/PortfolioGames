class_name RoundSchedule
extends RefCounted
## Las últimas rondas anunciadas. Es entrada de la simulación, igual que TickEvents:
## se consulta por tick, nunca por "ahora". Sin rondas = calentamiento con reaparición.

## Alcanza para re-simular el cambio de una ronda a la siguiente.
const _KEEP: int = 3

var _plans: Array[RoundPlan] = []


func clear() -> void:
	_plans.clear()


## Agrega la ronda, o reemplaza la que ya estaba con ese id.
func put(plan: RoundPlan) -> void:
	for i: int in _plans.size():
		if _plans[i].id == plan.id:
			_plans[i] = plan
			return
	_plans.append(plan)
	if _plans.size() > _KEEP:
		_plans.pop_front()


func latest() -> RoundPlan:
	return null if _plans.is_empty() else _plans[-1]


## La ronda que corresponde a ese tick, o null si es calentamiento.
func at(tick: int) -> RoundPlan:
	for i: int in range(_plans.size() - 1, -1, -1):
		if tick >= _plans[i].prep_tick:
			return _plans[i]
	return null
