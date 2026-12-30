extends GutTest
## Control de versión al entrar (N0.7) y argumentos de consola (spec §1).


func test_same_build_enters() -> void:
	assert_eq(Session.handshake_problem(Balance.build_version(), Balance.fingerprint()), "")


func test_other_version_or_balance_is_rejected() -> void:
	assert_string_contains(
		Session.handshake_problem("otra", Balance.fingerprint()), "Versiones distintas")
	assert_string_contains(
		Session.handshake_problem(Balance.build_version(), "otra"), "CSV de balance")


func test_launch_options() -> void:
	var guest: LaunchOptions = LaunchOptions.parse(
		["--connect=127.0.0.1:7778", "--bot=grapple", "--seconds=60", "--debuff-delay=0"])
	assert_eq(guest.transport, "enet", "--connect implica ENet")
	assert_true(guest.wants_game())
	assert_eq(guest.debuff_delay_ticks(), 0, "0 es un valor, no 'sin poner'")
	assert_eq(guest.errors.size(), 0)

	var empty: LaunchOptions = LaunchOptions.parse([])
	assert_eq(empty.transport, "steam")
	assert_false(empty.wants_game(), "Sin argumentos va a la pantalla de inicio")
	assert_eq(empty.debuff_delay_ticks(), Balance.NETWORK.debuff_delay_ticks)


func test_match_mode_defaults_to_four() -> void:
	assert_eq(LaunchOptions.parse(["--host", "--mode=match"]).max_players, 4)
	assert_eq(LaunchOptions.parse(["--host", "--mode=match", "--max-players=2"]).max_players, 2)
	assert_eq(LaunchOptions.parse(["--host"]).mode, LaunchOptions.MODE_NET)


func test_launch_options_reject_typos() -> void:
	for bad: String in ["--rrt=100", "--transport=lan", "--weapon=bow", "--bot=x", "--debuff=x", "--mode=x"]:
		assert_eq(LaunchOptions.parse([bad]).errors.size(), 1, bad)


func test_steam_status_both_shapes() -> void:
	assert_eq(SteamTransport.find_status({"ping": 40})["ping"], 40)
	assert_eq(SteamTransport.find_status({"response": 1, "real_time": {"ping": 41}})["ping"], 41)
	assert_eq(SteamTransport.find_status({}), {})


## Si cambia la versión de GodotSteam y desaparece algo que usamos, se ve acá.
func test_godotsteam_api() -> void:
	assert_true(SteamTransport.is_available(), "Falta addons/godotsteam")
	for method: String in ["steamInitEx", "run_callbacks", "createLobby", "joinLobby", "leaveLobby",
			"getLobbyOwner", "getRelayNetworkStatus", "initRelayNetworkAccess",
			"setGlobalConfigValueInt32", "setGlobalConfigValueFloat",
			"getConnectionRealTimeStatus", "activateGameOverlayInviteDialog"]:
		assert_true(ClassDB.class_has_method("Steam", method), method)
	for method: String in ["create_host", "create_client", "get_peer", "set_no_nagle"]:
		assert_true(ClassDB.class_has_method("SteamMultiplayerPeer", method), method)
	assert_eq(ClassDB.class_get_integer_constant("Steam", "NETWORKING_CONFIG_FAKE_PACKET_LAG_SEND"),
		SteamTransport._CONFIG_LAG_SEND)
