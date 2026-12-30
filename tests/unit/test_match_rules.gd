extends GutTest
## Fases, desgaste, Vaquita y árbitro, sin red ni escena.


func _original() -> MatchConfig:
	var config: MatchConfig = Balance.MATCH.duplicate()
	config.closing_enabled = false
	return config


## Segundo en que muere alguien quieto y con vida completa, tick por tick.
func _idle_death(config: MatchConfig, distance: float) -> float:
	var health: float = Balance.PLAYER.health
	var tick: int = 0
	while health > 0.001 and tick < 200 * 60:
		health -= MatchRules.environment_dps(tick / 60.0, distance, false, config) / 60.0
		tick += 1
	return tick / 60.0


func test_idle_death_original_rules() -> void:
	assert_almost_eq(_idle_death(_original(), 0.0), 100.0, 0.05, "Concepto §3.2")
	assert_almost_eq(_idle_death(_original(), 25.0), 100.0, 0.05, "Sin cierre no importa dónde")


func test_idle_death_with_closing() -> void:
	assert_almost_eq(_idle_death(Balance.MATCH, 25.0), 75.6, 0.1, "Propuestas §10: cerca del 76")
	assert_almost_eq(_idle_death(Balance.MATCH, 0.0), 115.0, 0.05, "Propuestas §10: 115")


func test_phases() -> void:
	var original: MatchConfig = _original()
	for case: Array in [[Balance.MATCH, 44.9, 0], [Balance.MATCH, 45.0, 1], [Balance.MATCH, 60.0, 2],
			[Balance.MATCH, 90.0, 3], [original, 59.9, 0], [original, 60.0, 1], [original, 75.0, 3]]:
		assert_eq(MatchRules.phase(case[1], case[0]), case[2], "A los %.1f s" % case[1])


func test_safe_radius_shrinks() -> void:
	assert_eq(MatchRules.safe_radius(59.0, Balance.MATCH), INF)
	assert_almost_eq(MatchRules.safe_radius(60.0, Balance.MATCH), 20.0, 0.001)
	assert_almost_eq(MatchRules.safe_radius(70.0, Balance.MATCH), 13.0, 0.001)
	assert_almost_eq(MatchRules.safe_radius(95.0, Balance.MATCH), 6.0, 0.001)


func test_hitting_a_rival_stops_attrition_but_not_the_closing() -> void:
	assert_eq(MatchRules.environment_dps(95.0, 0.0, true, Balance.MATCH), 0.0)
	assert_eq(MatchRules.environment_dps(95.0, 25.0, true, Balance.MATCH), 8.0)
	assert_eq(MatchRules.environment_dps(95.0, 25.0, false, Balance.MATCH), 13.0)


func test_vaquita_share() -> void:
	for case: Array in [[4, 25.0], [2, 50.0], [1, 50.0], [0, 0.0]]:
		assert_eq(MatchRules.vaquita_share(case[0], Balance.MATCH), case[1])
	assert_true(MatchRules.can_heal(59.0, Balance.MATCH))
	assert_false(MatchRules.can_heal(60.0, Balance.MATCH))


func test_judge_elimination() -> void:
	var judge := RoundJudge.new()
	assert_false(judge.observe(2, 2))
	assert_false(judge.observe(1, 2))
	assert_true(judge.observe(0, 1))
	assert_eq(judge.winner, 1)


func test_judge_later_death_wins() -> void:
	var judge := RoundJudge.new()
	judge.add_damage(1, 200.0)
	assert_true(judge.observe(1, 0), "El equipo 1 cae un tick antes")
	judge.observe(0, 0)
	assert_eq(judge.winner, 0, "Gana el que murió después, aunque hizo menos daño")


func test_judge_same_tick() -> void:
	var judge := RoundJudge.new()
	judge.add_damage(0, 60.0)
	judge.add_damage(1, 90.0)
	judge.observe(0, 0)
	assert_eq(judge.winner, 1, "Mismo tick: más daño")
	assert_eq(judge.reason, RoundJudge.Reason.MORE_DAMAGE)

	var tied := RoundJudge.new()
	tied.observe(0, 0)
	assert_eq(tied.winner, RoundJudge.REPEAT, "Mismo tick y mismo daño: se repite")


func test_schedule() -> void:
	var schedule := RoundSchedule.new()
	assert_null(schedule.at(100), "Sin rondas es calentamiento")
	var first: RoundPlan = RoundPlan.create(1, 1, 100, Balance.MATCH)
	schedule.put(first)
	schedule.put(RoundPlan.create(2, 2, 2000, Balance.MATCH))
	assert_null(schedule.at(99))
	assert_eq(schedule.at(100).id, 1)
	assert_eq(schedule.at(1999).id, 1, "El pasado se sigue re-simulando con su ronda")
	assert_eq(schedule.at(2000).id, 2)
	assert_true(first.is_prep(100 + 479))
	assert_true(first.is_live(100 + 480), "8 s de preparación")
	var ended: RoundPlan = RoundPlan.from_ints(first.to_ints())
	ended.end_tick = 900
	schedule.put(ended)
	assert_false(schedule.at(900).is_live(900))
	assert_true(schedule.at(899).is_live(899))
	assert_eq(schedule.latest().id, 2, "Actualizar una ronda vieja no cambia cuál es la última")


func test_refund_picks_the_emptiest_charge() -> void:
	assert_eq(DashCharges.to_refund(0.0, 0.0), -1)
	assert_eq(DashCharges.to_refund(2.0, 5.0), 1)
	assert_eq(DashCharges.to_refund(2.0, 0.0), 0)
