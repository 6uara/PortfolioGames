class_name SimBench
extends Node3D
## Banco de pruebas: un jugador real en un piso real, movido tick por tick sin red.

const PLAYER_SCENE: PackedScene = preload("res://scenes/net_player.tscn")
const DELTA: float = 1.0 / 60.0

var player: NetPlayer
var tick: int = 0


func _init() -> void:
	name = "SimBench"


func _ready() -> void:
	add_box(Vector3(200, 1, 200), Vector3(0, -0.5, 0))
	player = PLAYER_SCENE.instantiate()
	player.setup(1, Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)), Balance.WEAPON_RIFLE)
	add_child(player)


func add_box(size: Vector3, center: Vector3, layer: int = Balance.LAYER_WORLD) -> StaticBody3D:
	var box := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	box.collision_layer = layer
	box.collision_mask = 0
	box.position = center
	box.add_child(collision)
	add_child(box)
	return box


func frame(buttons: int = 0, move: Vector2 = Vector2.ZERO, yaw: float = 0.0,
		pitch: float = 0.0) -> InputFrame:
	var result := InputFrame.new()
	result.buttons = buttons
	result.move = move
	result.yaw = yaw
	result.pitch = pitch
	result.prev_buttons = player.movement.prev_buttons
	return result


func step(buttons: int = 0, move: Vector2 = Vector2.ZERO, yaw: float = 0.0,
		pitch: float = 0.0) -> void:
	simulate(frame(buttons, move, yaw, pitch), tick)
	tick += 1


## Igual que netfox: el estado se guarda y se restaura antes de cada tick.
func simulate(input_frame: InputFrame, at_tick: int) -> void:
	player.packed_state = player.packed_state
	player.simulate(input_frame, DELTA, at_tick, false)


func steps(count: int, buttons: int = 0, move: Vector2 = Vector2.ZERO) -> void:
	for i: int in count:
		step(buttons, move)


## Exactamente lo que registra netfox: si falta una variable, el test de
## re-simulación termina en otro lado.
func save_state() -> PackedFloat32Array:
	return player.packed_state


func load_state(state: PackedFloat32Array) -> void:
	player.packed_state = state


func horizontal_speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()
