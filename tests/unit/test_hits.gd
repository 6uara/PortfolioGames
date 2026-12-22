extends GutTest
## Matemática de impactos, historial y compensación de lag, sin red.

const UP: Vector3 = Vector3.UP
const AHEAD: Vector3 = Vector3.FORWARD


func test_ray_sphere() -> void:
	assert_almost_eq(HitMath.ray_sphere(Vector3.ZERO, AHEAD, Vector3(0, 0, -5), 1.0), 4.0, 0.0001)
	assert_ne(HitMath.ray_sphere(Vector3(0.999, 0, 0), AHEAD, Vector3(0, 0, -5), 1.0), HitMath.MISS)
	assert_eq(HitMath.ray_sphere(Vector3(1.001, 0, 0), AHEAD, Vector3(0, 0, -5), 1.0), HitMath.MISS)
	assert_eq(HitMath.ray_sphere(Vector3.ZERO, AHEAD, Vector3(0, 0, 5), 1.0), HitMath.MISS, "Atrás")
	assert_eq(HitMath.ray_sphere(Vector3.ZERO, AHEAD, Vector3(0, 0, -0.5), 1.0), 0.0, "Adentro")


func test_ray_capsule() -> void:
	var a := Vector3(0, 0.4, -5)
	var b := Vector3(0, 1.0, -5)
	assert_almost_eq(HitMath.ray_capsule(Vector3(0, 0.7, 0), AHEAD, a, b, 0.4), 4.6, 0.0001, "Lado")
	assert_ne(HitMath.ray_capsule(Vector3(0.399, 0.7, 0), AHEAD, a, b, 0.4), HitMath.MISS, "Borde")
	assert_eq(HitMath.ray_capsule(Vector3(0.401, 0.7, 0), AHEAD, a, b, 0.4), HitMath.MISS)
	assert_ne(HitMath.ray_capsule(Vector3(0, 1.39, 0), AHEAD, a, b, 0.4), HitMath.MISS, "Tapa")
	assert_eq(HitMath.ray_capsule(Vector3(0, 1.41, 0), AHEAD, a, b, 0.4), HitMath.MISS)
	assert_eq(HitMath.ray_capsule(Vector3(0, 0.7, -10), AHEAD, a, b, 0.4), HitMath.MISS, "Atrás")
	assert_eq(HitMath.ray_capsule(Vector3(0, 0.7, -5), AHEAD, a, b, 0.4), 0.0, "Adentro")
	assert_almost_eq(HitMath.ray_capsule(Vector3(0, 5, -5), Vector3.DOWN, a, b, 0.4), 3.6, 0.0001,
		"Desde arriba, paralelo al eje")


func test_look_direction() -> void:
	assert_almost_eq(HitMath.look_direction(0, 0), AHEAD, Vector3.ONE * 0.0001)
	assert_almost_eq(HitMath.look_direction(PI / 2, 0), Vector3.LEFT, Vector3.ONE * 0.0001)
	assert_gt(HitMath.look_direction(1.0, 0.5).y, 0.4)


func test_history_interpolates() -> void:
	var history := StateHistory.new()
	history.record(_pose(10, 0.0))
	history.record(_pose(11, 2.0))
	assert_almost_eq(history.sample_at(10.5).position.x, 1.0, 0.0001)


func test_history_gaps_and_limits() -> void:
	var history := StateHistory.new()
	history.record(_pose(10, 0.0))
	history.record(_pose(14, 4.0))
	assert_almost_eq(history.sample_at(12.0).position.x, 2.0, 0.0001, "Interpola sobre el hueco")
	assert_almost_eq(history.sample_at(99.0).position.x, 4.0, 0.0001, "No extrapola")
	assert_null(history.sample_at(5.0), "Antes del primero no hay dato")
	history.record(_pose(14, 8.0))
	assert_almost_eq(history.sample_at(14.0).position.x, 8.0, 0.0001, "El pasado se corrige")
	history.record(_pose(200, 1.0))
	assert_null(history.exact(14), "Solo guarda los últimos 64")


func test_history_does_not_blend_lives() -> void:
	var history := StateHistory.new()
	history.record(_pose(10, 0.0))
	var respawned: PoseSample = _pose(11, 50.0)
	respawned.life = 2
	history.record(respawned)
	assert_eq(history.sample_at(10.9).position.x, 0.0)
	assert_eq(history.sample_at(11.0).position.x, 50.0)


func test_shot_hits_where_target_was() -> void:
	var target: HitTarget = _moving_target()
	# Va a 12 m/s: en el tick 20 estaba en x=4.0 y en el 30, en x=6.0.
	var then: ShotResolver.Result = _shoot(target, Vector3(4.0, 1.0, 0), 20.0)
	assert_eq(then.zone, HitMath.ZONE_BODY)
	assert_eq(then.damage, 18.0)
	assert_almost_eq(then.target_speed, 12.0, 0.01)
	assert_false(_shoot(target, Vector3(6.0, 1.0, 0), 20.0).is_hit(), "No donde está ahora")
	assert_eq(_shoot(target, Vector3(4.0, 1.6, 0), 20.0).zone, HitMath.ZONE_HEAD)


func test_own_target_is_ignored() -> void:
	var target: HitTarget = _moving_target()
	target.owner_id = 7
	assert_false(_shoot(target, Vector3(4.0, 1.0, 0), 20.0).is_hit())


func test_rewind_is_clamped() -> void:
	assert_eq(ShotResolver.clamp_view_tick(50.0, 100), 85.0, "Tope de 250 ms")
	assert_eq(ShotResolver.clamp_view_tick(120.0, 100), 100.0, "Nunca el futuro")
	assert_eq(ShotResolver.clamp_view_tick(NAN, 100), 100.0)


func test_render_clock_never_jumps() -> void:
	var tick: float = 100.0
	assert_almost_eq(RenderClock.advance(tick, 101.0, 1.0, 0.1), 101.0, 0.0001)
	assert_gte(RenderClock.advance(tick, 90.0, 1.0, 0.1), tick, "No retrocede")
	assert_lte(RenderClock.advance(tick, 125.0, 1.0, 0.1), tick + 2.0, "Corrige hasta 1 tick")


func test_events_apply_once_and_late() -> void:
	var events := TickEvents.new()
	events.add(10, TickEvents.Kind.DAMAGE, 5.0)
	assert_eq(events.due(8, 9).size(), 0)
	assert_eq(events.due(9, 10).size(), 1)
	assert_eq(events.due(8, 14).size(), 1, "Si el tick 10 se salteó, entra en el siguiente")
	assert_eq(events.due(10, 11).size(), 0)


func _pose(tick: int, x: float) -> PoseSample:
	var pose := PoseSample.new()
	pose.tick = tick
	pose.position = Vector3(x, 0, 0)
	pose.head_height = 1.6
	return pose


func _moving_target() -> HitTarget:
	var target := HitTarget.new()
	autofree(target)
	for tick: int in 31:
		target.history.record(_pose(tick, tick * 0.2))
	return target


func _shoot(target: HitTarget, at: Vector3, view_tick: float) -> ShotResolver.Result:
	var origin := Vector3(at.x, 1.0, 20.0)
	return ShotResolver.resolve(get_tree().root.get_world_3d(), origin, origin.direction_to(at),
		Balance.RIFLE, view_tick, [target] as Array[HitTarget], 7)
