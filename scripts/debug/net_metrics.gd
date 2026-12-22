class_name NetMetrics
extends Node
## Mide y guarda los CSV de una corrida (spec §12). Solo escucha señales: nunca
## cambia la simulación.


class Prediction:
	extends RefCounted
	var position: Vector3 = Vector3.ZERO
	var state: int = 0
	var grappling: bool = false
	var life: int = 0
	var debuff_start: int = -1


class PendingShot:
	extends RefCounted
	var row: Array = []
	var created_tick: int = 0


const CORRECTIONS_HEADER: Array[String] = [
	"tick", "error_m", "state", "grappling", "near_debuff", "life_changed"]
const SHOTS_HEADER: Array[String] = [
	"tick", "shooter", "weapon", "client_hit", "server_hit", "zone", "view_age_ms", "target_speed"]
const SERVER_HEADER: Array[String] = ["tick", "sim_ms", "resim_ticks", "players"]
const _KEEP_PREDICTIONS: int = 600
const _SHOT_TIMEOUT_TICKS: int = 120
const _IN_FLIGHT_TICKS: int = 30

@export var session: Session

var events := CorrectionEvents.new()
var last_error_m: float = 0.0
var last_sim_ms: float = 0.0
var recording: bool = false
var shots_seen: int = 0
var shots_confirmed: int = 0
var grapples: int = 0
var real_ping_ms: float = -1.0
var mobility := MobilityCheck.new()

var _predictions: Dictionary[int, Prediction] = {}
var _corrections: Array[Array] = []
var _shots: Array[Array] = []
var _server_ticks: Array[Array] = []
var _pending_shots: Dictionary[int, PendingShot] = {}
var _loop_start_usec: int = 0
var _resim_ticks: int = 0
var _record_start_msec: int = 0
var _was_grappling: bool = false


func _ready() -> void:
	NetworkTime.before_tick_loop.connect(func() -> void: _loop_start_usec = Time.get_ticks_usec())
	NetworkRollback.on_process_tick.connect(func(_tick: int) -> void: _resim_ticks += 1)
	NetworkTime.after_tick_loop.connect(_after_tick_loop)
	session.player_added.connect(_on_player_added)
	session.truth_received.connect(_on_truth)
	session.shot_confirmed.connect(_on_shot_confirmed)


func start_recording() -> void:
	recording = true
	events = CorrectionEvents.new()
	shots_seen = 0
	shots_confirmed = 0
	grapples = 0
	_corrections.clear()
	_shots.clear()
	_server_ticks.clear()
	_pending_shots.clear()
	mobility = MobilityCheck.new()
	for player: NetPlayer in session.all_players():
		mobility.add(player.peer_id, player.spawn_transform.origin, player.input.source != null)
	_record_start_msec = Time.get_ticks_msec()
	# Vacía los contadores acumulados durante la conexión.
	if session.transport != null:
		session.transport.traffic()


func recorded_seconds() -> float:
	return (Time.get_ticks_msec() - _record_start_msec) / 1000.0 if recording else 0.0


func save(dir: String) -> void:
	recording = false
	for tick: int in _pending_shots:
		# La respuesta de los últimos disparos todavía estaba en viaje: no es una falla.
		if NetworkTime.tick - tick > _IN_FLIGHT_TICKS:
			_shots.append(_pending_shots[tick].row)
	_pending_shots.clear()
	DirAccess.make_dir_recursive_absolute(dir)
	var is_host: bool = session.options.host
	if not is_host:
		_write_csv(dir.path_join("corrections.csv"), CORRECTIONS_HEADER, _corrections)
	else:
		_write_csv(dir.path_join("server_ticks.csv"), SERVER_HEADER, _server_ticks)
	_write_csv(dir.path_join("shots.csv"), SHOTS_HEADER, _shots)
	_write_run_json(dir.path_join("run.json"), is_host)
	print("Corrida guardada en ", ProjectSettings.globalize_path(dir))


# --- Correcciones ---

func _on_player_added(player: NetPlayer) -> void:
	if not player.is_local():
		return
	_predictions.clear()
	player.ticked.connect(_on_own_tick.bind(player))
	player.shot_fired.connect(_on_own_shot.bind(player))
	session.request_truth()


## `ticked` sale solo la primera vez: es la predicción, sin corregir.
func _on_own_tick(tick: int, player: NetPlayer) -> void:
	var prediction := Prediction.new()
	prediction.position = player.position
	prediction.state = player.movement.state
	prediction.grappling = player.grapple.is_grappling
	prediction.life = player.life
	prediction.debuff_start = player.status.latest_start_tick()
	_predictions[tick + 1] = prediction
	_predictions.erase(tick - _KEEP_PREDICTIONS)
	if prediction.grappling and not _was_grappling and recording:
		grapples += 1
	_was_grappling = prediction.grappling


