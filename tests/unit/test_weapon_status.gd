extends SimTest


func test_rifle_rate() -> void:
	assert_almost_eq(_count_shots(180, func(_i: int) -> int: return InputFrame.FIRE), 27, 1)


func test_pistol_one_per_press_and_max_rate() -> void:
	bench.player.weapon.equip(Balance.WEAPON_HEAVY_PISTOL)
	assert_eq(_count_shots(120, func(_i: int) -> int: return InputFrame.FIRE), 1,
		"Mantener apretado dispara una vez")
	var spam: int = _count_shots(120, func(i: int) -> int: return InputFrame.FIRE if i % 2 == 0 else 0)
	assert_between(spam, 4, 5, "Nunca más de 2.2 por segundo")


func test_magazine_and_reload() -> void:
	var shots: int = _count_shots(6 * 60, func(_i: int) -> int: return InputFrame.FIRE)
	# 30 balas en 3.3 s, 2.1 s de recarga y vuelve a tirar.
	assert_between(shots, 31, 37)


func test_slow_brakes_gradually() -> void:
	bench.steps(15, 0, FORWARD)
	bench.player.events.add(bench.tick, TickEvents.Kind.STATUS, StatusSim.SLOW)
	bench.step(0, FORWARD)
	assert_almost_eq(bench.horizontal_speed(), 7.5 - 20.0 / 60.0, 0.02, "Frena a 20 m/s2")
	bench.steps(20, 0, FORWARD)
	assert_almost_eq(bench.horizontal_speed(), 4.5, 0.02, "Queda en x0.6")
	bench.steps(110, 0, FORWARD)
	assert_almost_eq(bench.horizontal_speed(), 7.5, 0.02, "A los 2 s vuelve")


func test_status_exact_ticks() -> void:
	var start: int = bench.tick + 5
	bench.player.events.add(start, TickEvents.Kind.STATUS, StatusSim.STUN)
	for i: int in 70:
		var tick: int = bench.tick
		bench.step()
		assert_eq(bench.player.status.is_stunned(tick), tick >= start and tick < start + 48,
			"Tick %d" % (tick - start))


func test_stun_blocks_actions() -> void:
	bench.player.events.add(bench.tick, TickEvents.Kind.STATUS, StatusSim.STUN)
	assert_eq(_count_shots(40, func(_i: int) -> int: return InputFrame.FIRE | InputFrame.JUMP), 0)
	assert_almost_eq(bench.player.position.y, 0.0, 0.02)


func test_same_status_does_not_stack() -> void:
	var status: StatusSim = bench.player.status
	status.apply(StatusSim.SLOW, 100)
	status.apply(StatusSim.SLOW, 50)
	assert_eq(status.slow_end_tick, 220, "Queda el que termina más tarde")


func test_shots_to_kill() -> void:
	for case: Array in [[Balance.RIFLE, 1.0, 7], [Balance.RIFLE, 2.0, 4],
			[Balance.HEAVY_PISTOL, 1.0, 3], [Balance.HEAVY_PISTOL, 2.1, 1]]:
		var config: WeaponConfig = case[0]
		assert_eq(ceili(Balance.PLAYER.health / (config.damage * case[1])), case[2])


func test_death_and_respawn() -> void:
	var life: int = bench.player.life
	bench.player.events.add(bench.tick, TickEvents.Kind.DAMAGE, 126.0)
	bench.step()
	assert_false(bench.player.is_alive())
	bench.steps(58)
	assert_false(bench.player.is_alive())
	bench.steps(3)
	assert_true(bench.player.is_alive(), "Reaparece al segundo")
	assert_eq(bench.player.health, 125.0)
	assert_eq(bench.player.life, life + 2)


func _count_shots(ticks: int, buttons_for: Callable) -> int:
	var before: int = bench.player.weapon.shot_count
	for i: int in ticks:
		bench.step(buttons_for.call(i))
	return bench.player.weapon.shot_count - before
