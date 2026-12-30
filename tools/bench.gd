extends SceneTree
## Banco de medición en una sola PC: lanza anfitrión, proxy de lag e invitados,
## espera y resume. Ejemplos:
##   godot --headless --path . -s tools/bench.gd -- --tests=ground,grapple --runs=3
##   godot --headless --path . -s tools/bench.gd -- --tests=aim_rifle_target --seconds=20 --rtt=60
## Opciones: --tests, --runs, --seconds, --rtt, --loss, --jitter, --jobs, --out, --append

const _FIRST_PORT: int = 20000
## Dos bancos a la vez no pueden compartir puertos: se mezclarían las corridas.
const _PORTS_PER_BENCH: int = 100
const _BENCH_SLOTS: int = 400
const _START_GAP_MS: int = 700


class Job:
	extends RefCounted
	var test: String = ""
	var run: int = 0
	var out_dir: String = ""
	var pids: Array[int] = []
	## Los que hay que esperar; el proxy se corta cuando terminan.
	var waiting: Array[int] = []
	var deadline_ms: int = 0
	var port: int = 0


var _settings: Dictionary[String, String] = {
	"tests": "ground,grapple", "runs": "1", "seconds": "60", "rtt": "", "loss": "",
	"jitter": "", "jobs": "1", "out": "res://runs/bench", "append": "",
}
var _pending: Array[Job] = []
var _active: Array[Job] = []
var _next_port: int = _FIRST_PORT + (OS.get_process_id() % _BENCH_SLOTS) * _PORTS_PER_BENCH
var _failed: bool = false
## Una corrida cortada o alguien trabado: el proceso termina con error, para CI.
var _broken: bool = false


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var key: String = arg.trim_prefix("--").get_slice("=", 0)
		if not _settings.has(key):
			_abort("Opción desconocida: %s" % arg)
			return
		_settings[key] = arg.get_slice("=", 1) if arg.contains("=") else "1"
	var network: NetworkConfig = load("res://data/resources/network.tres")
	for pair: Array in [["rtt", network.target_rtt_ms], ["loss", network.sim_loss_percent],
			["jitter", network.bench_jitter_ms]]:
		if _settings[pair[0]].is_empty():
			_settings[pair[0]] = str(pair[1])
	var root: String = _settings["out"]
	if root.is_relative_path():
		root = "res://" + root
	root = ProjectSettings.globalize_path(root)
	_settings["out"] = root
	# Sin esto el editor importa como traducción cada CSV de las corridas.
	DirAccess.make_dir_recursive_absolute(root)
	FileAccess.open(root.path_join(".gdignore"), FileAccess.WRITE)
	for test: String in _settings["tests"].split(",", false):
		if not BenchPlan.TESTS.has(test):
			_abort("No existe la prueba '%s'. Hay: %s" % [test, ", ".join(BenchPlan.TESTS.keys())])
			return
		var first: int = 1
		if not _settings["append"].is_empty() and DirAccess.dir_exists_absolute(root.path_join(test)):
			first += DirAccess.get_directories_at(root.path_join(test)).size()
		for i: int in _settings["runs"].to_int():
			var job := Job.new()
			job.test = test
			job.run = first + i
			job.out_dir = root.path_join(test).path_join("%02d" % job.run)
			_pending.append(job)
	print("%d corridas de %s s, %s ms ida y vuelta, %s%% de pérdida" % [
		_pending.size(), _settings["seconds"], _settings["rtt"], _settings["loss"]])


func _process(_delta: float) -> bool:
	if _failed:
		return true
	while _active.size() < maxi(_settings["jobs"].to_int(), 1) and not _pending.is_empty():
		_launch(_pending.pop_front())
	for job: Job in _active.duplicate():
		job.waiting = job.waiting.filter(func(pid: int) -> bool: return OS.is_process_running(pid))
		var expired: bool = Time.get_ticks_msec() > job.deadline_ms
		if job.waiting.is_empty() or expired:
			_close(job, expired)
	if _active.is_empty() and _pending.is_empty():
		print("\n", RunSummary.report(_settings["out"]))
		quit(1 if _broken else 0)
		return true
	OS.delay_msec(100)
	return false


func _launch(job: Job) -> void:
	DirAccess.make_dir_recursive_absolute(job.out_dir)
	job.port = _next_port
	_next_port += 2
	for command: Array in BenchPlan.commands(job.test, job.run, _settings, job.port, job.out_dir):
		var process_name: String = command[0]
		var args: PackedStringArray = ["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"--log-file", job.out_dir.path_join(process_name + ".log"), "--"]
		args.append_array(command[1])
		var pid: int = OS.create_process(OS.get_executable_path(), args)
		job.pids.append(pid)
		if process_name != "proxy":
			job.waiting.append(pid)
		OS.delay_msec(_START_GAP_MS if process_name == "host" else 50)
	job.deadline_ms = Time.get_ticks_msec() + (_settings["seconds"].to_int() + 30) * 1000
	_active.append(job)


func _close(job: Job, expired: bool) -> void:
	# Solo procesos que lanzó este banco.
	for pid: int in job.pids:
		if OS.is_process_running(pid):
			OS.kill(pid)
	_active.erase(job)
	var run: RunSummary.Run = RunSummary.read_run(job.out_dir)
	_broken = _broken or expired \
		or (BenchPlan.expects_movement(job.test) and not run.stuck.is_empty()) \
		or run.views < BenchPlan.players_for(job.test)
	print("%s #%d: %s" % [job.test, job.run, "SE CORTÓ POR TIEMPO" if expired else
		"correcciones/min %.1f (debuff %.1f, error máx %.2f m) | impactos %d/%d | anfitrión p95 %.2f ms, %.1f re-sim | ping %.0f ms | anfitrión %.0f kB/s" % [
		run.corrections_per_min, run.near_debuff_per_min, run.max_error_m, run.confirmed, run.seen,
		run.sim_p95_ms, run.resim_mean, run.total_ping_ms, run.host_sent_kbps]])


func _abort(message: String) -> void:
	printerr(message)
	_failed = true
	quit(2)
