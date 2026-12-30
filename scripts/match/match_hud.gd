class_name MatchHud
extends Control
## Puntaje, reloj, vivos y avisos de fase.

const _ALLY_COLOR: Color = Color(0.45, 0.72, 1.0)
const _RIVAL_COLOR: Color = Color(1.0, 0.5, 0.4)
const _WARNING_COLOR: Color = Color(1.0, 0.8, 0.35)
## Cuánto queda en pantalla el aviso de una fase nueva.
const _NOTICE_S: float = 3.0
const _FIGHT_S: float = 1.0

@export var session: Session
@export var director: MatchDirector

@onready var _own_score: Label = %OwnScore
@onready var _clock: Label = %Clock
@onready var _rival_score: Label = %RivalScore
@onready var _phase: Label = %Phase
@onready var _notice: Label = %Notice
@onready var _detail: Label = %Detail


func _process(_delta: float) -> void:
	var player: NetPlayer = session.local_player() if director.is_active() else null
	visible = player != null
	if player == null:
		return
	var tick: int = NetworkTime.tick
	var plan: RoundPlan = director.schedule.at(tick)
	_own_score.text = _score_text(player.team, plan)
	_rival_score.text = _score_text(1 - player.team, plan)
	_notice.modulate = Color.WHITE
	_detail.text = ""
	if plan == null:
		_show_warmup()
	elif plan.is_prep(tick):
		_show_prep(player, plan, tick)
	elif plan.is_over(tick):
		_show_result(player.team)
	else:
		_show_live(player, plan.elapsed(tick))


func _score_text(team: int, plan: RoundPlan) -> String:
	var players: Array[NetPlayer] = director.players_of(team)
	var alive: int = players.filter(
		func(player: NetPlayer) -> bool: return player.is_alive()).size()
	return "%d" % director.score[team] if plan == null \
		else "%d   (%d %s)" % [director.score[team], alive, "vivo" if alive == 1 else "vivos"]


func _show_warmup() -> void:
	_clock.text = "--"
	_phase.text = "Calentamiento"
	_notice.text = ""
	var here: int = session.all_players().size()
	if director.schedule.latest() != null:
		_detail.text = "Empieza la partida"
	elif multiplayer.is_server():
		_detail.text = "%d de %d jugadores. Enter: empezar con los que están" \
			% [here, session.options.max_players]
	else:
		_detail.text = "Esperando jugadores (%d)" % here


func _show_prep(player: NetPlayer, plan: RoundPlan, tick: int) -> void:
	_clock.text = "%d" % ceili(-plan.elapsed(tick))
	_phase.text = "Preparación"
	_notice.text = "Ronda %d" % plan.number
	_detail.text = "Arma: %s     1: rifle   2: pistola pesada" % (
		"rifle" if player.weapon.weapon_id == Balance.WEAPON_RIFLE else "pistola pesada")


func _show_result(own_team: int) -> void:
	_phase.text = "Fin de la ronda" if not director.match_over else "Fin de la partida"
	if director.winner == RoundJudge.REPEAT:
		_notice.text = "Empate: se repite"
		_detail.text = "Cayeron juntos y con el mismo daño"
		return
	var won: bool = director.winner == own_team
	_notice.modulate = _ALLY_COLOR if won else _RIVAL_COLOR
	if director.match_over:
		_notice.text = "Ganaron la partida" if won else "Perdieron la partida"
	else:
		_notice.text = "Ronda ganada" if won else "Ronda perdida"
	if director.reason == RoundJudge.Reason.MORE_DAMAGE:
		_detail.text = "Cayeron en el mismo instante: define el daño hecho"


func _show_live(player: NetPlayer, elapsed: float) -> void:
	var config: MatchConfig = Balance.MATCH
	_clock.text = "%d:%02d" % [int(elapsed) / 60, int(elapsed) % 60]
	var started: float = 0.0
	var title: String = ""
	match MatchRules.phase(elapsed, config):
		MatchRules.Phase.NORMAL:
			_phase.text = "Todos a la vista en %d s" % ceili(MatchRules.reveal_time(config) - elapsed)
		MatchRules.Phase.REVEALED:
			_phase.text = "Todos a la vista"
			title = "TODOS A LA VISTA"
			started = MatchRules.reveal_time(config)
		MatchRules.Phase.CLOSING:
			_phase.text = "Cierre: %.0f m" % MatchRules.safe_radius(elapsed, config)
			title = "CIERRE: ANDÁ AL CENTRO"
			started = config.closing_time
		MatchRules.Phase.ATTRITION:
			_phase.text = "Desgaste: pegale a un rival"
			title = "DESGASTE"
			started = MatchRules.attrition_time(config)
	_notice.text = title if elapsed - started < _NOTICE_S else ""
	if title.is_empty() and elapsed < _FIGHT_S:
		_notice.text = "¡A pelear!"
	_notice.modulate = _WARNING_COLOR
	_detail.text = _vaquita_text(player.team, elapsed)
	var center_distance: float = Vector2(player.position.x, player.position.z).length()
	if player.is_alive() and center_distance > MatchRules.safe_radius(elapsed, config):
		_detail.text = "Estás afuera: perdés %d de vida por segundo" % MatchRules.environment_dps(
			elapsed, center_distance, NetworkTime.tick < player.attrition_pause_end, config)


func _vaquita_text(own_team: int, elapsed: float) -> String:
	var config: MatchConfig = Balance.MATCH
	if not config.vaquita_enabled or elapsed < config.vaquita_announce_time:
		return ""
	if director.vaquita_team >= 0:
		return "La Vaquita fue para ustedes" if director.vaquita_team == own_team \
			else "La Vaquita fue para ellos"
	if elapsed < config.vaquita_time:
		return "Vaquita en el centro en %d s" % ceili(config.vaquita_time - elapsed)
	return "Vaquita: %d de vida. Se la lleva el último tiro" % ceili(director.vaquita_health)
