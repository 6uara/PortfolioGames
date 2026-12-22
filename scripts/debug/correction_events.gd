class_name CorrectionEvents
extends RefCounted
## Cuenta correcciones visibles: un evento empieza al pasar 0.25 m y termina recién
## al bajar de 0.10 m, así un error que oscila no cuenta varias veces.

var count: int = 0
## Eventos que empezaron cerca de un debuff: se informan aparte, no se ocultan.
var near_debuff_count: int = 0

var _active: bool = false


## Devuelve true si en esta muestra empieza un evento.
func push(error_m: float, near_debuff: bool) -> bool:
	if _active:
		_active = error_m >= Balance.NETWORK.correction_clear_m
		return false
	if error_m <= Balance.NETWORK.correction_event_m:
		return false
	_active = true
	if near_debuff:
		near_debuff_count += 1
	else:
		count += 1
	return true
