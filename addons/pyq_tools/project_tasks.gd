@tool
class_name ProjectTasks
extends RefCounted
## Tareas del proyecto. Las usan el panel del editor y tools/pyq.gd (consola), así los
## dos hacen exactamente lo mismo.

const GAME_PORT: int = 7777
const PROXY_PORT: int = 7778
const LOG_DIR: String = "user://pyq_tools"
const WINDOW_SIZE: Vector2i = Vector2i(960, 540)


## Un proceso para lanzar: nombre corto y argumentos para Godot.
class Launch:
	extends RefCounted
	var name: String = ""
	var args: PackedStringArray = []

	func _init(p_name: String, p_args: PackedStringArray) -> void:
		name = p_name
		args = p_args


static func project_args() -> PackedStringArray:
	return ["--path", ProjectSettings.globalize_path("res://")]


## CSV -> .tres. Devuelve los errores; vacío = todo bien.
static func import_balance() -> PackedStringArray:
	var importer := BalanceImporter.new()
	var resources: Dictionary[String, Resource] = importer.build_all()
	var errors: PackedStringArray = importer.errors.duplicate()
	if not errors.is_empty():
		return errors
	DirAccess.make_dir_recursive_absolute(BalanceImporter.OUT_DIR)
	for path: String in resources:
		var error: Error = ResourceSaver.save(resources[path], path)
		if error != OK:
			errors.append("No se pudo guardar %s (error %d)" % [path, error])
	return errors


## Anfitrión, proxy de lag y `guests` invitados, cada uno en su ventana. Con `bots`, los
## invitados se mueven solos y se puede jugar de a uno.
static func local_game(guests: int, rtt_ms: float, loss_percent: float, bots: bool,
		match_mode: bool = false) -> Array[Launch]:
	var result: Array[Launch] = []
	result.append(Launch.new("anfitrion", _window(0) + PackedStringArray(["--",
		"--transport=enet", "--host", "--port=%d" % GAME_PORT, "--mode=" + ("match" if match_mode else "net"),
		"--max-players=%d" % (guests + 1)])))
	result.append(Launch.new("proxy", project_args() + PackedStringArray(["--headless", "--",
		"--proxy", "--listen=%d" % PROXY_PORT, "--target=127.0.0.1:%d" % GAME_PORT,
		"--rtt=%s" % rtt_ms, "--loss=%s" % loss_percent, "--jitter=5"])))
	for i: int in guests:
		var args: PackedStringArray = _window(i + 1)
		args.append_array(["--", "--connect=127.0.0.1:%d" % PROXY_PORT, "--seed=%d" % (i + 2)])
		if bots:
			args.append("--bot=" + ("fight" if match_mode else "ground"))
		result.append(Launch.new("invitado%d" % (i + 1), args))
	return result


static func tests() -> Launch:
	return Launch.new("tests", PackedStringArray(["--headless"]) + project_args()
		+ PackedStringArray(["-s", "addons/gut/gut_cmdln.gd", "-gexit"]))


static func bench(test_names: String, seconds: int, runs: int, out_dir: String) -> Launch:
	return Launch.new("banco", PackedStringArray(["--headless"]) + project_args()
		+ PackedStringArray(["-s", "tools/bench.gd", "--", "--tests=" + test_names,
			"--seconds=%d" % seconds, "--runs=%d" % runs, "--out=" + out_dir]))


## Lanza el proceso con su log en LOG_DIR. Devuelve el pid, o -1.
static func run(launch: Launch) -> int:
	DirAccess.make_dir_recursive_absolute(LOG_DIR)
	var path: String = log_path(launch.name)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	# --log-file va antes de "--": lo que sigue es del juego.
	var args: PackedStringArray = ["--log-file", ProjectSettings.globalize_path(path)]
	args.append_array(launch.args)
	return OS.create_process(OS.get_executable_path(), args)


static func log_path(name: String) -> String:
	return LOG_DIR.path_join(name + ".log")


## Las ventanas en grilla, para verlas a la vez.
static func _window(index: int) -> PackedStringArray:
	var cell := Vector2i(index % 2, index / 2)
	return project_args() + PackedStringArray(["--windowed",
		"--resolution", "%dx%d" % [WINDOW_SIZE.x, WINDOW_SIZE.y],
		"--position", "%d,%d" % [cell.x * WINDOW_SIZE.x, 40 + cell.y * WINDOW_SIZE.y]])
