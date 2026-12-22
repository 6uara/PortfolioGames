class_name LagProxy
extends Node
## Reenviador UDP con demora, variación y pérdida para el banco ENet (spec §11).
## Corre en su propio proceso, con un socket por invitado. Los paquetes pueden llegar
## desordenados: es parte de la prueba.


class Delayed:
	extends RefCounted
	var due_usec: int = 0
	var data: PackedByteArray
	var client: Client
	var to_server: bool = false


class Client:
	extends RefCounted
	var address: String = ""
	var port: int = 0
	var upstream := PacketPeerUDP.new()


var max_packet_bytes: int = 0
var packets_seen: int = 0
var packets_lost: int = 0

var _listen := PacketPeerUDP.new()
var _clients: Dictionary[String, Client] = {}
var _queue: Array[Delayed] = []
var _rng := RandomNumberGenerator.new()
var _one_way_ms: float = 0.0
var _jitter_ms: float = 0.0
var _loss: float = 0.0
var _target_host: String = ""
var _target_port: int = 0


func start(options: LaunchOptions) -> Error:
	_one_way_ms = maxf(options.rtt_ms - Balance.NETWORK.bench_base_rtt_ms, 0.0) * 0.5
	_jitter_ms = options.jitter_ms
	_loss = options.loss_percent / 100.0
	_rng.seed = options.random_seed
	_target_host = options.target_address.get_slice(":", 0)
	_target_port = options.target_address.get_slice(":", 1).to_int()
	return _listen.bind(options.listen_port)


func _process(_delta: float) -> void:
	pump(Time.get_ticks_usec())


func pump(now_usec: int) -> void:
	while _listen.get_available_packet_count() > 0:
		var data: PackedByteArray = _listen.get_packet()
		_enqueue(data, _client_for(_listen.get_packet_ip(), _listen.get_packet_port()), true, now_usec)
	for client: Client in _clients.values():
		while client.upstream.get_available_packet_count() > 0:
			_enqueue(client.upstream.get_packet(), client, false, now_usec)
	_deliver(now_usec)


func close() -> void:
	_listen.close()
	for client: Client in _clients.values():
		client.upstream.close()
	_clients.clear()


func stats() -> Dictionary[String, Variant]:
	return {"max_packet_bytes": max_packet_bytes, "packets": packets_seen, "lost": packets_lost}


func _client_for(address: String, port: int) -> Client:
	var key: String = "%s:%d" % [address, port]
	if not _clients.has(key):
		var client := Client.new()
		client.address = address
		client.port = port
		client.upstream.connect_to_host(_target_host, _target_port)
		_clients[key] = client
	return _clients[key]


func _enqueue(data: PackedByteArray, client: Client, to_server: bool, now_usec: int) -> void:
	packets_seen += 1
	max_packet_bytes = maxi(max_packet_bytes, data.size())
	if _rng.randf() < _loss:
		packets_lost += 1
		return
	var packet := Delayed.new()
	var delay_ms: float = maxf(_one_way_ms + _rng.randf_range(-_jitter_ms, _jitter_ms), 0.0)
	packet.due_usec = now_usec + int(delay_ms * 1000.0)
	packet.data = data
	packet.client = client
	packet.to_server = to_server
	_queue.append(packet)


func _deliver(now_usec: int) -> void:
	var due: Array[Delayed] = []
	var waiting: Array[Delayed] = []
	for packet: Delayed in _queue:
		if packet.due_usec <= now_usec:
			due.append(packet)
		else:
			waiting.append(packet)
	_queue = waiting
	due.sort_custom(func(a: Delayed, b: Delayed) -> bool: return a.due_usec < b.due_usec)
	for packet: Delayed in due:
		if packet.to_server:
			packet.client.upstream.put_packet(packet.data)
		else:
			_listen.set_dest_address(packet.client.address, packet.client.port)
			_listen.put_packet(packet.data)
