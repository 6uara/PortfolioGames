extends SceneTree
## Lanzador de consola. Se usa a través de `./pyq` (Linux, macOS) o `pyq.bat` (Windows).

const _HELP: String = """Uso: pyq <tarea> [opciones]

  jugar [--invitados=1] [--ping=100] [--perdida=1] [--bots] [--2v2]
                 Abre anfitrión, proxy de lag e invitados en esta PC
  balance        Regenera los .tres desde los CSV
  tests          Corre todos los tests
  movilidad      Comprueba con 4 jugadores que nadie quede trabado
  medir [prueba,prueba] [--segundos=60] [--corridas=1]
                 Mide la red con bots. Sin prueba: ground,grapple
  resumen [carpeta]
                 Muestra la tabla de una carpeta de corridas
  exportar       Arma los builds en builds/"""

var _pids: Array[int] = []


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var task: String = args[0] if not args.is_empty() else ""
	var options: Dictionary[String, String] = {}
	var names: PackedStringArray = []
	for arg: String in args.slice(1):
		if arg.begins_with("--"):
			options[arg.trim_prefix("--").get_slice("=", 0)] = arg.get_slice("=", 1)
		else:
			names.append(arg)
	match task:
		"jugar":
			for launch: ProjectTasks.Launch in ProjectTasks.local_game(
					options.get("invitados", "1").to_int(), options.get("ping", "100").to_float(),
					options.get("perdida", "1").to_float(), options.has("bots"),
					options.has("2v2")):
				_pids.append(ProjectTasks.run(launch))
			print("Partida abierta. Se cierra todo al cerrar la ventana del anfitrión.")
		"balance":
			var errors: PackedStringArray = ProjectTasks.import_balance()
			for error: String in errors:
				printerr(error)
			print("Balance importado." if errors.is_empty() else "No se guardó nada.")
			_finish(0 if errors.is_empty() else 1)
		"tests":
			_forward(ProjectTasks.tests())
		"movilidad":
			_forward(ProjectTasks.bench("free_move", 15, 1, "runs/movilidad"))
		"medir":
			_forward(ProjectTasks.bench(names[0] if not names.is_empty() else "ground,grapple",
				options.get("segundos", "60").to_int(), options.get("corridas", "1").to_int(),
				"runs/medir"))
		"resumen":
			var folder: String = names[0] if not names.is_empty() else "runs/medir"
			print(RunSummary.report(folder if folder.is_absolute_path() else "res://" + folder))
			_finish(0)
		"exportar":
			_export()
		_:
			print(_HELP)
			_finish(0 if task.is_empty() or task == "ayuda" else 2)


func _process(_delta: float) -> bool:
	if _pids.is_empty():
		return false
	OS.delay_msec(200)
	if OS.is_process_running(_pids[0]):
		return false
	for pid: int in _pids:
		if OS.is_process_running(pid):
			OS.kill(pid)
	quit()
	return true


## Corre, espera y muestra la salida al terminar.
func _forward(launch: ProjectTasks.Launch) -> void:
	_finish(_execute_and_print(launch.args))


func _execute_and_print(args: PackedStringArray) -> int:
	var output: Array = []
	var code: int = OS.execute(OS.get_executable_path(), args, output, true)
	print("".join(output))
	return code


func _export() -> void:
	var presets := ConfigFile.new()
	if presets.load("res://export_presets.cfg") != OK:
		printerr("Falta export_presets.cfg")
		_finish(1)
		return
	for section: String in presets.get_sections():
		if section.ends_with(".options"):
			continue
		var preset: String = presets.get_value(section, "name")
		var path: String = presets.get_value(section, "export_path")
		DirAccess.make_dir_recursive_absolute("res://" + path.get_base_dir())
		print("Exportando %s..." % preset)
		var code: int = _execute_and_print(PackedStringArray(["--headless"])
			+ ProjectTasks.project_args() + PackedStringArray(["--export-release", preset, path]))
		if code != 0:
			printerr("Falló %s. ¿Están instaladas las plantillas de exportación de Godot 4.8?" % preset)
			_finish(1)
			return
	_finish(0)


func _finish(code: int) -> void:
	quit(code)
