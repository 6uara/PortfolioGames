extends SimTest


func test_rests_on_floor() -> void:
	for i: int in 60:
		bench.step()
		assert_true(bench.player.is_on_floor(), "En el piso en el tick %d" % i)
	assert_eq(bench.player.movement.state, MovementSim.State.GROUNDED)
	assert_almost_eq(bench.player.position.y, 0.0, 0.02)


func test_run_reaches_max_speed() -> void:
	bench.steps(10, 0, FORWARD)
	assert_almost_eq(bench.horizontal_speed(), 7.5, 0.01)


func test_jump_height() -> void:
	var start: float = bench.player.position.y
	var apex: float = 0.0
	for i: int in 60:
		bench.step(InputFrame.JUMP if i < 25 else 0)
		apex = maxf(apex, bench.player.position.y - start)
	gut.p("Altura del salto: %.3f m" % apex)
	assert_between(apex, 1.30, 1.42)


func test_tap_jump_is_lower() -> void:
	var start: float = bench.player.position.y
	var apex: float = 0.0
	for i: int in 60:
		bench.step(InputFrame.JUMP if i < 2 else 0)
		apex = maxf(apex, bench.player.position.y - start)
	assert_lt(apex, 0.8)


func test_dash_distance() -> void:
	var start: Vector3 = bench.player.position
	bench.step(InputFrame.DASH)
	while bench.player.movement.state == MovementSim.State.DASHING:
		bench.step(InputFrame.DASH)
	var distance: float = start.distance_to(bench.player.position)
	gut.p("Distancia del dash: %.3f m" % distance)
	assert_almost_eq(distance, 2.56, 0.15)
	assert_almost_eq(bench.horizontal_speed(), 12.0, 0.01, "Sale a 12 m/s")


func test_slide_enters_at_ten() -> void:
	bench.steps(15, 0, FORWARD)
	bench.step(InputFrame.CROUCH, FORWARD)
	assert_eq(bench.player.movement.state, MovementSim.State.SLIDING)
	assert_almost_eq(bench.horizontal_speed(), 10.0, 0.1)


func test_landing_costs_no_horizontal_speed() -> void:
	bench.steps(15, 0, FORWARD)
	bench.step(InputFrame.CROUCH, FORWARD)
	bench.step(InputFrame.CROUCH | InputFrame.JUMP, FORWARD)
	var takeoff: float = bench.horizontal_speed()
	while bench.player.movement.state == MovementSim.State.AIRBORNE:
		bench.step(InputFrame.CROUCH)
	assert_eq(bench.player.movement.state, MovementSim.State.SLIDING)
	assert_almost_eq(bench.horizontal_speed(), takeoff, 0.01, "Ni pierde ni gana")


func test_coyote_jump() -> void:
	bench.player.position = Vector3(0, 5, 0)
	bench.player.movement.coyote_left = 0.05
	bench.player.movement.state = MovementSim.State.AIRBORNE
	bench.step(InputFrame.JUMP)
	assert_gt(bench.player.velocity.y, 7.0)


func test_jump_buffer() -> void:
	bench.player.position = Vector3(0, 0.35, 0)
	bench.player.velocity = Vector3(0, -6, 0)
	bench.player.movement.coyote_left = 0.0
	bench.player.movement.state = MovementSim.State.AIRBORNE
	bench.step(InputFrame.JUMP)
	var highest: float = 0.0
	for i: int in 20:
		bench.step()
		highest = maxf(highest, bench.player.velocity.y)
	assert_gt(highest, 5.0, "Un salto apretado justo antes de caer se respeta")


func test_mantle_climbs_ledge() -> void:
	bench.add_box(Vector3(4, 1.5, 4), Vector3(0, 0.75, -4))
	await get_tree().physics_frame
	await get_tree().physics_frame
	for i: int in 90:
		bench.step(InputFrame.JUMP, FORWARD)
	assert_lt(bench.player.position.z, -2.0, "Pasó el borde de 1.5 m")


func test_dash_stops_on_wall() -> void:
	bench.add_box(Vector3(10, 6, 1), Vector3(0, 3, -1.5))
	await get_tree().physics_frame
	await get_tree().physics_frame
	bench.step(InputFrame.DASH)
	var ticks: int = 1
	while bench.player.movement.state == MovementSim.State.DASHING and ticks < 20:
		bench.step()
		ticks += 1
	assert_lt(ticks, 6, "Corta antes de los 10 ticks que dura")


func test_dash_charges_recover_independently() -> void:
	bench.step(InputFrame.DASH)
	bench.steps(60)
	bench.step(InputFrame.DASH)
	bench.step()
	assert_eq(bench.player.movement.dash_charges_available(), 0)
	bench.step(InputFrame.DASH)
	bench.steps(360 - 62)
	assert_eq(bench.player.movement.dash_charges_available(), 1, "La primera vuelve a los 6 s")
	bench.steps(62)
	assert_eq(bench.player.movement.dash_charges_available(), 2)


func test_head_height_is_simulated() -> void:
	bench.steps(15, 0, FORWARD)
	var previous: float = bench.player.movement.head_height
	for i: int in 40:
		# Slide y salto rápido: en Mayhem dos tweens se peleaban por la altura.
		bench.step(InputFrame.CROUCH if i % 12 < 6 else InputFrame.JUMP, FORWARD)
		var height: float = bench.player.movement.head_height
		assert_lt(absf(height - previous), 0.08, "Sin saltos de cámara")
		previous = height
	assert_between(previous, 1.05, 1.6)
