class_name MobilityCheck
extends RefCounted
## Comprueba que nadie quede trabado: cada PC sigue a todos los jugadores que ve y
## anota dónde empezó cada uno y cuánto se movió.
##
## El error típico: el primer jugador anda y el resto queda en (0, 0, 0), porque la
## autoridad de la entrada se asigna tarde o distinto en cada PC. Desde la PC del
## primero no se nota: por eso lo mira cada PC por su cuenta.

## Un jugador que corre pasa de sobra; uno trabado o que solo vibra, no.
const MIN_REACH_M: float = 5.0
## Dos jugadores que empiezan más cerca que esto aparecieron en el mismo lugar.
const MIN_SPAWN_GAP_M: float = 1.0
const MIN_ORIGIN_GAP_M: float = 1.0


class Track:
	extends RefCounted
	var spawn: Vector3 = Vector3.ZERO
	## Lo más lejos que llegó de su punto de aparición.
	var reach: float = 0.0
	## Esta PC le lee el teclado (o el bot) a este jugador.
	var controlled: bool = false


var _tracks: Dictionary[int, Track] = {}


func add(peer_id: int, spawn: Vector3, controlled: bool) -> void:
	var track := Track.new()
	track.spawn = spawn
	track.controlled = controlled
	_tracks[peer_id] = track


func observe(peer_id: int, position: Vector3) -> void:
	if _tracks.has(peer_id):
		var track: Track = _tracks[peer_id]
		track.reach = maxf(track.reach, position.distance_to(track.spawn))


func to_array() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for peer_id: int in _tracks:
		var track: Track = _tracks[peer_id]
		result.append({"peer": peer_id, "reach_m": snappedf(track.reach, 0.01),
			"controlled": track.controlled,
			"spawn": [track.spawn.x, track.spawn.y, track.spawn.z]})
	return result


## Problemas en lo que vio una PC. Vacío = todos se movieron con libertad.
static func problems(players: Array, expected_players: int, own_peer: int) -> PackedStringArray:
	var result: PackedStringArray = []
	if players.size() != expected_players:
		result.append("ve %d jugadores de %d" % [players.size(), expected_players])
	var spawns: Array[Vector3] = []
	for player: Dictionary in players:
		# Que se mueva no alcanza: podría estar manejándolo otra PC.
		if player["controlled"] and player["peer"] != own_peer:
			result.append("maneja a %d, que es de otro" % player["peer"])
		elif not player["controlled"] and player["peer"] == own_peer:
			result.append("no maneja a su propio jugador")
		var at := Vector3(player["spawn"][0], player["spawn"][1], player["spawn"][2])
		if at.length() < MIN_ORIGIN_GAP_M:
			result.append("%d apareció en el origen" % player["peer"])
		for other: Vector3 in spawns:
			if at.distance_to(other) < MIN_SPAWN_GAP_M:
				result.append("%d apareció encima de otro" % player["peer"])
		spawns.append(at)
		if player["reach_m"] < MIN_REACH_M:
			result.append("%d casi no se movió (%.2f m)" % [player["peer"], player["reach_m"]])
	return result
