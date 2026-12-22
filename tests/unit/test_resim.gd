extends SimTest
## Rollback sin red: volver a un tick y repetir tiene que dar lo mismo.

const TICKS: int = 120
const RESTART: int = 60


func test_movement_resim_is_identical() -> void:
	_check_resim(func(i: int) -> InputFrame:
		var buttons: int = 0
		if i % 40 > 12:
			buttons |= InputFrame.CROUCH
		if i % 40 > 30:
			buttons |= InputFrame.JUMP
		if i % 55 == 5:
			buttons |= InputFrame.DASH
		buttons |= InputFrame.FIRE
		return bench.frame(buttons, Vector2(sin(i * 0.1), -1.0), i * 0.02))


func test_landing_resim_is_identical() -> void:
	# El tick 60 cae en el aire, cerca del piso: el caso que rompe is_on_floor().
	for restart: int in range(20, 50):
		_check_resim(func(i: int) -> InputFrame:
			return bench.frame(InputFrame.JUMP if i % 45 < 3 else 0, FORWARD), restart, 70)


func test_grapple_resim_is_identical() -> void:
	bench.add_box(Vector3.ONE, Vector3(0, 9, -14), Balance.LAYER_GRAPPLE_ANCHOR)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var grappled: Array[bool] = [false]
	_check_resim(func(i: int) -> InputFrame:
		grappled[0] = grappled[0] or bench.player.grapple.is_grappling
		var to_anchor: Vector3 = bench.player.head_position().direction_to(Vector3(0, 9, -14))
		var pitch: float = asin(to_anchor.y)
		return bench.frame(InputFrame.GRAPPLE if i > 48 else 0, FORWARD, 0.0, pitch))
	assert_true(grappled[0], "El tick 60 cae en pleno vuelo")


func test_ramp_resim_is_identical() -> void:
	var ramp: StaticBody3D = bench.add_box(Vector3(6, 0.5, 14), Vector3(0, 1.5, -8))
	ramp.rotation.x = deg_to_rad(20.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check_resim(func(i: int) -> InputFrame:
		return bench.frame(InputFrame.CROUCH if i > 70 else 0,
			FORWARD if i < 65 else Vector2(0, 1)))
	assert_gt(bench.tick, 0)


func test_status_resim_is_identical() -> void:
	bench.player.events.add(bench.tick + 40, TickEvents.Kind.STATUS, StatusSim.SLOW)
	bench.player.events.add(bench.tick + 70, TickEvents.Kind.STATUS, StatusSim.STUN)
	bench.player.events.add(bench.tick + 80, TickEvents.Kind.DAMAGE, 30.0)
	_check_resim(func(i: int) -> InputFrame:
		return bench.frame(InputFrame.FIRE | (InputFrame.JUMP if i % 30 > 20 else 0), FORWARD))
	assert_eq(bench.player.health, 95.0, "El daño entra una sola vez aunque se re-simule")


func _check_resim(input_for: Callable, restart: int = RESTART, ticks: int = TICKS) -> void:
	var start_tick: int = bench.tick
	var frames: Array[InputFrame] = []
	var saved: PackedFloat32Array = []
	for i: int in ticks:
		if i == restart:
			saved = bench.save_state()
		var frame: InputFrame = input_for.call(i)
		frames.append(frame)
		_simulate_copy(frame, start_tick + i)
	var expected: PackedFloat32Array = bench.save_state()

	bench.load_state(saved)
	for i: int in range(restart, ticks):
		_simulate_copy(frames[i], start_tick + i)
	var actual: PackedFloat32Array = bench.save_state()

	bench.tick = start_tick + ticks
	var drift: float = Vector3(expected[0], expected[1], expected[2]).distance_to(
		Vector3(actual[0], actual[1], actual[2]))
	assert_lt(drift, 0.001, "Diferencia de posición: %f m (vuelve al %d)" % [drift, restart])
	assert_eq(actual, expected, "Todo el estado, bit a bit (vuelve al %d)" % restart)


func test_state_roundtrip_is_exact() -> void:
	bench.steps(20, InputFrame.CROUCH | InputFrame.FIRE, FORWARD)
	var state: PackedFloat32Array = bench.save_state()
	assert_eq(state.size(), PlayerState.SIZE)
	bench.steps(30, InputFrame.JUMP | InputFrame.DASH, Vector2.RIGHT)
	bench.load_state(state)
	assert_eq(bench.save_state(), state)


## simulate() puede vaciar la entrada (aturdido): se le pasa siempre una copia.
func _simulate_copy(source: InputFrame, tick: int) -> void:
	var copy: InputFrame = bench.frame(source.buttons, source.move, source.yaw, source.pitch)
	bench.simulate(copy, tick)
