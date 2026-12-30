class_name RoundPlan
extends RefCounted
## Una ronda como fechas en ticks. Lo anuncia el servidor con anticipación, así todas
## las PCs la empiezan en el mismo tick y re-simular el pasado da lo mismo.

const NOT_YET: int = -1
const FIELDS: int = 5

## Único en la sesión. Una ronda que se repite tiene otro id y el mismo `number`.
var id: int = 0
var number: int = 1
## Todos aparecen con vida completa, quietos, y eligen arma.
var prep_tick: int = 0
## Empieza la pelea. De acá se cuentan las fases.
var live_tick: int = 0
## Desde acá nadie más recibe daño. NOT_YET mientras no se decidió.
var end_tick: int = NOT_YET


static func create(p_id: int, p_number: int, p_prep_tick: int, config: MatchConfig) -> RoundPlan:
	var plan := RoundPlan.new()
	plan.id = p_id
	plan.number = p_number
	plan.prep_tick = p_prep_tick
	plan.live_tick = p_prep_tick + roundi(config.prep_time * Balance.NETWORK.tickrate)
	return plan


func is_prep(tick: int) -> bool:
	return tick >= prep_tick and tick < live_tick


func is_over(tick: int) -> bool:
	return end_tick != NOT_YET and tick >= end_tick


## Se puede hacer y recibir daño.
func is_live(tick: int) -> bool:
	return tick >= live_tick and not is_over(tick)


## Segundos de pelea. Negativo en la preparación.
func elapsed(tick: float) -> float:
	return (tick - live_tick) / float(Balance.NETWORK.tickrate)


func to_ints() -> PackedInt32Array:
	return PackedInt32Array([id, number, prep_tick, live_tick, end_tick])


static func from_ints(data: PackedInt32Array) -> RoundPlan:
	var plan := RoundPlan.new()
	plan.id = data[0]
	plan.number = data[1]
	plan.prep_tick = data[2]
	plan.live_tick = data[3]
	plan.end_tick = data[4]
	return plan
