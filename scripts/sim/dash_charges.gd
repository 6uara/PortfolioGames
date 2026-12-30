class_name DashCharges
extends RefCounted
## Dos cargas de dash que vuelven cada una por su cuenta (modelo de Mayhem).
## Son funciones puras sobre dos floats: un array no se puede registrar en rollback.


static func tick(recharge: float, delta: float) -> float:
	return maxf(recharge - delta, 0.0)


## Qué carga devolver al recuperar una: la que más le falta. -1 si están llenas.
static func to_refund(recharge_0: float, recharge_1: float) -> int:
	if recharge_0 <= 0.0 and recharge_1 <= 0.0:
		return -1
	return 0 if recharge_0 >= recharge_1 else 1


static func available(recharge_0: float, recharge_1: float) -> int:
	return int(recharge_0 <= 0.0) + int(recharge_1 <= 0.0)
