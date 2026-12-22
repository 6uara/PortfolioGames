class_name RunSummary
extends RefCounted
## Lee una carpeta de corridas y arma la tabla del criterio (plan §3).
## Estructura: <carpeta>/<prueba>/<nº>/{host,guest*}/*.csv

const PASS: String = "PASA"
const RETRY: String = "UNA ITERACIÓN MÁS"
const FAIL: String = "NO PASA"


class Run:
	extends RefCounted
	var folder: String = ""
	var corrections_per_min: float = -1.0
	var near_debuff_per_min: float = -1.0
	var max_error_m: float = 0.0
	## El invitado jugó y midió, aunque no haya habido eventos.
	var samples: int = 0
	var grapples: int = 0
	var seen: int = 0
	var confirmed: int = 0
	var shots: int = 0
	var missed_client: int = 0
	var sim_p95_ms: float = -1.0
	var sim_median_ms: float = -1.0
	var resim_mean: float = 0.0
	var players: int = 0
	var total_ping_ms: float = -1.0
	var guest_sent_kbps: float = 0.0
	var host_sent_kbps: float = 0.0
	## Qué PC vio a alguien trabado, y por qué. Ver MobilityCheck.
	var stuck: PackedStringArray = []
	var views: int = 0


	func confirmed_percent() -> float:
		return 100.0 * confirmed / seen if seen > 0 else -1.0


static func read_test(dir: String) -> Array[Run]:
	var runs: Array[Run] = []
	for number: String in DirAccess.get_directories_at(dir):
		runs.append(read_run(dir.path_join(number)))
	return runs


static func read_run(dir: String) -> Run:
	var run := Run.new()
	run.folder = dir
	for role: String in DirAccess.get_directories_at(dir):
		var path: String = dir.path_join(role)
		var info: Dictionary = _read_json(path.path_join("run.json"))
		if info.is_empty():
			continue
		if info.has("peer"):
			run.views += 1
			var expected: int = maxi(int(_number(info["options"]["max_players"])), 2)
			if info["role"] == "guest":
				expected = _host_max_players(dir, expected)
			for problem: String in MobilityCheck.problems(info["players"], expected,
					int(_number(info["peer"]))):
				run.stuck.append("%s: %s" % [role, problem])
		if info["role"] == "host":
			_read_host(run, path)
			run.host_sent_kbps = _number(info.get("bytes_sent_per_s")) / 1024.0
		else:
			_read_guest(run, path, info)
	return run


## El invitado no sabe cuántos se esperan: lo dice el anfitrión.
static func _host_max_players(dir: String, fallback: int) -> int:
	var host: Dictionary = _read_json(dir.path_join("host/run.json"))
	return int(_number(host["options"]["max_players"])) if host.has("options") else fallback


static func _read_guest(run: Run, path: String, info: Dictionary) -> void:
	var events := CorrectionEvents.new()
	var rows: Array[Dictionary] = BalanceImporter.read_csv(path.path_join("corrections.csv"))
	for row: Dictionary in rows:
		var error: float = str(row["error_m"]).to_float()
		run.max_error_m = maxf(run.max_error_m, error)
		events.push(error, row["near_debuff"] == "1")
	var minutes: float = _number(info.get("seconds")) / 60.0
	if minutes > 0.0 and not rows.is_empty():
		# Con varios invitados vale el peor.
		run.corrections_per_min = maxf(run.corrections_per_min, events.count / minutes)
		run.near_debuff_per_min = maxf(run.near_debuff_per_min, events.near_debuff_count / minutes)
	run.samples += rows.size()
	run.grapples += int(_number(info.get("grapples")))
	run.total_ping_ms = maxf(run.total_ping_ms, _number(info.get("total_ping_ms")))
	run.guest_sent_kbps = maxf(run.guest_sent_kbps, _number(info.get("bytes_sent_per_s")) / 1024.0)
	for row: Dictionary in BalanceImporter.read_csv(path.path_join("shots.csv")):
		run.shots += 1
		if row["client_hit"] == "1":
			run.seen += 1
			run.confirmed += int(row["server_hit"] == "1")
		else:
			run.missed_client += 1


static func _read_host(run: Run, path: String) -> void:
	var times: Array[float] = []
	var resim: float = 0.0
	var rows: Array[Dictionary] = BalanceImporter.read_csv(path.path_join("server_ticks.csv"))
	for row: Dictionary in rows:
		run.players = maxi(run.players, str(row["players"]).to_int())
	for row: Dictionary in rows:
		# Al final los invitados ya se fueron: esos ticks son baratos y no cuentan.
		if str(row["players"]).to_int() < run.players:
			continue
		times.append(str(row["sim_ms"]).to_float())
		resim += str(row["resim_ticks"]).to_float()
	if times.is_empty():
		return
	run.resim_mean = resim / times.size()
	run.sim_p95_ms = percentile(times, 0.95)
	run.sim_median_ms = percentile(times, 0.5)


