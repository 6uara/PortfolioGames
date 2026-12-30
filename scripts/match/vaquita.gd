class_name Vaquita
extends Node3D
## Premio del centro (propuesta P4). Quieta: se le pega con los mismos volúmenes que a
## un jugador. La vida la lleva MatchDirector; acá solo está si aparece o no.

@onready var target: HitTarget = $HitTarget


func _ready() -> void:
	var pose := PoseSample.new()
	pose.position = global_position
	pose.head_height = Balance.MOVEMENT.head_rest_height
	pose.alive = false
	target.fixed_pose = pose
	visible = false


func set_present(present: bool) -> void:
	target.fixed_pose.alive = present
	visible = present
