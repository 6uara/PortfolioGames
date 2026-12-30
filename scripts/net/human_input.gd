class_name HumanInput
extends InputSource
## Teclado y mouse. Único lugar del juego que lee `Input` para jugar.

const MAX_PITCH: float = deg_to_rad(89.0)
const MOUSE_SENSITIVITY: float = 0.0022

const _ACTIONS: Dictionary[StringName, int] = {
	&"jump": InputFrame.JUMP,
	&"crouch_slide": InputFrame.CROUCH,
	&"dash": InputFrame.DASH,
	&"grapple": InputFrame.GRAPPLE,
	&"fire": InputFrame.FIRE,
	&"reload": InputFrame.RELOAD,
}

var _yaw: float = 0.0
var _pitch: float = 0.0
## Un toque más corto que un tick no se puede perder: se acumula entre ticks.
var _latched: int = 0


func _init(start_yaw: float) -> void:
	_yaw = start_yaw


func face(yaw: float) -> void:
	_yaw = yaw
	_pitch = 0.0


func handle_mouse(event: InputEventMouseMotion) -> void:
	_yaw = wrapf(_yaw - event.relative.x * MOUSE_SENSITIVITY, -PI, PI)
	_pitch = clampf(_pitch - event.relative.y * MOUSE_SENSITIVITY, -MAX_PITCH, MAX_PITCH)


func poll(_delta: float) -> void:
	_latched |= _read_held()


func gather(input: PlayerInput) -> void:
	input.move = Vector2.ZERO
	if _has_focus():
		input.move = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	input.yaw = _yaw
	input.pitch = _pitch
	input.buttons = _latched | _read_held()
	_latched = 0


func live_look(_input: PlayerInput) -> Vector2:
	return Vector2(_yaw, _pitch)


func _read_held() -> int:
	var result: int = 0
	if not _has_focus():
		return result
	for action: StringName in _ACTIONS:
		if Input.is_action_pressed(action):
			result |= _ACTIONS[action]
	return result


## Con el mouse suelto (Esc) no se juega: evita disparar al tocar un botón.
func _has_focus() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
