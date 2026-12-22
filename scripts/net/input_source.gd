class_name InputSource
extends RefCounted
## De dónde sale la entrada. Lo implementan HumanInput y BotInput.


## Una vez por frame.
@warning_ignore("unused_parameter")
func poll(delta: float) -> void:
	pass


## Una vez por vuelta de ticks: escribe los valores en `input`.
@warning_ignore("unused_parameter")
func gather(input: PlayerInput) -> void:
	pass


func live_look(input: PlayerInput) -> Vector2:
	return Vector2(input.yaw, input.pitch)
