class_name Session
extends Node
## Partida en curso: conexión, control de versión, jugadores y avisos confiables.
## No sabe si abajo hay Steam o ENet.

signal player_added(player: NetPlayer)
signal player_removed(player: NetPlayer)
signal ended(reason: String)
signal status_changed(text: String)
## Solo en el tirador: lo que decidió el servidor sobre su disparo.
signal shot_confirmed(tick: int, zone: StringName, damage: float)
## Solo en modo prueba: posiciones finales de este jugador según el servidor.
signal truth_received(first_tick: int, present: PackedByteArray, positions: PackedVector3Array)

const _ARENAS: Dictionary[String, String] = {
	LaunchOptions.MODE_NET: "res://scenes/arena_net.tscn",
	LaunchOptions.MODE_MATCH: "res://scenes/arena_match.tscn",
}
const TEAMS: int = 2
const _PLAYER_SCENE: PackedScene = preload("res://scenes/net_player.tscn")
## Cuánto espera el servidor para que el rechazo llegue antes de cortar.
const _REJECT_GRACE_S: float = 1.0
const _TRUTH_BATCH: int = 10

@export var players: Node
@export var director: MatchDirector

## Se carga recién cuando se sabe el modo: al crear la partida o al recibir la lista.
var arena: Arena
var options := LaunchOptions.new()
var transport: NetTransport
var is_running: bool = false

## Solo en el servidor: peer -> [lugar, arma].
var _roster: Dictionary[int, PackedInt32Array] = {}
var _truth_requests: Dictionary[int, TruthBatch] = {}
var _end_reason: String = ""


class TruthBatch:
	extends RefCounted
	var first_tick: int = 0
	var present := PackedByteArray()
	var positions := PackedVector3Array()


func _ready() -> void:
	NetworkTime.after_sync.connect(_on_synced)
	NetworkTime.after_tick_loop.connect(_send_truth)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.server_disconnected.connect(func() -> void: stop("Se cortó la conexión"))
	multiplayer.connection_failed.connect(func() -> void: stop("No se pudo conectar"))


func start(p_options: LaunchOptions) -> void:
	options = p_options
	_end_reason = ""
	transport = SteamTransport.new() if options.transport == "steam" else EnetTransport.new()
	transport.name = "Transport"
	add_child(transport)
	transport.peer_ready.connect(_on_peer_ready)
	transport.failed.connect(stop)
	transport.status_changed.connect(status_changed.emit)
	if options.host:
		_load_arena(options.mode)
		transport.host(options)
	else:
		transport.join(options)


func stop(reason: String) -> void:
	if transport == null:
		return
	is_running = false
	# Si el servidor ya explicó por qué, el corte que sigue no tapa ese motivo.
	var final_reason: String = _end_reason if not _end_reason.is_empty() else reason
	ended.emit(final_reason)
	for player: Node in players.get_children():
		player.queue_free()
	_roster.clear()
	_truth_requests.clear()
	# Nunca null: los nodos que se están liberando todavía preguntan quién son.
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	transport.close()
	transport.queue_free()
	transport = null


func local_player() -> NetPlayer:
	return player_of(multiplayer.get_unique_id())


func player_of(peer_id: int) -> NetPlayer:
	return players.get_node_or_null("Player%d" % peer_id) as NetPlayer


func all_players() -> Array[NetPlayer]:
	var result: Array[NetPlayer] = []
	for child: Node in players.get_children():
		if child is NetPlayer and not child.is_queued_for_deletion():
			result.append(child as NetPlayer)
	return result


## Servidor: agenda un debuff para dentro de unos ticks y avisa antes a todos, así
## los dos lados lo aplican en el mismo tick (spec §10).
func apply_status(peer_id: int, kind: int) -> void:
	if not multiplayer.is_server():
		return
	_announce_status.rpc(peer_id, kind, NetworkTime.tick + options.debuff_delay_ticks())


## Servidor: corre al jugador un metro sin avisarle (prueba del medidor, N1.4).
func nudge(peer_id: int, meters: float) -> void:
	var player: NetPlayer = player_of(peer_id)
	if multiplayer.is_server() and player != null:
		player.events.add(NetworkTime.tick, TickEvents.Kind.NUDGE, meters)


## Invitado: pide las posiciones finales para medir correcciones.
func request_truth() -> void:
	if not multiplayer.is_server():
		_request_truth.rpc_id(1)


# --- Conexión ---

func _on_peer_ready(peer: MultiplayerPeer) -> void:
	multiplayer.multiplayer_peer = peer


## El reloj de red ya está en hora: recién ahora se puede aparecer.
func _on_synced() -> void:
	is_running = true
	if multiplayer.is_server():
		_add_to_roster(1, Balance.weapon_id(options.weapon))
	else:
		_submit_handshake.rpc_id(1, Balance.build_version(), Balance.fingerprint(),
			Balance.weapon_id(options.weapon))


@rpc("any_peer", "reliable")
func _submit_handshake(version: String, fingerprint: String, weapon_id: int) -> void:
	if not multiplayer.is_server():
		return
	var peer_id: int = multiplayer.get_remote_sender_id()
	var problem: String = handshake_problem(version, fingerprint)
	if problem.is_empty() and _roster.size() >= options.max_players:
		problem = "La partida está llena"
	if not problem.is_empty():
		status_changed.emit("Se rechazó a un jugador. %s" % problem)
		_reject.rpc_id(peer_id, problem)
		await get_tree().create_timer(_REJECT_GRACE_S).timeout
		if multiplayer.has_multiplayer_peer() and peer_id in multiplayer.get_peers():
			multiplayer.multiplayer_peer.disconnect_peer(peer_id)
		return
	_add_to_roster(peer_id, clampi(weapon_id, 0, Balance.WEAPON_NAMES.size() - 1))


