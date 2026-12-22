extends GutTest
## La medición decide el proyecto: estas cuentas tienen que ser exactas.

const DIR: String = "user://test_run_summary"


func test_oscillating_error_is_one_event() -> void:
	var events := CorrectionEvents.new()
	for error: float in [0.0, 0.25, 0.26, 0.2, 0.3, 0.11, 0.5, 0.09, 0.2, 0.26, 0.0]:
		events.push(error, false)
	assert_eq(events.count, 2, "Empieza sobre 0.25 y termina recién bajo 0.10")


func test_debuff_events_are_counted_apart() -> void:
	var events := CorrectionEvents.new()
	events.push(1.0, true)
	events.push(0.0, false)
	events.push(1.0, false)
	assert_eq([events.count, events.near_debuff_count], [1, 1])


func test_percentile() -> void:
	var values: Array[float] = [5.0, 1.0, 3.0, 2.0, 4.0]
	assert_eq(RunSummary.percentile(values, 0.5), 3.0)
	assert_almost_eq(RunSummary.percentile(values, 0.95), 4.8, 0.0001)
	assert_eq(values[0], 5.0, "No reordena lo que recibe")


func test_verdict_limits() -> void:
	assert_eq(RunSummary.verdict(1.0, 1.0, 4.0), RunSummary.PASS)
	assert_eq(RunSummary.verdict(1.1, 1.0, 4.0), RunSummary.RETRY)
	assert_eq(RunSummary.verdict(4.1, 1.0, 4.0), RunSummary.FAIL)
	assert_eq(RunSummary.verdict(95.0, 95.0, 85.0), RunSummary.PASS)
	assert_eq(RunSummary.verdict(84.9, 95.0, 85.0), RunSummary.FAIL)


func test_summary_reads_a_run() -> void:
	_write("guest1/run.json", '{"role":"guest","seconds":30.0,"total_ping_ms":101.0,"grapples":7}')
	_write("guest1/corrections.csv", "tick,error_m,state,grappling,near_debuff,life_changed\n"
		+ "1,0.0,0,0,0,0\n2,0.4,0,0,0,0\n3,0.0,0,0,0,0\n4,0.9,0,0,1,0\n")
	_write("guest1/shots.csv",
		"tick,shooter,weapon,client_hit,server_hit,zone,view_age_ms,target_speed\n"
		+ "1,2,rifle,1,1,body,90,6\n2,2,rifle,1,0,none,90,6\n3,2,rifle,0,0,none,90,6\n")
	_write("host/run.json", '{"role":"host","seconds":30.0,"bytes_sent_per_s":2048.0}')
	# Las filas con menos jugadores (ya se fueron) no cuentan.
	_write("host/server_ticks.csv", "tick,sim_ms,resim_ticks,players\n1,4.0,6,2\n2,6.0,8,2\n3,0.1,1,1\n")
	var run: RunSummary.Run = RunSummary.read_run(DIR)
	assert_eq(run.corrections_per_min, 2.0)
	assert_eq(run.near_debuff_per_min, 2.0)
	assert_almost_eq(run.max_error_m, 0.9, 0.0001)
	assert_eq([run.shots, run.seen, run.confirmed, run.missed_client], [3, 2, 1, 1])
	assert_eq(run.confirmed_percent(), 50.0)
	assert_eq([run.sim_median_ms, run.resim_mean, run.players], [5.0, 7.0, 2])
	assert_eq(run.host_sent_kbps, 2.0)


func _write(path: String, text: String) -> void:
	var full: String = DIR.path_join(path)
	DirAccess.make_dir_recursive_absolute(full.get_base_dir())
	FileAccess.open(full, FileAccess.WRITE).store_string(text)


func test_mobility_detects_the_player_stuck_at_origin() -> void:
	var check := MobilityCheck.new()
	check.add(1, Vector3(-24, 0, 9), true)
	check.add(2, Vector3.ZERO, false)
	check.add(3, Vector3(0, 0, 0.1), false)
	for i: int in 20:
		check.observe(1, Vector3(-24 + i, 0, 9))
		check.observe(2, Vector3(0.01 * (i % 2), 0, 0))
		check.observe(3, Vector3(i, 0, 0))
	var text: String = "; ".join(MobilityCheck.problems(check.to_array(), 4, 2))
	assert_string_contains(text, "ve 3 jugadores de 4")
	assert_string_contains(text, "2 apareció en el origen")
	assert_string_contains(text, "3 apareció encima de otro")
	assert_string_contains(text, "2 casi no se movió")
	assert_string_contains(text, "maneja a 1, que es de otro")
	assert_string_contains(text, "no maneja a su propio jugador")
	assert_false(text.contains("1 casi"), "El que se movió no se acusa")
