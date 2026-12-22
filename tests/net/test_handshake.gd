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


func test_launch_options_reject_typos() -> void:
	for bad: String in ["--rrt=100", "--transport=lan", "--weapon=bow", "--bot=x", "--debuff=x"]:
		assert_eq(LaunchOptions.parse([bad]).errors.size(), 1, bad)
