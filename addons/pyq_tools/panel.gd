@tool
extends ScrollContainer
## Botones para lo que se hace todos los días, sin salir del editor.

const _RUNS_DIR: String = "res://runs"
const _POLL_S: float = 0.5
const _LOG_TAIL: int = 6000

var _pids: Dictionary[int, String] = {}
var _watched_log: String = ""
var _poll_left: float = 0.0

var _guests: SpinBox
var _rtt: SpinBox
var _loss: SpinBox
var _bots: CheckBox
var _bench_test: OptionButton
var _bench_seconds: SpinBox
var _bench_runs: SpinBox
var _status: Label
var _output: TextEdit


func _init() -> void:
	name = "Panel"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(column)

	_title(column, "Jugar en esta PC")
	_guests = _number(column, "Invitados", 1, 1, 3, 1)
	_rtt = _number(column, "Ping (ms)", 100, 0, 400, 10)
	_loss = _number(column, "Pérdida (%)", 1, 0, 20, 0.5)
	_bots = CheckBox.new()
	_bots.text = "Los invitados se mueven solos"
	column.add_child(_bots)
	_button(column, "Abrir partida", _play)
	_button(column, "Cerrar todo", _close_all)

	_title(column, "Datos y tests")
	_button(column, "Importar balance (CSV)", _import_balance)
	_button(column, "Correr tests", func() -> void: _watch(ProjectTasks.tests()))

	_title(column, "Medir la red")
	_bench_test = OptionButton.new()
	for test: String in BenchPlan.TESTS:
		_bench_test.add_item(test)
	_row(column, "Prueba", _bench_test)
	_bench_seconds = _number(column, "Segundos", 60, 10, 300, 5)
	_bench_runs = _number(column, "Corridas", 1, 1, 10, 1)
	_button(column, "Medir", _bench)
	_button(column, "Abrir carpeta de corridas", _open_runs)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_status)
	_output = TextEdit.new()
	_output.editable = false
	_output.custom_minimum_size.y = 220.0
	_output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_output)


func _exit_tree() -> void:
	_close_all()


func _process(delta: float) -> void:
	_poll_left -= delta
	if _poll_left > 0.0 or (_pids.is_empty() and _watched_log.is_empty()):
		return
	_poll_left = _POLL_S
	for pid: int in _pids.keys():
		if not OS.is_process_running(pid):
			_status.text = "Terminó: %s" % _pids[pid]
			_pids.erase(pid)
	if _watched_log.is_empty():
		return
	var text: String = FileAccess.get_file_as_string(_watched_log).right(_LOG_TAIL)
	if text != _output.text:
		_output.text = text
		_output.scroll_vertical = _output.get_line_count()
	if _pids.is_empty():
		_watched_log = ""


# --- Acciones ---

func _play() -> void:
	_close_all()
	for launch: ProjectTasks.Launch in ProjectTasks.local_game(
			int(_guests.value), _rtt.value, _loss.value, _bots.button_pressed):
		_run(launch)
	_status.text = "Partida abierta. En cada ventana hay que hacer clic para tomar el mouse; Esc lo suelta."


func _close_all() -> void:
	# Solo lo que abrió este panel.
	for pid: int in _pids:
		if OS.is_process_running(pid):
			OS.kill(pid)
	_pids.clear()
	_watched_log = ""


func _import_balance() -> void:
	var errors: PackedStringArray = ProjectTasks.import_balance()
	EditorInterface.get_resource_filesystem().scan()
	_status.text = "Balance importado." if errors.is_empty() else "Balance con errores: no se guardó."
	_output.text = "\n".join(errors)


func _bench() -> void:
	var test: String = _bench_test.get_item_text(_bench_test.selected)
	_watch(ProjectTasks.bench(test, int(_bench_seconds.value), int(_bench_runs.value),
		_RUNS_DIR.path_join("panel")))


func _open_runs() -> void:
	var path: String = ProjectSettings.globalize_path(_RUNS_DIR)
	DirAccess.make_dir_recursive_absolute(path)
	OS.shell_open(path)


## Lanza algo sin ventana y muestra su salida acá.
func _watch(launch: ProjectTasks.Launch) -> void:
	if not _pids.is_empty():
		_status.text = "Todavía hay algo corriendo. \"Cerrar todo\" lo corta."
		return
	_output.text = ""
	_watched_log = ProjectTasks.log_path(launch.name)
	_status.text = "Corriendo: %s" % launch.name
	_run(launch)


func _run(launch: ProjectTasks.Launch) -> void:
	var pid: int = ProjectTasks.run(launch)
	if pid > 0:
		_pids[pid] = launch.name
	else:
		_status.text = "No se pudo lanzar %s" % launch.name


# --- Controles ---

func _title(parent: Node, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"HeaderSmall"
	parent.add_child(label)


func _button(parent: Node, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)


func _number(parent: Node, text: String, value: float, low: float, high: float,
		step: float) -> SpinBox:
	var box := SpinBox.new()
	box.min_value = low
	box.max_value = high
	box.step = step
	box.value = value
	_row(parent, text, box)
	return box


func _row(parent: Node, text: String, control: Control) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	parent.add_child(row)
