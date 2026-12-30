class_name Balance
extends RefCounted
## Único acceso a los números del juego. Todos salen de los CSV.

const MOVEMENT: MovementConfig = preload("res://data/resources/movement.tres")
const GRAPPLE: GrappleConfig = preload("res://data/resources/grapple.tres")
const PLAYER: PlayerConfig = preload("res://data/resources/player.tres")
const NETWORK: NetworkConfig = preload("res://data/resources/network.tres")
const MATCH: MatchConfig = preload("res://data/resources/match.tres")
const RIFLE: WeaponConfig = preload("res://data/resources/weapon_rifle.tres")
const HEAVY_PISTOL: WeaponConfig = preload("res://data/resources/weapon_heavy_pistol.tres")
const SLOW: StatusConfig = preload("res://data/resources/status_slow.tres")
const STUN: StatusConfig = preload("res://data/resources/status_stun.tres")

const WEAPON_RIFLE: int = 0
const WEAPON_HEAVY_PISTOL: int = 1
const WEAPON_NAMES: Array[String] = ["rifle", "heavy_pistol"]

const LAYER_WORLD: int = 1
const LAYER_PLAYER: int = 1 << 1
const LAYER_GRAPPLE_ANCHOR: int = 1 << 8

const _FINGERPRINT_FILES: Array[String] = [
	"balance/movement.csv", "balance/grapple.csv", "balance/player.csv",
	"balance/network.csv", "balance/weapons.csv", "balance/test_status.csv",
	"balance/match.csv",
]


static func weapon(id: int) -> WeaponConfig:
	return HEAVY_PISTOL if id == WEAPON_HEAVY_PISTOL else RIFLE


static func weapon_id(weapon_name: String) -> int:
	return maxi(WEAPON_NAMES.find(weapon_name), 0)


## Huella de los CSV y de los valores ya importados. Se comparan los dos: un CSV
## editado sin volver a importar también tiene que cortar la conexión.
static func fingerprint() -> String:
	var text: String = ""
	for file: String in _FINGERPRINT_FILES:
		text += file + "\n" + FileAccess.get_file_as_string("res://data/" + file).replace("\r", "")
	for config: Resource in [MOVEMENT, GRAPPLE, PLAYER, NETWORK, MATCH, RIFLE, HEAVY_PISTOL,
			SLOW, STUN]:
		for property: Dictionary in config.get_property_list():
			if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				text += "%s=%s\n" % [property["name"], config.get(property["name"])]
	return text.sha256_text().left(16)


## Versión del juego más la del motor: dos builds distintos no se conectan.
static func build_version() -> String:
	return "%s/%s" % [ProjectSettings.get_setting("application/config/version"),
		Engine.get_version_info()["string"]]
