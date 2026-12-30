extends SimTest
## Un disparo, un solo resultado y un solo daño, por más que el tick se re-simule.

var _shots: Array[int] = []
var _hits: Array[int] = []


func before_each() -> void:
	await super()
	_shots.clear()
	_hits.clear()
	bench.player.shot_fired.connect(func(tick: int, _result: ShotResolver.Result,
		_frame: InputFrame, _origin: Vector3) -> void: _shots.append(tick))


func test_shot_is_resolved_only_when_fresh() -> void:
	var victim: NetPlayer = _add_victim(Vector3(0, 0.05, -6))
	var before: PackedFloat32Array = bench.save_state()
	var tick: int = bench.tick
	for attempt: int in 6:
		bench.load_state(before)
		var frame: InputFrame = bench.frame(InputFrame.FIRE)
		frame.view_tick = float(tick)
		bench.player.simulate(frame, SimBench.DELTA, tick, attempt == 0)
	assert_eq(_shots, [tick] as Array[int], "Una sola resolución")
	assert_eq(_hits.size(), 1, "Un solo golpe")

	# La víctima también se re-simula: el daño ya anotado no se suma otra vez.
	var victim_before: PackedFloat32Array = victim.packed_state
	for attempt: int in 6:
		victim.packed_state = victim_before
		for i: int in 3:
			victim.simulate(InputFrame.new(), SimBench.DELTA, tick + i, false)
	var expected: float = Balance.PLAYER.health - _last_damage
	assert_gt(_last_damage, 0.0)
	assert_eq(victim.health, expected)


func test_damage_survives_a_rewind_before_the_shot() -> void:
	var victim: NetPlayer = _add_victim(Vector3(0, 0.05, -6))
	var tick: int = bench.tick
	victim.events_tick = tick - 1
	var old: PackedFloat32Array = victim.packed_state
	victim.target.hit.emit(tick + 5, 20.0, 1)
	for pass_index: int in 3:
		victim.packed_state = old
		for i: int in 10:
			victim.simulate(InputFrame.new(), SimBench.DELTA, tick + i, false)
			var expected: float = Balance.PLAYER.health - (20.0 if i >= 6 else 0.0)
			assert_eq(victim.health, expected, "Tick +%d, pasada %d" % [i, pass_index])


func test_allies_are_transparent_to_shots() -> void:
	var ally: NetPlayer = _add_victim(Vector3(0, 0.05, -6))
	var view_tick: float = bench.tick
	for case: Array in [[0, false], [1, true]]:
		ally.target.team = 0
		var result: ShotResolver.Result = ShotResolver.resolve(bench.get_world_3d(),
			Vector3(0, 1.0, 0), Vector3.FORWARD, Balance.RIFLE, view_tick,
			[ally.target] as Array[HitTarget], 1, case[0])
		assert_eq(result.is_hit(), case[1], "Tirador del equipo %d" % case[0])


var _last_damage: float = 0.0


func _add_victim(at: Vector3) -> NetPlayer:
	var victim: NetPlayer = SimBench.PLAYER_SCENE.instantiate()
	victim.setup(2, Transform3D(Basis.IDENTITY, at), Balance.WEAPON_RIFLE)
	bench.add_child(victim)
	victim.target.hit.connect(func(tick: int, damage: float, _shooter: int) -> void:
		_hits.append(tick)
		_last_damage = damage)
	for i: int in range(bench.tick - 20, bench.tick + 5):
		var sample: PoseSample = victim.make_sample()
		sample.tick = i
		victim.target.history.record(sample)
	return victim
