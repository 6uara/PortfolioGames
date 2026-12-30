class_name TickEvents
extends RefCounted
## Cosas que le pasan a un jugador desde afuera (daño, debuffs), agendadas por tick.
##
## No es estado: es entrada que decide el servidor. Como queda guardada con su tick,
## re-simular el pasado vuelve a aplicarla igual, y un daño nunca se pierde ni se
## aplica dos veces. El cursor `events_tick` del jugador sí es estado registrado.

## HEAL, REFUND (matar devuelve movilidad) y PAUSE (pegar frena el desgaste) solo los
## agenda el servidor: el invitado los recibe adentro del estado.
enum Kind { DAMAGE, STATUS, NUDGE, HEAL, REFUND, PAUSE }


class Entry:
	extends RefCounted
	var tick: int = 0
	var kind: Kind = Kind.DAMAGE
	## Daño, vida, tipo de estado o metros, según `kind`.
	var value: float = 0.0
	## Peer que lo causó; 0 = nadie.
	var source: int = 0


	func _init(p_tick: int, p_kind: Kind, p_value: float, p_source: int) -> void:
		tick = p_tick
		kind = p_kind
		value = p_value
		source = p_source


var _entries: Array[Entry] = []


func add(tick: int, kind: Kind, value: float, source: int = 0) -> void:
	_entries.append(Entry.new(tick, kind, value, source))


## Lo que toca aplicar en `tick` si ya se aplicó todo hasta `applied_through`.
func due(applied_through: int, tick: int) -> Array[Entry]:
	var result: Array[Entry] = []
	for entry: Entry in _entries:
		if entry.tick > applied_through and entry.tick <= tick:
			result.append(entry)
	return result


## Lo agendado exactamente para ese tick.
func at(tick: int) -> Array[Entry]:
	return _entries.filter(func(entry: Entry) -> bool: return entry.tick == tick)


func trim(before_tick: int) -> void:
	if _entries.is_empty() or _entries[0].tick >= before_tick:
		return
	_entries = _entries.filter(func(entry: Entry) -> bool: return entry.tick >= before_tick)