static func handshake_problem(version: String, fingerprint: String) -> String:
	if version != Balance.build_version():
		return "Versiones distintas. Anfitrión: %s. Invitado: %s." % [Balance.build_version(), version]
	if fingerprint != Balance.fingerprint():
		return "Los CSV de balance son distintos (anfitrión %s, invitado %s). " \
			% [Balance.fingerprint(), fingerprint] + "Copiá el mismo build en las dos PCs."
	return ""


@rpc("authority", "reliable")
func _reject(reason: String) -> void:
	_end_reason = reason
	stop(reason)


func _add_to_roster(peer_id: int, weapon_id: int) -> void:
	var used: Array[int] = []
	for entry: PackedInt32Array in _roster.values():
		used.append(entry[0])
	var slot: int = 0
	while slot in used:
		slot += 1
	_roster[peer_id] = PackedInt32Array([slot, weapon_id])
	_share_roster()


func _share_roster() -> void:
	_sync_players(_roster, options.mode)
	for peer_id: int in _roster:
		if peer_id != 1:
			_sync_players.rpc_id(peer_id, _roster, options.mode)


## Cada PC arma la misma lista de jugadores: agrega los que faltan y saca los que no están.
@rpc("authority", "reliable")
func _sync_players(roster: Dictionary[int, PackedInt32Array], mode: String) -> void:
	# El invitado juega lo que eligió el anfitrión.
	options.mode = mode
	_load_arena(mode)
	for player: NetPlayer in all_players():
		if not roster.has(player.peer_id):
			player_removed.emit(player)
			player.queue_free()
	for peer_id: int in roster:
		if player_of(peer_id) != null:
			continue
		var player: NetPlayer = _PLAYER_SCENE.instantiate()
		player.setup(peer_id, arena.spawn_transform(roster[peer_id][0]), roster[peer_id][1])
		if options.is_match():
			player.join_match(roster[peer_id][0] % TEAMS, director.schedule)
		players.add_child(player)
		if multiplayer.is_server():
			player.shot_fired.connect(_on_server_shot.bind(player))
		player_added.emit(player)


func _load_arena(mode: String) -> void:
	var path: String = _ARENAS.get(mode, _ARENAS[LaunchOptions.MODE_NET])
	if arena != null:
		if arena.scene_file_path == path:
			return
		get_parent().remove_child(arena)
		arena.queue_free()
	arena = (load(path) as PackedScene).instantiate()
	# Mismo nombre en todas las PCs: los nodos en red se encuentran por su ruta.
	arena.name = "Arena"
	get_parent().add_child(arena)


func _on_peer_disconnected(peer_id: int) -> void:
	_truth_requests.erase(peer_id)
	if multiplayer.is_server() and _roster.erase(peer_id):
		_share_roster()


# --- Avisos ---

@rpc("authority", "call_local", "reliable")
func _announce_status(peer_id: int, kind: int, start_tick: int) -> void:
	var player: NetPlayer = player_of(peer_id)
	if player != null:
		player.events.add(start_tick, TickEvents.Kind.STATUS, kind)


func _on_server_shot(tick: int, result: ShotResolver.Result, _frame: InputFrame, _origin: Vector3,
		shooter: NetPlayer) -> void:
	if shooter.peer_id == 1:
		shot_confirmed.emit(tick, result.zone, result.damage)
	else:
		_shot_result.rpc_id(shooter.peer_id, tick, result.zone, result.damage)


@rpc("authority", "reliable")
func _shot_result(tick: int, zone: StringName, damage: float) -> void:
	shot_confirmed.emit(tick, zone, damage)


# --- Medición ---

@rpc("any_peer", "reliable")
func _request_truth() -> void:
	if multiplayer.is_server():
		_truth_requests[multiplayer.get_remote_sender_id()] = null


## Manda ticks con suficiente antigüedad como para que ya no cambien.
func _send_truth() -> void:
	if _truth_requests.is_empty() or not NetworkEvents.is_server():
		return
	var tick: int = NetworkTime.tick - Balance.NETWORK.final_state_delay_ticks
	for peer_id: int in _truth_requests:
		var player: NetPlayer = player_of(peer_id)
		if player == null or tick < 0:
			continue
		var batch: TruthBatch = _truth_requests[peer_id]
		if batch == null:
			batch = TruthBatch.new()
			batch.first_tick = tick
			_truth_requests[peer_id] = batch
		# Una vuelta puede traer más de un tick: no se saltea ninguno.
		for missing: int in range(batch.first_tick + batch.present.size(), tick + 1):
			var sample: PoseSample = player.target.history.exact(missing)
			batch.present.append(1 if sample != null else 0)
			batch.positions.append(sample.position if sample != null else Vector3.ZERO)
		if batch.present.size() >= _TRUTH_BATCH:
			_truth.rpc_id(peer_id, batch.first_tick, batch.present, batch.positions)
			var next := TruthBatch.new()
			next.first_tick = tick + 1
			_truth_requests[peer_id] = next


@rpc("authority", "reliable")
func _truth(first_tick: int, present: PackedByteArray, positions: PackedVector3Array) -> void:
	truth_received.emit(first_tick, present, positions)
