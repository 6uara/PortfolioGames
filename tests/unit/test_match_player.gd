extends SimTest
## El jugador adentro de una ronda: aparición, preparación, daño y muerte.

const PREP: int = 480

var _schedule: RoundSchedule
var _plan: RoundPlan


func before_each() -> void:
	await super()
	_schedule = RoundSchedule.new()
	bench.player.join_match(0, _schedule)
	_plan = RoundPlan.create(1, 1, bench.tick, Balance.MATCH)
	_schedule.put(_plan)


func test_prep_freezes_and_allows_weapon_change() -> void:
	var start: Vector3 = bench.player.spawn_transform.origin
	bench.steps(100, InputFrame.FIRE | InputFrame.DASH, Vector2(0, -1))
	assert_lt(Vector2(bench.player.position.x - start.x, bench.player.position.z - start.z).length(),
		0.01, "No se mueve")
	assert_eq(bench.player.weapon.shot_count, 0, "No dispara")
	bench.player.input.weapon_choice = Balance.WEAPON_HEAVY_PISTOL
	bench.step()
	assert_eq(bench.player.weapon.weapon_id, Balance.WEAPON_HEAVY_PISTOL)
	bench.steps(PREP - 101)
	bench.steps(30, 0, Vector2(0, -1))
	assert_gt(bench.player.position.distance_to(start), 1.0, "Al empezar, corre")
	bench.player.input.weapon_choice = Balance.WEAPON_RIFLE
	bench.steps(10)
	assert_eq(bench.player.weapon.weapon_id, Balance.WEAPON_HEAVY_PISTOL, "Peleando no se cambia")


func test_one_life_per_round() -> void:
	bench.steps(PREP)
	_damage(200.0)
	bench.step()
	assert_false(bench.player.is_alive())
	bench.steps(300)
	assert_false(bench.player.is_alive(), "No reaparece")
	_schedule.put(RoundPlan.create(2, 2, bench.tick, Balance.MATCH))
	bench.step()
	assert_true(bench.player.is_alive(), "Vuelve en la ronda siguiente")
	assert_eq(bench.player.health, Balance.PLAYER.health)
	assert_almost_eq(bench.player.position.x, bench.player.spawn_transform.origin.x, 0.001)


func test_new_round_changes_life_even_if_alive() -> void:
	bench.steps(PREP)
	var life: int = bench.player.life
	_schedule.put(RoundPlan.create(2, 2, bench.tick, Balance.MATCH))
	bench.step()
	assert_eq(bench.player.life, life + 2, "Si no, el rival lo vería volar hasta su base")


func test_late_joiner_waits() -> void:
	_plan.prep_tick -= 1000
	_plan.live_tick -= 1000
	bench.step()
	assert_false(bench.player.is_alive())


func test_no_damage_outside_the_fight() -> void:
	_damage(50.0)
	bench.steps(PREP)
	assert_eq(bench.player.health, 125.0, "En la preparación no")
	_plan.end_tick = bench.tick + 5
	bench.steps(6)
	_damage(50.0)
	bench.step()
	assert_eq(bench.player.health, 125.0, "Con la ronda decidida tampoco")


func test_killer_is_reported() -> void:
	var killers: Array[int] = []
	bench.player.died.connect(func(killer_id: int) -> void: killers.append(killer_id))
	bench.steps(PREP)
	_damage(100.0, 7)
	bench.step()
	_damage(100.0, 9)
	_damage(100.0, 7)
	bench.step()
	assert_eq(killers, [9] as Array[int], "Cuenta el que lo bajó a cero")


func test_refund_gives_dash_and_hook() -> void:
	bench.steps(PREP)
	bench.player.movement.dash_recharge_0 = 3.0
	bench.player.movement.dash_recharge_1 = 5.0
	bench.player.grapple.cooldown_left = 7.0
	bench.player.events.add(bench.tick, TickEvents.Kind.REFUND, 0.0)
	bench.step()
	assert_eq(bench.player.movement.dash_charges_available(), 1)
	assert_eq(bench.player.grapple.cooldown_left, 0.0)


func test_heal_never_passes_the_maximum() -> void:
	bench.steps(PREP)
	_damage(60.0)
	bench.step()
	for expected: float in [115.0, 125.0]:
		bench.player.events.add(bench.tick, TickEvents.Kind.HEAL, 50.0)
		bench.step()
		assert_eq(bench.player.health, expected)


func test_attrition_and_pause() -> void:
	_plan.live_tick = bench.tick - 95 * 60
	_plan.prep_tick = _plan.live_tick - 1
	bench.player.round_id = _plan.id
	bench.steps(60)
	assert_almost_eq(bench.player.health, 120.0, 0.01, "5 por segundo")
	bench.player.events.add(bench.tick, TickEvents.Kind.PAUSE, 180.0)
	bench.steps(180)
	assert_almost_eq(bench.player.health, 120.0, 0.01, "3 s frenado")
	bench.steps(60)
	assert_almost_eq(bench.player.health, 115.0, 0.01)


func test_resimulating_a_round_change_gives_the_same() -> void:
	bench.steps(PREP)
	bench.steps(20, 0, Vector2(1, 0))
	_schedule.put(RoundPlan.create(2, 2, bench.tick + 10, Balance.MATCH))
	var from: int = bench.tick
	var before: PackedFloat32Array = bench.save_state()
	bench.steps(40, 0, Vector2(1, 0))
	var expected: PackedFloat32Array = bench.save_state()
	bench.load_state(before)
	bench.tick = from
	bench.steps(40, 0, Vector2(1, 0))
	assert_eq(bench.save_state(), expected)


func _damage(amount: float, source: int = 2) -> void:
	bench.player.events.add(bench.tick, TickEvents.Kind.DAMAGE, amount, source)
