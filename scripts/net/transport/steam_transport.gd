class_name SteamTransport
extends NetTransport
## Sala de Steam entre amigos; la PC del anfitrión es el servidor (spec §1.1).
##
## GodotSteam se usa de forma dinámica: sin la extensión el proyecto igual abre y
## corre por ENet. No usa host_with_lobby ni connect_to_lobby porque conectan a
## todos entre sí, y acá todo pasa por el anfitrión.

const TEST_APP_ID: int = 480
const LOBBY_TYPE_FRIENDS_ONLY: int = 1
const RESULT_OK: int = 1
const ENTER_RESPONSE_SUCCESS: int = 1
const RELAY_CURRENT: int = 100

# Claves de ESteamNetworkingConfigValue y sus tipos (steamnetworkingtypes.h).
const _CONFIG_LOSS_SEND: int = 2
const _CONFIG_LOSS_RECV: int = 3
const _CONFIG_LAG_SEND: int = 4
const _CONFIG_LAG_RECV: int = 5

var _steam: Object
var _peer: MultiplayerPeer
var _options: LaunchOptions
var _is_host: bool = false
var _lobby_id: int = 0
var _relay_status: int = 0


static func is_available() -> bool:
	return Engine.has_singleton("Steam") and ClassDB.class_exists("SteamMultiplayerPeer")


func host(options: LaunchOptions) -> void:
	_options = options
	_is_host = true
	if _start_steam():
		status_changed.emit("Creando sala de Steam...")
		_steam.call("createLobby", LOBBY_TYPE_FRIENDS_ONLY, options.max_players)


func join(options: LaunchOptions) -> void:
	_options = options
	_is_host = false
	if _start_steam():
		status_changed.emit("Entrando a la sala %d..." % options.lobby_id)
		_steam.call("joinLobby", options.lobby_id)


func lobby_id() -> int:
	return _lobby_id


## Steam aplica estos valores a todo el proceso: alcanza con ponerlos en el invitado.
func apply_lag(rtt_ms: float, loss_percent: float) -> bool:
	if _steam == null:
		return false
	var each_way: int = roundi(maxf(rtt_ms, 0.0) / 2.0)
	_steam.call("setGlobalConfigValueInt32", _CONFIG_LAG_SEND, each_way)
	_steam.call("setGlobalConfigValueInt32", _CONFIG_LAG_RECV, each_way)
	_steam.call("setGlobalConfigValueFloat", _CONFIG_LOSS_SEND, loss_percent)
	_steam.call("setGlobalConfigValueFloat", _CONFIG_LOSS_RECV, loss_percent)
	return true


func ping_ms() -> float:
	return -1.0 if _is_host else float(_connection_status(1).get("ping", -1))


func traffic() -> Dictionary[String, Variant]:
	var sent: float = 0.0
	var received: float = 0.0
	for peer_id: int in multiplayer.get_peers():
		var status: Dictionary = _connection_status(peer_id)
		sent += float(status.get("bytes_out_per_second", 0.0))
		received += float(status.get("bytes_in_per_second", 0.0))
	return {"bytes_sent_per_s": sent, "bytes_received_per_s": received}


func open_invite() -> void:
	if _steam != null and _lobby_id != 0:
		_steam.call("activateGameOverlayInviteDialog", _lobby_id)


func close() -> void:
	if _steam == null:
		return
	apply_lag(0.0, 0.0)
	if _lobby_id != 0:
		_steam.call("leaveLobby", _lobby_id)
		_lobby_id = 0
	if _peer != null:
		_peer.close()
		_peer = null


func _process(_delta: float) -> void:
	if _steam == null:
		return
	_steam.call("run_callbacks")
	var relay: int = _steam.call("getRelayNetworkStatus")
	if relay != _relay_status:
		_relay_status = relay
		status_changed.emit("Relay de Steam: %s" % ("listo" if relay == RELAY_CURRENT \
			else "conectando (%d)" % relay))


func _start_steam() -> bool:
	if _steam != null:
		return true
	if not is_available():
		failed.emit("Falta GodotSteam en addons/. Ver README, sección Steam.")
		return false
	var steam: Object = Engine.get_singleton("Steam")
	var result: Dictionary = steam.call("steamInitEx", TEST_APP_ID, false)
	if int(result.get("status", -1)) != 0:
		failed.emit("Steam no inició: %s. ¿Está abierto y con la sesión iniciada?" \
			% result.get("verbal", result))
		return false
	_steam = steam
	_steam.call("initRelayNetworkAccess")
	_steam.connect("lobby_created", _on_lobby_created)
	_steam.connect("lobby_joined", _on_lobby_joined)
	_steam.connect("join_requested", _on_join_requested)
	return true


func _on_lobby_created(result: int, created_id: int) -> void:
	if result != RESULT_OK:
		failed.emit("Steam no dejó crear la sala (código %d). " % result
			+ "Con el App ID 480 puede pasar: ver README, sección Steam.")
		return
	_lobby_id = created_id
	if _create_peer() and _finish(_peer.call("create_host", 0)):
		print("Sala de Steam: %d" % _lobby_id)
		status_changed.emit("Sala %d" % _lobby_id)


func _on_lobby_joined(joined_id: int, _permissions: int, _locked: bool, response: int) -> void:
	# El que crea la sala también recibe este aviso.
	if _is_host:
		return
	if response != ENTER_RESPONSE_SUCCESS:
		failed.emit("No se pudo entrar a la sala (código %d)" % response)
		return
	_lobby_id = joined_id
	var owner_id: int = _steam.call("getLobbyOwner", joined_id)
	if _create_peer() and _finish(_peer.call("create_client", owner_id, 0)):
		status_changed.emit("Conectando con el anfitrión...")


## El amigo aceptó la invitación desde Steam con el juego ya abierto.
func _on_join_requested(requested_id: int, _friend_id: int) -> void:
	if _is_host or _options == null:
		return
	_options.lobby_id = requested_id
	join(_options)


func _create_peer() -> bool:
	_peer = ClassDB.instantiate("SteamMultiplayerPeer") as MultiplayerPeer
	if _peer == null:
		failed.emit("GodotSteam no trae SteamMultiplayerPeer: hace falta la versión 4.24 o más nueva")
		return false
	# Sin esto Steam junta paquetes chicos y suma demora.
	_peer.set("no_nagle", true)
	return true


func _finish(error: Error) -> bool:
	if error != OK:
		failed.emit("Steam no pudo abrir la conexión (error %d)" % error)
		return false
	peer_ready.emit(_peer)
	return true


func _connection_status(peer_id: int) -> Dictionary:
	if _steam == null or _peer == null:
		return {}
	var connection: Object = _peer.call("get_peer", peer_id)
	if connection == null:
		return {}
	return find_status(_steam.call(
		"getConnectionRealTimeStatus", connection.call("get_connection_handle"), 0, true))


## SUPUESTO: según la versión de GodotSteam, los datos vienen sueltos o adentro de otro
## diccionario. Sin Steam abierto no se pudo confirmar cuál usa la 4.24: sirven los dos.
static func find_status(response: Dictionary) -> Dictionary:
	if response.has("ping"):
		return response
	for value: Variant in response.values():
		if value is Dictionary and (value as Dictionary).has("ping"):
			return value
	return {}
