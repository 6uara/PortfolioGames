class_name DashCharges
extends RefCounted
## Dos cargas de dash que vuelven cada una por su cuenta (modelo de Mayhem).
## Son funciones puras sobre dos floats: un array no se puede registrar en rollback.


static func tick(recharge: float, delta: float) -> float:
	return maxf(recharge - delta, 0.0)


static func available(recharge_0: float, recharge_1: float) -> int:
	return int(recharge_0 <= 0.0) + int(recharge_1 <= 0.0)
