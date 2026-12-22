class_name Arena
extends Node3D
## Mapa gris de la prueba (spec §13).

## Separación entre jugadores del mismo lado cuando hay más de dos (prueba de carga).
const _SLOT_SPACING: float = 2.0

@onready var _spawns: Node3D = $Spawns


func spawn_transform(slot: int) -> Transform3D:
	var marker := _spawns.get_child(slot % _spawns.get_child_count()) as Marker3D
	var result: Transform3D = marker.global_transform
	result.origin.z -= floori(slot / float(_spawns.get_child_count())) * _SLOT_SPACING
	return result