static func percentile(values: Array[float], fraction: float) -> float:
	if values.is_empty():
		return -1.0
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	var position: float = (sorted.size() - 1) * fraction
	var low: int = floori(position)
	return lerpf(sorted[low], sorted[mini(low + 1, sorted.size() - 1)], position - low)


## Criterio de docs/02_PLAN_HITOS.md §3. Estos umbrales no se tocan para que algo pase.
static func verdict(value: float, passes_at: float, fails_beyond: float) -> String:
	if passes_at < fails_beyond:
		return PASS if value <= passes_at else (FAIL if value > fails_beyond else RETRY)
	return PASS if value >= passes_at else (FAIL if value < fails_beyond else RETRY)


static func report(root: String) -> String:
	var lines: PackedStringArray = [
		"| Prueba | Corridas | Ping | Métrica | Mediana | Peor | Resultado |",
		"|---|---|---|---|---|---|---|",
	]
	var tests: PackedStringArray = DirAccess.get_directories_at(root)
	tests.sort()
	for test: String in tests:
		var runs: Array[Run] = read_test(root.path_join(test))
		if runs.is_empty():
			continue
		for row: String in _report_test(test, runs):
			lines.append(row)
	return "\n".join(lines)


static func _report_test(test: String, runs: Array[Run]) -> PackedStringArray:
	var rows: PackedStringArray = []
	var ping: float = percentile(_collect(runs, func(run: Run) -> float: return run.total_ping_ms), 0.5)
	var prefix: String = "| %s | %d | %.0f ms " % [test, runs.size(), ping]
	if test == "free_move":
		var stuck: PackedStringArray = []
		var views: int = 0
		for run: Run in runs:
			stuck.append_array(run.stuck)
			views += run.views
		var complete: bool = views == runs.size() * BenchPlan.players_for(test)
		rows.append(prefix + "| Jugadores trabados, visto desde cada PC | %d | %s | %s |" % [
			stuck.size(), "; ".join(stuck) if not stuck.is_empty() else "ninguno",
			PASS if stuck.is_empty() and complete else FAIL])
	elif test.begins_with("aim"):
		var hits: Array[float] = _collect(runs, func(run: Run) -> float: return run.confirmed_percent())
		if hits.is_empty():
			rows.append(prefix + "| Impactos confirmados | sin datos | | |")
		else:
			var median: float = percentile(hits, 0.5)
			var seen: int = 0
			for run: Run in runs:
				seen += run.seen
			rows.append(prefix + "| Impactos confirmados (%d vistos) | %.1f %% | %.1f %% | %s |" \
				% [seen, median, hits.min(), verdict(median, 95.0, 85.0)])
	elif test.begins_with("load"):
		var times: Array[float] = _collect(runs, func(run: Run) -> float: return run.sim_p95_ms)
		if times.is_empty():
			rows.append(prefix + "| Anfitrión, ms por tick (p95) | sin datos | | |")
		else:
			var median: float = percentile(times, 0.5)
			rows.append(prefix + "| Anfitrión, ms por tick (p95, %d jugadores) | %.2f | %.2f | %s |" \
				% [runs[0].players, median, times.max(), verdict(median, 8.0, 14.0)])
	else:
		var counts: Array[float] = _collect(runs,
			func(run: Run) -> float: return run.corrections_per_min)
		if counts.is_empty():
			rows.append(prefix + "| Correcciones por minuto | sin datos | | |")
			return rows
		var median: float = percentile(counts, 0.5)
		var is_grapple: bool = test.contains("grapple")
		rows.append(prefix + "| Correcciones por minuto | %.1f | %.1f | %s |" % [median, counts.max(),
			verdict(median, 3.0 if is_grapple else 1.0, 8.0 if is_grapple else 4.0)])
		var near: Array[float] = _collect(runs,
			func(run: Run) -> float: return run.near_debuff_per_min)
		if near.max() > 0.0 or test.contains("debuff"):
			rows.append(prefix + "| ...cerca de un debuff (aparte) | %.1f | %.1f | no decide |" \
				% [percentile(near, 0.5), near.max()])
		if is_grapple:
			var total: int = 0
			for run: Run in runs:
				total += run.grapples
			rows.append(prefix + "| Enganches del invitado | %d en total | | |" % total)
	return rows


## Solo los valores medidos: -1 significa "esta corrida no lo midió".
static func _collect(runs: Array[Run], getter: Callable) -> Array[float]:
	var result: Array[float] = []
	for run: Run in runs:
		var value: float = getter.call(run)
		if value >= 0.0:
			result.append(value)
	return result


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


static func _number(value: Variant) -> float:
	return float(value) if value is float or value is int else 0.0
