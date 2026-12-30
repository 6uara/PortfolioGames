class_name MatchRules
extends RefCounted
## Fases de la ronda y daño del entorno. Funciones puras: las usan la simulación, la
## interfaz y los tests, siempre con los segundos de pelea.

## CLOSING solo existe con el cierre activado (propuesta P4).
enum Phase { NORMAL, REVEALED, CLOSING, ATTRITION }


static func reveal_time(config: MatchConfig) -> float:
	return config.reveal_time if config.closing_enabled else config.original_reveal_time


static func attrition_time(config: MatchConfig) -> float:
	return config.attrition_time if config.closing_enabled else config.original_attrition_time


static func phase(elapsed: float, config: MatchConfig) -> Phase:
	if elapsed >= attrition_time(config):
		return Phase.ATTRITION
	if config.closing_enabled and elapsed >= config.closing_time:
		return Phase.CLOSING
	if elapsed >= reveal_time(config):
		return Phase.REVEALED
	return Phase.NORMAL


## Radio donde no se recibe daño del cierre. Infinito si todavía no empezó.
static func safe_radius(elapsed: float, config: MatchConfig) -> float:
	if not config.closing_enabled or elapsed < config.closing_time:
		return INF
	var progress: float = clampf(inverse_lerp(config.closing_time, config.closing_end_time, elapsed),
		0.0, 1.0)
	return lerpf(config.closing_start_radius, config.closing_end_radius, progress)


## Daño por segundo del entorno. `paused`: le pegó a un rival hace poco; frena el
## desgaste, pero no el cierre.
## SUPUESTO: desde el desgaste, afuera del radio se suman los dos.
static func environment_dps(elapsed: float, center_distance: float, paused: bool,
		config: MatchConfig) -> float:
	var result: float = 0.0
	if center_distance > safe_radius(elapsed, config):
		result += config.closing_damage
	if elapsed >= attrition_time(config) and not paused:
		result += config.attrition_damage
	return result


## Cuando empieza a doler el entorno ya no se puede curar.
static func can_heal(elapsed: float, config: MatchConfig) -> bool:
	return phase(elapsed, config) < Phase.CLOSING


## Lo que cura la Vaquita a cada vivo del equipo.
static func vaquita_share(alive: int, config: MatchConfig) -> float:
	return 0.0 if alive <= 0 else minf(config.vaquita_heal / alive, config.vaquita_heal_cap)
