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
	player.simulate(frame(buttons, move, yaw, pitch), DELTA, tick, false)
	tick += 1


func steps(count: int, buttons: int = 0, move: Vector2 = Vector2.ZERO) -> void:
	for i: int in count:
		step(buttons, move)


## El estado es exactamente la lista que registra netfox: si falta una variable en
## esa lista, el test de re-simulación lo descubre.
func save_state() -> Dictionary[String, Variant]:
	var result: Dictionary[String, Variant] = {}
	for path: String in player.synchronizer.state_properties:
		result[path] = _node_of(path).get_indexed(_property_of(path))
	return result


func load_state(state: Dictionary[String, Variant]) -> void:
	for path: String in state:
		_node_of(path).set_indexed(_property_of(path), state[path])


func horizontal_speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()


func _node_of(path: String) -> Node:
	var node_path: String = path.get_slice(":", 0)
	return player if node_path.is_empty() else player.get_node(node_path)


func _property_of(path: String) -> NodePath:
	return NodePath(path.get_slice(":", 1))
