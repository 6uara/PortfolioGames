extends SimTest

const ANCHOR := Vector3(0, 10, -15)


func before_each() -> void:
	await super()
	bench.add_box(Vector3.ONE, ANCHOR, Balance.LAYER_GRAPPLE_ANCHOR)
	await get_tree().physics_frame
	await get_tree().physics_frame


func test_reaches_anchor_and_releases() -> void:
	assert_true(_fire(), "Engancha")
	var ticks: int = 0
	while bench.player.grapple.is_grappling and ticks < 300:
		bench.step(InputFrame.GRAPPLE)
		ticks += 1
	assert_lt(ticks, 120, "Llega en menos de 2 s")
	assert_lt(bench.player.position.distance_to(ANCHOR), 3.5)
	assert_almost_eq(bench.player.grapple.cooldown_left, 8.0, 0.05, "Arranca la recarga")


func test_button_release_boosts_up() -> void:
	_fire()
	bench.steps(15, InputFrame.GRAPPLE)
	var before: float = bench.player.velocity.y
	bench.step()
	assert_false(bench.player.grapple.is_grappling)
	assert_gt(bench.player.velocity.y, before + 1.5)


func test_cooldown_blocks_second_shot() -> void:
	_fire()
	bench.steps(5)
	assert_false(_fire(), "En recarga no engancha")
	bench.steps(8 * 60)
	bench.player.position = Vector3(0, 0.02, 0)
	bench.player.velocity = Vector3.ZERO
	assert_true(_fire(), "A los 8 s vuelve")


func test_wall_blocks_the_hook() -> void:
	bench.add_box(Vector3(20, 20, 0.5), Vector3(0, 10, -5))
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_false(_fire())


func test_plain_wall_is_not_an_anchor() -> void:
	bench.add_box(Vector3(20, 20, 0.5), Vector3(0, 10, 8))
	await get_tree().physics_frame
	await get_tree().physics_frame
	bench.step(InputFrame.GRAPPLE, Vector2.ZERO, PI)
	assert_false(bench.player.grapple.is_grappling)


func test_stun_cuts_the_hook_without_boost() -> void:
	_fire()
	bench.steps(10, InputFrame.GRAPPLE)
	bench.player.events.add(bench.tick, TickEvents.Kind.STATUS, StatusSim.STUN)
	var before: Vector3 = bench.player.velocity
	bench.step(InputFrame.GRAPPLE)
	assert_false(bench.player.grapple.is_grappling)
	assert_almost_eq(bench.player.velocity.x, before.x, 0.01)
	assert_almost_eq(bench.player.velocity.z, before.z, 0.01, "Conserva la inercia")
	bench.steps(10, InputFrame.GRAPPLE)
	assert_false(bench.player.grapple.is_grappling)


func _fire() -> bool:
	var direction: Vector3 = bench.player.head_position().direction_to(ANCHOR)
	bench.step(InputFrame.GRAPPLE, Vector2.ZERO, atan2(-direction.x, -direction.z), asin(direction.y))
	return bench.player.grapple.is_grappling
