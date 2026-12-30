class_name LaunchOptions
extends RefCounted
## Argumentos de consola que van después de `--` (spec §1).

const MODE_NET: String = "net"
const MODE_MATCH: String = "match"
const MATCH_PLAYERS: int = 4
const NET_PLAYERS: int = 2

var transport: String = "steam"
var host: bool = false
var lobby_id: int = 0
var connect_address: String = ""
## "net" = prueba de red (Puerta A), "match" = partida 2v2. Manda el del anfitrión.
var mode: String = MODE_NET
var port: int = 7777
var proxy: bool = false
var listen_port: int = 7778
var target_address: String = "127.0.0.1:7777"
var rtt_ms: float = 0.0
var loss_percent: float = 0.0
var jitter_ms: float = 0.0
var weapon: String = "rifle"
var bot: String = ""
## A quién le apunta el bot `aim`: "target" (blanco del pasillo) o "rival".
var aim_at: String = "target"
var random_seed: int = 1
var seconds: float = 0.0
var warmup: float = 3.0
var out_dir: String = ""
var max_players: int = NET_PLAYERS
## Debuffs automáticos para medir N5: "", "slow", "stun" o "both".
var debuff: String = ""
var debuff_every: float = 3.0
var debuff_delay: int = -1
## Segundos hasta el error puesto a propósito (N1.4). 0 = nunca.
var inject_error_at: float = 0.0
var errors: PackedStringArray = []


static func from_cmdline() -> LaunchOptions:
	return parse(OS.get_cmdline_user_args())


static func parse(args: PackedStringArray) -> LaunchOptions:
	var options := LaunchOptions.new()
	for arg: String in args:
		var key: String = arg.trim_prefix("--").get_slice("=", 0)
		var value: String = arg.get_slice("=", 1) if arg.contains("=") else ""
		match key:
			"transport": options.transport = value
			"host": options.host = true
			"lobby": options.lobby_id = value.to_int()
			"connect":
				options.connect_address = value
				options.transport = "enet"
			"mode":
				options.mode = value
				if options.is_match():
					options.max_players = MATCH_PLAYERS
			"port": options.port = value.to_int()
			"proxy": options.proxy = true
			"listen": options.listen_port = value.to_int()
			"target": options.target_address = value
			"rtt": options.rtt_ms = value.to_float()
			"loss": options.loss_percent = value.to_float()
			"jitter": options.jitter_ms = value.to_float()
			"weapon": options.weapon = value
			"bot": options.bot = value
			"aim-at": options.aim_at = value
			"seed": options.random_seed = value.to_int()
			"seconds": options.seconds = value.to_float()
			"warmup": options.warmup = value.to_float()
			"out": options.out_dir = value
			"max-players": options.max_players = value.to_int()
			"debuff": options.debuff = value
			"debuff-every": options.debuff_every = value.to_float()
			"debuff-delay": options.debuff_delay = value.to_int()
			"inject-error-at": options.inject_error_at = value.to_float()
			# La lee tests/e2e/keyboard_player.gd.
			"shots": pass
			_: options.errors.append("Argumento desconocido: %s" % arg)
	options._validate()
	return options


func wants_game() -> bool:
	return host or lobby_id != 0 or not connect_address.is_empty()


func is_match() -> bool:
	return mode == MODE_MATCH


func debuff_delay_ticks() -> int:
	return debuff_delay if debuff_delay >= 0 else Balance.NETWORK.debuff_delay_ticks


func to_dictionary() -> Dictionary[String, Variant]:
	var result: Dictionary[String, Variant] = {}
	for property: Dictionary in get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			result[property["name"]] = get(property["name"])
	return result


func _validate() -> void:
	if transport not in ["steam", "enet"]:
		errors.append("--transport tiene que ser steam o enet")
	if mode not in [MODE_NET, MODE_MATCH]:
		errors.append("--mode tiene que ser net o match")
	if weapon not in Balance.WEAPON_NAMES:
		errors.append("--weapon tiene que ser uno de %s" % [Balance.WEAPON_NAMES])
	if not bot.is_empty() and bot not in BotInput.KINDS:
		errors.append("--bot tiene que ser uno de %s" % [BotInput.KINDS])
	if aim_at not in ["target", "rival"]:
		errors.append("--aim-at tiene que ser target o rival")
	if debuff not in ["", "slow", "stun", "both"]:
		errors.append("--debuff tiene que ser slow, stun o both")
