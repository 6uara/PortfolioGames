class_name HitTarget
extends Node
## Algo a lo que se le puede disparar. Guarda su historial de poses.

const GROUP: StringName = &"hit_targets"

## Solo en el servidor: le pegaron en este tick del tirador.
signal hit(tick: int, damage: float)

## Peer dueño, o 0 si es el blanco de práctica.
var owner_id: int = 0
var history := StateHistory.new()


func _enter_tree() -> void:
	add_to_group(GROUP)


static func all(tree: SceneTree) -> Array[HitTarget]:
	var result: Array[HitTarget] = []
	result.assign(tree.get_nodes_in_group(GROUP))
	return result
