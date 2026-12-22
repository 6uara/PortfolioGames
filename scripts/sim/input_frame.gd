class_name InputFrame
extends RefCounted
## Entrada de un jugador para un tick. La simulación solo conoce esto: nunca Input.

const JUMP: int = 1 << 0
const CROUCH: int = 1 << 1
const DASH: int = 1 << 2
const GRAPPLE: int = 1 << 3
const FIRE: int = 1 << 4
const RELOAD: int = 1 << 5

var move: Vector2 = Vector2.ZERO
var yaw: float = 0.0
var pitch: float = 0.0
var buttons: int = 0
var prev_buttons: int = 0
## Tick del rival que el jugador tenía en pantalla (spec §8).
var view_tick: float = 0.0


func held(button: int) -> bool:
	return (buttons & button) != 0


func pressed(button: int) -> bool:
	return (buttons & ~prev_buttons & button) != 0


func released(button: int) -> bool:
	return (prev_buttons & ~buttons & button) != 0


## Dirección deseada en el mundo, ya limitada a longitud 1.
func wish_direction() -> Vector3:
	var limited: Vector2 = move.limit_length(1.0)
	if limited.is_zero_approx():
		return Vector3.ZERO
	return Vector3(limited.x, 0.0, limited.y).rotated(Vector3.UP, yaw).normalized()


## Deja la mirada y descarta todo lo demás (aturdido o muerto).
func neutralize() -> void:
	move = Vector2.ZERO
	buttons = 0
	prev_buttons = 0
