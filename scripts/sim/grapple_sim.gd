class_name GrappleSim
extends Node
## Gancho de Mayhem para rollback: guarda el punto (no el nodo) y cuenta deltas.

# --- Estado registrado (spec §4) ---
var is_grappling: bool = false
var anchor: Vector3 = Vector3.ZERO
var cooldown_left: float = 0.0
var flight_time: float = 0.0

var _config: GrappleConfig = Balance.GRAPPLE


func reset_state() -> void:
	is_grappling = false
	anchor = Vector3.ZERO
	cooldown_left = 0.0
	flight_time = 0.0


func tick_timers(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	if is_grappling:
		flight_time += delta


func try_fire(body: CharacterBody3D, head_height: float, yaw: float, pitch: float) -> bool:
	if is_grappling or cooldown_left > 0.0:
		return false
	var origin: Vector3 = body.global_position + Vector3.UP * head_height
	var hit: Dictionary = find_anchor(body.get_world_3d(), origin, HitMath.look_direction(yaw, pitch))
	if hit.is_empty():
		return false
	anchor = hit["position"]
	is_grappling = true
	flight_time = 0.0
	return true


## `with_boost` es falso cuando lo corta un aturdimiento o la muerte.
func release(body: CharacterBody3D, with_boost: bool) -> void:
	if not is_grappling:
		return
	is_grappling = false
	cooldown_left = _config.cooldown
	if with_boost:
		body.velocity.y += _config.release_up_boost


func pull_velocity(body: CharacterBody3D, delta: float) -> Vector3:
	var desired: Vector3 = (anchor - body.global_position).normalized() * _config.pull_speed
	return body.velocity.move_toward(desired, _config.pull_acceleration * delta)


## Llegó, o el ancla quedó atrás (después de la gracia inicial).
func should_release(body: CharacterBody3D) -> bool:
	var to_anchor: Vector3 = anchor - body.global_position
	if to_anchor.length() <= _config.arrive_distance:
		return true
	if flight_time < _config.min_flight_time:
		return false
	return to_anchor.dot(body.velocity) < 0.0 and body.velocity.length() > 1.0


## La geometría del mundo bloquea el rayo: no se engancha a través de paredes.
static func find_anchor(world: World3D, origin: Vector3, direction: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(
		origin, origin + direction * Balance.GRAPPLE.max_range,
		Balance.LAYER_WORLD | Balance.LAYER_GRAPPLE_ANCHOR)
	var hit: Dictionary = world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return {}
	var collider := hit["collider"] as CollisionObject3D
	if collider == null or (collider.collision_layer & Balance.LAYER_GRAPPLE_ANCHOR) == 0:
		return {}
	return hit
