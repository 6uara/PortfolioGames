extends GutTest
## El mapa 2v2 cumple lo que pide J0. Las medidas salen de la escena, no de constantes.

## Un jugador entra en cada ruta: norte alta, medio y sur baja (z mínimo y máximo).
const _ROUTES: Array[Vector2] = [Vector2(-18, -11), Vector2(-4, 4), Vector2(7, 18)]

var _arena: Arena


func before_each() -> void:
	_arena = (load("res://scenes/arena_match.tscn") as PackedScene).instantiate()
	add_child_autofree(_arena)
	await get_tree().physics_frame
	await get_tree().physics_frame


func test_spawns() -> void:
	for slot: int in 4:
		var spawn: Transform3D = _arena.spawn_transform(slot)
		var team: int = slot % Session.TEAMS
		assert_almost_eq(absf(spawn.origin.x), 22.5, 0.01, "45 m de base a base")
		assert_eq(spawn.origin.x < 0.0, team == 0, "Cada equipo de su lado")
		assert_gt((-spawn.basis.z).dot(Vector3(-signf(spawn.origin.x), 0, 0)), 0.99, "Mira al centro")
		assert_false(_ray(spawn.origin + Vector3.UP, spawn.origin + Vector3.DOWN).is_empty(),
			"Hay piso")


func test_bases_do_not_see_each_other() -> void:
	for own: int in [0, 2]:
		for rival: int in [1, 3]:
			assert_false(_ray(_arena.spawn_transform(own).origin + Vector3.UP * 1.6,
				_arena.spawn_transform(rival).origin + Vector3.UP * 1.6).is_empty())


func test_map_is_a_mirror() -> void:
	for x: float in range(1, 26, 1):
		for z: float in range(-17, 18, 1):
			var at := Vector2(x + 0.37, z + 0.21)
			var here: Dictionary = _ray(Vector3(at.x, 20, at.y), Vector3(at.x, -5, at.y))
			var there: Dictionary = _ray(Vector3(-at.x, 20, at.y), Vector3(-at.x, -5, at.y))
			assert_eq(here.is_empty(), false, "Agujero en %s" % at)
			if not here.is_empty() and not there.is_empty():
				assert_almost_eq((here["position"] as Vector3).y, (there["position"] as Vector3).y,
					0.02, "Desparejo en %s" % at)


func test_each_route_has_two_anchors() -> void:
	for route: Vector2 in _ROUTES:
		var count: int = 0
		for anchor: Node3D in get_tree().get_nodes_in_group(&"grapple_anchors"):
			count += int(anchor.position.z >= route.x and anchor.position.z <= route.y)
		assert_gte(count, 2, "Ruta entre z=%.0f y z=%.0f" % [route.x, route.y])


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return _arena.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, to, Balance.LAYER_WORLD))