func _on_truth(first_tick: int, present: PackedByteArray, positions: PackedVector3Array) -> void:
	var player: NetPlayer = session.local_player()
	if player == null:
		return
	var window: int = roundi(Balance.NETWORK.near_debuff_window_s * NetworkTime.tickrate)
	for i: int in present.size():
		var tick: int = first_tick + i
		if present[i] == 0 or not _predictions.has(tick):
			continue
		var prediction: Prediction = _predictions[tick]
		last_error_m = prediction.position.distance_to(positions[i])
		# El debuff puede haberse conocido después de predecir: vale también el actual.
		var near_debuff: bool = _is_near(tick, prediction.debuff_start, window) \
			or _is_near(tick, player.status.latest_start_tick(), window)
		if not recording:
			continue
		events.push(last_error_m, near_debuff)
		_corrections.append([tick, "%.4f" % last_error_m, prediction.state,
			int(prediction.grappling), int(near_debuff), int(prediction.life != player.life)])


static func _is_near(tick: int, start_tick: int, window: int) -> bool:
	return start_tick >= 0 and absi(tick - start_tick) <= window


# --- Disparos ---

func _on_own_shot(tick: int, result: ShotResolver.Result, frame: InputFrame, _origin: Vector3,
		player: NetPlayer) -> void:
	if not recording:
		return
	shots_seen += int(result.is_hit())
	var pending := PendingShot.new()
	pending.created_tick = tick
	pending.row = [tick, player.peer_id, Balance.WEAPON_NAMES[player.weapon.weapon_id],
		int(result.is_hit()), 0, "sin_respuesta",
		"%.1f" % ((tick - frame.view_tick) * NetworkTime.ticktime * 1000.0),
		"%.2f" % result.target_speed]
	_pending_shots[tick] = pending
	if player.peer_id == 1:
		_on_shot_confirmed(tick, result.zone, result.damage)


func _on_shot_confirmed(tick: int, zone: StringName, _damage: float) -> void:
	if not _pending_shots.has(tick):
		return
	var row: Array = _pending_shots[tick].row
	_pending_shots.erase(tick)
	row[4] = int(zone != HitMath.ZONE_NONE)
	row[5] = str(zone)
	shots_confirmed += int(row[3] == 1 and row[4] == 1)
	_shots.append(row)


# --- Costo del anfitrión ---

func _after_tick_loop() -> void:
	last_sim_ms = (Time.get_ticks_usec() - _loop_start_usec) / 1000.0
	if recording and session.options.host:
		_server_ticks.append([NetworkTime.tick, "%.3f" % last_sim_ms, _resim_ticks,
			session.all_players().size()])
	_resim_ticks = 0
	if recording:
		for player: NetPlayer in session.all_players():
			mobility.observe(player.peer_id, player.position)
	for tick: int in _pending_shots.keys():
		if tick < NetworkTime.tick - _SHOT_TIMEOUT_TICKS:
			_shots.append(_pending_shots[tick].row)
			_pending_shots.erase(tick)


# --- Archivos ---

func _write_csv(path: String, header: Array[String], rows: Array[Array]) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("No se pudo escribir %s" % path)
		return
	file.store_line(",".join(header))
	for row: Array in rows:
		file.store_line(",".join(row.map(func(value: Variant) -> String: return str(value))))


func _write_run_json(path: String, is_host: bool) -> void:
	var data: Dictionary[String, Variant] = {
		"build": Balance.build_version(),
		"fingerprint": Balance.fingerprint(),
		"netfox": _addon_version("netfox"),
		"transport": session.options.transport,
		"role": "host" if is_host else "guest",
		"seconds": recorded_seconds_at_save(),
		"grapples": grapples,
		"peer": multiplayer.get_unique_id(),
		"players": mobility.to_array(),
		"real_ping_ms": real_ping_ms,
		"total_ping_ms": NetworkTime.remote_rtt * 1000.0,
		"transport_ping_ms": session.transport.ping_ms() if session.transport != null else -1.0,
		"cpu": OS.get_processor_name(),
		"cpu_threads": OS.get_processor_count(),
		"options": session.options.to_dictionary(),
	}
	if session.transport != null:
		data.merge(session.transport.traffic())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "\t"))


func recorded_seconds_at_save() -> float:
	return (Time.get_ticks_msec() - _record_start_msec) / 1000.0


static func _addon_version(addon: String) -> String:
	var config := ConfigFile.new()
	if config.load("res://addons/%s/plugin.cfg" % addon) != OK:
		return "?"
	return config.get_value("plugin", "version", "?")
