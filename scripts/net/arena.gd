class_name Arena
extends Node3D
## Un mapa gris: puntos de aparición y, si tiene, la Vaquita y el circuito de los bots.

## Separación entre jugadores del mismo lado cuando hay más de dos (prueba de carga).
const _SLOT_SPACING: float = 2.0

## Circuito del bot de prueba. Vacío = el de la prueba de red.
@export var bot_route: PackedVector2Array = []

@onready var vaquita: Vaquita = get_node_or_null("Vaquita")
@onready var _spawns: Node3D = $Spawns


func spawn_transform(slot: int) -> Transform3D:
	var marker := _spawns.get_child(slot % _spawns.get_child_count()) as Marker3D
	var result: Transform3D = marker.global_transform
	result.origin.z -= floori(slot / float(_spawns.get_child_count())) * _SLOT_SPACING
	return result
