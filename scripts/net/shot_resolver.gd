class_name ShotResolver
extends RefCounted
## Resuelve un disparo contra el pasado que veía el tirador (spec §9).
## El servidor lo usa para decidir; el cliente, solo para medir cuánto coinciden.


class Result:
	extends RefCounted
	var target: HitTarget = null
	var zone: StringName = HitMath.ZONE_NONE
	var damage: float = 0.0
	var end_point: Vector3 = Vector3.ZERO
	## Velocidad del blanco en ese momento (m/s): sin blanco, la del más alineado.
	var target_speed: float = 0.0


	func is_hit() -> bool:
		return zone != HitMath.ZONE_NONE


## Nunca se confía en el view_tick del cliente: tope de 250 ms hacia atrás.
static func clamp_view_tick(view_tick: float, shot_tick: int) -> float:
	if not is_finite(view_tick):
		return float(shot_tick)
	var max_ticks: float = Balance.NETWORK.max_rewind_ms / 1000.0 * Balance.NETWORK.tickrate
	return clampf(view_tick, shot_tick - max_ticks, shot_tick)


static func resolve(world: World3D, origin: Vector3, direction: Vector3, weapon: WeaponConfig,
		view_tick: float, targets: Array[HitTarget], shooter_id: int,
		shooter_team: int = HitTarget.NO_TEAM) -> Result:
	var result := Result.new()
	var limit: float = weapon.max_distance
	var query := PhysicsRayQueryParameters3D.create(
		origin, origin + direction * limit, Balance.LAYER_WORLD)
	var wall: Dictionary = world.direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		limit = origin.distance_to(wall["position"])

	var best_alignment: float = -1.0
	for target: HitTarget in targets:
		# SUPUESTO: no hay fuego amigo y las balas atraviesan al compañero.
		if target.owner_id == shooter_id or target.is_ally_of(shooter_team):
			continue
		var pose: PoseSample = target.pose_at(view_tick)
		if pose == null or not pose.alive:
			continue
		var alignment: float = origin.direction_to(pose.body_center()).dot(direction)
		if not result.is_hit() and alignment > best_alignment:
			best_alignment = alignment
			result.target_speed = speed_at(target.history, view_tick)
		var zone: StringName = HitMath.ZONE_HEAD
		var distance: float = _ray_head(origin, direction, pose)
		if distance < 0.0:
			zone = HitMath.ZONE_BODY
			distance = _ray_body(origin, direction, pose)
		if distance < 0.0 or distance > limit:
			continue
		limit = distance
		result.target = target
		result.zone = zone
		result.damage = weapon.damage \
			* (weapon.headshot_multiplier if zone == HitMath.ZONE_HEAD else 1.0)
		result.target_speed = speed_at(target.history, view_tick)
	result.end_point = origin + direction * limit
	return result


static func speed_at(history: StateHistory, tick: float) -> float:
	var a: PoseSample = history.sample_at(tick - 1.0)
	var b: PoseSample = history.sample_at(tick)
	if a == null or b == null or a.life != b.life:
		return 0.0
	return a.position.distance_to(b.position) * Balance.NETWORK.tickrate


static func _ray_head(origin: Vector3, direction: Vector3, pose: PoseSample) -> float:
	return HitMath.ray_sphere(origin, direction, pose.head_center(), Balance.PLAYER.head_radius)


## SUPUESTO: el cuerpo llega hasta la base de la cabeza. Si la cápsula cubriera todo
## el alto, taparía a la esfera y nunca habría un tiro a la cabeza.
static func _ray_body(origin: Vector3, direction: Vector3, pose: PoseSample) -> float:
	var radius: float = Balance.PLAYER.body_radius
	var top: float = pose.head_height - Balance.PLAYER.head_radius
	return HitMath.ray_capsule(origin, direction, pose.position + Vector3.UP * radius,
		pose.position + Vector3.UP * maxf(top - radius, radius), radius)
