class_name HitTarget
extends Node
## Algo a lo que se le puede disparar. Guarda su historial de poses.

const NO_TEAM: int = -1
const GROUP: StringName = &"hit_targets"

## Solo en el servidor: le pegaron en este tick del tirador.
signal hit(tick: int, damage: float, shooter_id: int)

## Peer dueño, o 0 si es el blanco de práctica.
var owner_id: int = 0
## 0 o 1 en una partida; NO_TEAM en la prueba de red y para lo que es de nadie.
var team: int = NO_TEAM
var history := StateHistory.new()
## Algo que no se mueve (la Vaquita): no necesita historial ni atrasa el reloj.
var fixed_pose: PoseSample


func _enter_tree() -> void:
	add_to_group(GROUP)


func pose_at(tick: float) -> PoseSample:
	return fixed_pose if fixed_pose != null else history.sample_at(tick)


func is_ally_of(other_team: int) -> bool:
	return team != NO_TEAM and team == other_team


static func all(tree: SceneTree) -> Array[HitTarget]:
	var result: Array[HitTarget] = []
	result.assign(tree.get_nodes_in_group(GROUP))
	return result
