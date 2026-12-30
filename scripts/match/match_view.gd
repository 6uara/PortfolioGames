class_name MatchView
extends Node3D
## Lo que se ve de la partida en el mundo: colores de equipo, siluetas, el borde del
## cierre y la cámara de espectador. No cambia nada de la simulación.

const _SPECTATE_BACK: float = 3.0
const _SPECTATE_UP: float = 2.2
const _WALL_MARGIN: float = 0.3
## Vista general si no queda ningún compañero vivo.
const _OVERVIEW_POSITION: Vector3 = Vector3(0.0, 16.0, 17.0)

@export var session: Session
@export var director: MatchDirector

## Última ronda en la que ya se acomodó la mirada.
var _faced_round: int = -1

@onready var _zone: MeshInstance3D = $Zone
@onready var _spectator: Camera3D = $Spectator


func _process(_delta: float) -> void:
	var player: NetPlayer = session.local_player() if director.is_active() else null
	if player == null:
		_zone.visible = false
		_faced_round = -1
		return
	var plan: RoundPlan = director.schedule.at(NetworkTime.tick)
	_paint_players(player, plan)
	_update_zone(plan)
	_face_center(player, plan)
	_update_camera(player, plan)


func _paint_players(own: NetPlayer, plan: RoundPlan) -> void:
	var revealed: bool = plan != null and plan.is_live(NetworkTime.tick) \
		and MatchRules.phase(plan.elapsed(NetworkTime.tick), Balance.MATCH) \
			>= MatchRules.Phase.REVEALED
	for player: NetPlayer in session.all_players():
		if player != own:
			var ally: bool = player.team == own.team
			player.remote_view.set_relation(ally, revealed and not ally)


func _update_zone(plan: RoundPlan) -> void:
	var tick: float = NetworkTime.tick + NetworkTime.tick_factor
	var radius: float = INF
	if plan != null and plan.is_live(NetworkTime.tick):
		radius = MatchRules.safe_radius(plan.elapsed(tick), Balance.MATCH)
	_zone.visible = is_finite(radius)
	if _zone.visible:
		_zone.scale = Vector3(radius, 1.0, radius)


## La mirada es de cada PC: al empezar la ronda cada uno se acomoda hacia el centro.
func _face_center(player: NetPlayer, plan: RoundPlan) -> void:
	if plan == null or plan.id == _faced_round:
		return
	_faced_round = plan.id
	var human := player.input.source as HumanInput
	if human != null and plan.is_prep(NetworkTime.tick):
		human.face(player.spawn_transform.basis.get_euler().y)


func _update_camera(player: NetPlayer, plan: RoundPlan) -> void:
	if player.is_alive() or plan == null:
		if not player.camera.current:
			player.camera.make_current()
		return
	if not _spectator.current:
		_spectator.make_current()
	for ally: NetPlayer in director.players_of(player.team):
		if ally != player and ally.is_alive():
			_follow(ally.remote_view)
			return
	_spectator.look_at_from_position(_OVERVIEW_POSITION, Vector3.ZERO)


func _follow(view: RemoteView) -> void:
	var focus: Vector3 = view.global_position + Vector3.UP * Balance.MOVEMENT.head_rest_height
	var wanted: Vector3 = view.global_transform * Vector3(0.0, _SPECTATE_UP, _SPECTATE_BACK)
	var query := PhysicsRayQueryParameters3D.create(focus, wanted, Balance.LAYER_WORLD)
	var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		wanted = wall["position"] + (wall["normal"] as Vector3) * _WALL_MARGIN
	_spectator.look_at_from_position(wanted, focus + view.global_basis * Vector3.FORWARD * 4.0)
