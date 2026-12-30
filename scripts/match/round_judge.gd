class_name RoundJudge
extends RefCounted
## Decide quién gana la ronda (concepto §3.3). Recibe los ticks en orden y ya
## definitivos: nunca uno que todavía se pueda re-simular.

const NOBODY: int = -1
const REPEAT: int = 2

enum Reason { NONE, ELIMINATION, MORE_DAMAGE, TIE }

## NOBODY mientras sigue, 0 o 1 si ganó un equipo, REPEAT si hay que repetirla.
var winner: int = NOBODY
var reason: Reason = Reason.NONE

var _damage: PackedFloat64Array = [0.0, 0.0]


## Daño que un equipo le hizo al otro. El del entorno no se anota.
func add_damage(team: int, amount: float) -> void:
	_damage[team] += amount


func damage_of(team: int) -> float:
	return _damage[team]


## Cuántos vivos quedan en cada equipo al terminar un tick. True cuando se decidió.
## Si cayeron en ticks distintos, en el primero todavía queda alguien del otro equipo:
## el que murió después ya ganó.
func observe(alive_0: int, alive_1: int) -> bool:
	if winner != NOBODY:
		return true
	if alive_0 > 0 and alive_1 > 0:
		return false
	if alive_0 > 0 or alive_1 > 0:
		winner = 0 if alive_0 > 0 else 1
		reason = Reason.ELIMINATION
	elif is_equal_approx(_damage[0], _damage[1]):
		winner = REPEAT
		reason = Reason.TIE
	else:
		winner = 0 if _damage[0] > _damage[1] else 1
		reason = Reason.MORE_DAMAGE
	return true
