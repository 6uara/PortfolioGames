class_name SimTest
extends GutTest
## Base de los tests que mueven un jugador. Corre dentro de un frame de física, igual
## que el juego (netfox está sincronizado a la física).

const FORWARD: Vector2 = Vector2(0, -1)

var bench: SimBench


func before_each() -> void:
	bench = SimBench.new()
	add_child_autofree(bench)
	await get_tree().physics_frame
	await get_tree().physics_frame
	bench.steps(10)
