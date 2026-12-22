class_name TickEvents
extends RefCounted
## Cosas que le pasan a un jugador desde afuera (daño, debuffs), agendadas por tick.
##
## No es estado: es entrada que decide el servidor. Como queda guardada con su tick,
## re-simular el pasado vuelve a aplicarla igual, y un daño nunca se pierde ni se
## aplica dos veces. El cursor `events_tick` del jugador sí es estado registrado.

enum Kind { DAMAGE, STATUS, NUDGE }


class Entry:
	extends RefCounted
	var tick: int = 0
	var kind: Kind = Kind.DAMAGE
	## Daño, tipo de estado o metros, según `kind`.
	var value: float = 0.0


	func _init(p_tick: int, p_kind: Kind, p_value: float) -> void:
		tick = p_tick
		kind = p_kind
		value = p_value


var _entries: Array[Entry] = []


func add(tick: int, kind: Kind, value: float) -> void:
	_entries.append(Entry.new(tick, kind, value))


## Lo que toca aplicar en `tick` si ya se aplicó todo hasta `applied_through`.
func due(applied_through: int, tick: int) -> Array[Entry]:
	var result: Array[Entry] = []
	for entry: Entry in _entries:
		if entry.tick > applied_through and entry.tick <= tick:
			result.append(entry)
	return result


func trim(before_tick: int) -> void:
	if _entries.is_empty() or _entries[0].tick >= before_tick:
		return
	_entries = _entries.filter(func(entry: Entry) -> bool: return entry.tick >= before_tick)
