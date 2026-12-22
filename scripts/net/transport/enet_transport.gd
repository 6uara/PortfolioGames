class_name EnetTransport
extends NetTransport
## Banco de pruebas: todo en una sola PC. El lag lo pone lag_proxy en el medio.

var _peer: ENetMultiplayerPeer
var _started_ms: int = 0
var _bytes_sent: int = 0
var _bytes_received: int = 0


func host(options: LaunchOptions) -> void:
	_peer = ENetMultiplayerPeer.new()
	var error: Error = _peer.create_server(options.port, options.max_players - 1)
	if error != OK:
		failed.emit("No se pudo abrir el puerto %d (error %d)" % [options.port, error])
		return
	_finish()


func join(options: LaunchOptions) -> void:
	var address: String = options.connect_address
	var port: int = address.get_slice(":", 1).to_int() if address.contains(":") else options.port
	_peer = ENetMultiplayerPeer.new()
	var error: Error = _peer.create_client(address.get_slice(":", 0), port)
	if error != OK:
		failed.emit("No se pudo conectar a %s (error %d)" % [address, error])
		return
	_finish()


func ping_ms() -> float:
	if _peer == null or _peer.get_unique_id() == 1:
		return 0.0
	var server: ENetPacketPeer = _peer.get_peer(1)
	return server.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME) if server != null else -1.0


func traffic() -> Dictionary[String, Variant]:
	_accumulate()
	var seconds: float = maxf((Time.get_ticks_msec() - _started_ms) / 1000.0, 0.001)
	return {
		"bytes_sent_per_s": _bytes_sent / seconds,
		"bytes_received_per_s": _bytes_received / seconds,
	}


func close() -> void:
	if _peer != null:
		_peer.close()
		_peer = null


func _finish() -> void:
	_started_ms = Time.get_ticks_msec()
	_peer.peer_connected.connect(_disable_throttle)
	peer_ready.emit(_peer)
	status_changed.emit("ENet local")


## ENet descarta a propósito paquetes no confiables cuando varía la demora. Eso
## sumaría pérdida que no pedimos: la única pérdida tiene que ser la del proxy.
func _disable_throttle(id: int) -> void:
	var remote: ENetPacketPeer = _peer.get_peer(id)
	if remote != null:
		remote.throttle_configure(5000, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)


func _accumulate() -> void:
	if _peer == null or _peer.host == null:
		return
	_bytes_sent += int(_peer.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA))
	_bytes_received += int(_peer.host.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA))
