class_name MovingTarget
extends Node3D
## Blanco de práctica del pasillo: va y viene a velocidad constante. Lo mueve el
## servidor y viaja por la red como cualquier rival, para no medir un caso ideal.

const SPEED: float = 12.0
const HALF_LENGTH: float = 20.0

# --- Estado sincronizado ---
var state_tick: int = -1
var offset: float = 0.0
var direction: float = 1.0

var _origin: Vector3 = Vector3.ZERO

@onready var _target: HitTarget = $HitTarget
@onready var _visual: Node3D = $Visual


func _ready() -> void:
	_origin = position
	NetworkTime.on_tick.connect(_on_tick)
	NetworkTime.after_tick_loop.connect(_after_tick_loop)


func _process(_delta: float) -> void:
	if RenderClock.current == null:
		return
	var pose: PoseSample = _target.history.sample_at(RenderClock.current.render_tick)
	if pose != null:
		_visual.global_position = pose.position


func _on_tick(delta: float, tick: int) -> void:
	if not NetworkEvents.is_server():
		return
	offset += direction * SPEED * delta
	if absf(offset) >= HALF_LENGTH:
		offset = clampf(offset, -HALF_LENGTH, HALF_LENGTH)
		direction = -direction
	state_tick = tick + 1
	_record()


func _after_tick_loop() -> void:
	if not NetworkEvents.is_server() and state_tick > _target.history.newest_tick():
		_record()


func _record() -> void:
	var sample := PoseSample.new()
	sample.tick = state_tick
	sample.position = _origin + Vector3.RIGHT * offset
	sample.head_height = Balance.MOVEMENT.head_rest_height
	_target.history.record(sample)
