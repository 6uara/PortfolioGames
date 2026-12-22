extends Node
## Una persona de mentira: abre el juego de verdad y aprieta teclas con eventos del
## sistema, así pasa por HumanInput y no por un bot. Necesita ventana (o xvfb).
##   godot --path . res://tests/e2e/keyboard_player.tscn -- --connect=127.0.0.1:7777 --shots=/tmp/x
## Termina con código 1 si alguna dirección no movió al jugador.

const _STEP_S: float = 0.8
const _MIN_STEP_M: float = 2.0
const _KEYS: Array[Key] = [KEY_W, KEY_S, KEY_D, KEY_A]
const _TIMEOUT_S: float = 25.0

var _main: Main
var _step: int = -1
var _left: float = 1.5
var _from: Vector3
var _failed: bool = false
var _waited: float = 0.0
var _shots_dir: String = ""


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with("--shots="):
			_shots_dir = arg.get_slice("=", 1)
	_main = load("res://scenes/main.tscn").instantiate()
	# Tiene que quedar en /root/Main como en el juego: los mensajes de red viajan con la
	# ruta del nodo, y con otra ruta el anfitrión no los encuentra.
	get_tree().root.add_child.call_deferred(_main)


func _process(delta: float) -> void:
	var session: Session = _main.get_node("Session")
	var player: NetPlayer = session.local_player() if session.is_running else null
	if player == null:
		_waited += delta
		if _waited > _TIMEOUT_S:
			printerr("No apareció el jugador local")
			get_tree().quit(1)
		return
	_left -= delta
	if _left > 0.0:
		return
	if _step < 0:
		_capture("antes_del_clic")
		_click()
	else:
		_key(_KEYS[_step], false)
		var moved: float = player.position.distance_to(_from)
		print("Jugador %d, tecla %s: %.2f m" % [
			player.peer_id, OS.get_keycode_string(_KEYS[_step]), moved])
		_failed = _failed or moved < _MIN_STEP_M
		_capture("tecla_%d" % _step)
	_step += 1
	if _step >= _KEYS.size():
		for other: NetPlayer in session.all_players():
			print("  ve al jugador %d en %v" % [other.peer_id, other.position])
		get_tree().quit(1 if _failed else 0)
		return
	_from = player.position
	_key(_KEYS[_step], true)
	_left = _STEP_S


func _click() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = Vector2(get_window().size) * 0.5
		Input.parse_input_event(event)


func _key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)


func _capture(label: String) -> void:
	if not _shots_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(_shots_dir)
		get_viewport().get_texture().get_image().save_png(_shots_dir.path_join(label + ".png"))
