extends GutTest
## El proxy demora y pierde lo que se le pide. Si esto miente, miente todo el banco.

const PROXY_PORT: int = 17911
const SERVER_PORT: int = 17912

var _proxy: LagProxy
var _server: PacketPeerUDP
var _client: PacketPeerUDP


func before_each() -> void:
	_proxy = LagProxy.new()
	add_child_autofree(_proxy)
	_proxy.set_process(false)
	_server = PacketPeerUDP.new()
	assert_eq(_server.bind(SERVER_PORT, "127.0.0.1"), OK)
	_client = PacketPeerUDP.new()
	_client.connect_to_host("127.0.0.1", PROXY_PORT)


func after_each() -> void:
	_proxy.close()
	_server.close()
	_client.close()


func test_delays_each_way() -> void:
	# 100 pedidos menos el ping propio del banco, mitad por sentido.
	var one_way_usec: int = int((100.0 - Balance.NETWORK.bench_base_rtt_ms) * 500.0)
	_start(100.0, 0.0)
	_client.put_packet("hola".to_utf8_buffer())
	await wait_seconds(0.05)
	_proxy.pump(0)
	_proxy.pump(one_way_usec - 1000)
	await wait_seconds(0.05)
	assert_eq(_server.get_available_packet_count(), 0, "Todavía en viaje")
	_proxy.pump(one_way_usec + 1)
	await wait_seconds(0.05)
	assert_eq(_server.get_available_packet_count(), 1)
	assert_eq(_server.get_packet().get_string_from_utf8(), "hola")

	_server.set_dest_address("127.0.0.1", _server.get_packet_port())
	_server.put_packet("chau".to_utf8_buffer())
	await wait_seconds(0.05)
	_proxy.pump(1_000_000)
	_proxy.pump(1_000_000 + one_way_usec + 1)
	await wait_seconds(0.05)
	assert_eq(_client.get_packet().get_string_from_utf8(), "chau", "Vuelve al que preguntó")


func test_loses_the_requested_share() -> void:
	_start(0.0, 10.0)
	for batch: int in 40:
		for i: int in 50:
			_client.put_packet(PackedByteArray([i]))
		await get_tree().process_frame
		_proxy.pump(Time.get_ticks_usec())
	assert_eq(_proxy.packets_seen, 2000)
	assert_between(100.0 * _proxy.packets_lost / _proxy.packets_seen, 7.5, 12.5)


func _start(rtt_ms: float, loss_percent: float) -> void:
	var options := LaunchOptions.new()
	options.rtt_ms = rtt_ms
	options.loss_percent = loss_percent
	options.listen_port = PROXY_PORT
	options.target_address = "127.0.0.1:%d" % SERVER_PORT
	assert_eq(_proxy.start(options), OK)
