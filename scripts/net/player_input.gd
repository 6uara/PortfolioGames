class_name PlayerInput
extends Node
## Entrada del dueño del jugador. Es lo único que el invitado le manda al anfitrión.
##
## Quien la llena es una `source`: el teclado o un bot. El resto del camino es igual.

# --- Entrada registrada (spec §5) ---
var move: Vector2 = Vector2.ZERO
var yaw: float = 0.0
var pitch: float = 0.0
var buttons: int = 0
var view_tick: float = 0.0
## Arma que quiere usar al reaparecer.
var weapon_choice: int = Balance.WEAPON_RIFLE

var source: InputSource


func _ready() -> void:
	NetworkTime.before_tick_loop.connect(_gather)


func _process(delta: float) -> void:
	if source != null and is_multiplayer_authority():
		source.poll(delta)


func _gather() -> void:
	if source == null or not is_multiplayer_authority():
		return
	source.gather(self)
	move = move.limit_length(1.0)
	view_tick = RenderClock.current.render_tick if RenderClock.current != null \
		else float(NetworkTime.tick)


## Mirada en este instante, sin esperar al tick: la usa la cámara propia.
func live_look() -> Vector2:
	return source.live_look(self) if source != null else Vector2(yaw, pitch)


## Copia para la simulación. El servidor no confía en lo que llega: limita todo.
func to_frame(prev_buttons: int) -> InputFrame:
	var frame := InputFrame.new()
	frame.move = move.limit_length(1.0) if move.is_finite() else Vector2.ZERO
	frame.yaw = yaw if is_finite(yaw) else 0.0
	frame.pitch = clampf(pitch, -HumanInput.MAX_PITCH, HumanInput.MAX_PITCH) \
		if is_finite(pitch) else 0.0
	frame.buttons = buttons
	frame.prev_buttons = prev_buttons
	frame.view_tick = view_tick
	return frame
