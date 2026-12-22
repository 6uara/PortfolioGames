extends _NetworkSynchronizationServer
## Reemplaza (como autoload) el envío de estados de rollback de netfox. El resto del
## addon queda igual y sin modificar.
##
## netfox arma, compara, copia y serializa el estado por separado para cada peer.
## Acá todos los invitados reciben lo mismo, así que se arma una vez y se manda a
## todos: con 8 jugadores ese trabajo era casi todo el tick del anfitrión.
##
## Un paquete: tick (u32) y, por jugador, su peer id (u32) y su PlayerState. Solo van
## los jugadores cuyo estado para ese tick es nuevo o cambió al re-simular.

const _STATE_PROPERTY: NodePath = ^"packed_state"
const _ENTRY_BYTES: int = 4 + PlayerState.SIZE * 4
## Por debajo de los 1200 bytes que entran en un paquete UDP de Steam sin partirse.
const _MAX_PACKET_BYTES: int = 1100

var _cmd_players: _NetworkCommandServer.Command
## tick -> (jugador -> último estado enviado para ese tick)
var _sent: Dictionary[int, Dictionary] = {}


func _ready() -> void:
	super()
	_cmd_players = _command_server.register_command(
		_handle_players, MultiplayerPeer.TRANSFER_MODE_UNRELIABLE)


func reset() -> void:
	super()
	_sent.clear()


func _synchronize_state(tick: int) -> void:
	# Un invitado guarda como autoritativo lo que recibe: sin esto lo volvería a emitir.
	if not multiplayer.is_server():
		return
	var peers: PackedInt32Array = multiplayer.get_peers()
	var snapshot: _Snapshot = _history_server._get_rollback_state_snapshot(tick)
	if peers.is_empty() or snapshot == null:
		return
	if not _sent.has(tick):
		_sent[tick] = {}
		_sent.erase(tick - NetworkRollback.history_limit)
	var already_sent: Dictionary = _sent[tick]

	var packet := PackedByteArray()
	for subject: Object in snapshot.get_auth_subjects():
		var player := subject as NetPlayer
		if player == null:
			continue
		var state: PackedFloat32Array = snapshot.get_property(player, _STATE_PROPERTY)
		if state.is_empty() or already_sent.get(player) == state:
			continue
		already_sent[player] = state
		if packet.size() + _ENTRY_BYTES > _MAX_PACKET_BYTES:
			_send(packet, peers)
			packet = PackedByteArray()
		if packet.is_empty():
			packet.resize(4)
			packet.encode_u32(0, tick)
		packet.append_array(PackedInt32Array([player.peer_id]).to_byte_array())
		packet.append_array(state.to_byte_array())
	if not packet.is_empty():
		_send(packet, peers)


func _send(packet: PackedByteArray, peers: PackedInt32Array) -> void:
	for peer: int in peers:
		_cmd_players.send(packet, peer)


func _handle_players(sender: int, data: PackedByteArray) -> void:
	if sender != 1 or data.size() < 4 or (data.size() - 4) % _ENTRY_BYTES != 0:
		return
	var snapshot := _Snapshot.new(data.decode_u32(0))
	for offset: int in range(4, data.size(), _ENTRY_BYTES):
		var player: NetPlayer = NetPlayer.by_peer.get(data.decode_s32(offset))
		# Puede llegar un estado antes que el aviso de que ese jugador apareció.
		if not is_instance_valid(player):
			continue
		snapshot.set_property(player, _STATE_PROPERTY,
			data.slice(offset + 4, offset + _ENTRY_BYTES).to_float32_array())
		snapshot.set_auth(player, true)
	if not snapshot.is_empty():
		_ingest_state(sender, snapshot)
