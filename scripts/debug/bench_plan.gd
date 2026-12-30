class_name BenchPlan
extends RefCounted
## Qué corre cada prueba del banco local: argumentos del anfitrión y del invitado.

const TESTS: Dictionary[String, Array] = {
	"ground": [["--bot=ground"], ["--bot=ground"]],
	"grapple": [["--bot=grapple"], ["--bot=grapple"]],
	"aim_rifle_target": [["--bot=ground"], ["--bot=aim", "--weapon=rifle"]],
	"aim_pistol_target": [["--bot=ground"], ["--bot=aim", "--weapon=heavy_pistol"]],
	"aim_rifle_strafe": [["--bot=strafe"], ["--bot=aim", "--weapon=rifle", "--aim-at=rival"]],
	"aim_pistol_strafe": [["--bot=strafe"], ["--bot=aim", "--weapon=heavy_pistol", "--aim-at=rival"]],
	"ground_debuff0": [["--bot=ground", "--debuff=both", "--debuff-delay=0"], ["--bot=ground"]],
	"ground_debuff8": [["--bot=ground", "--debuff=both", "--debuff-delay=8"], ["--bot=ground"]],
	"grapple_debuff0": [["--bot=grapple", "--debuff=both", "--debuff-delay=0"], ["--bot=grapple"]],
	"grapple_debuff8": [["--bot=grapple", "--debuff=both", "--debuff-delay=8"], ["--bot=grapple"]],
	"meter": [["--inject-error-at=5"], []],
	"free_move": [["--bot=ground"], ["--bot=ground"]],
	"match": [["--mode=match", "--bot=fight"], ["--bot=fight", "--weapon=heavy_pistol"]],
	"load8": [["--bot=grapple"], ["--bot=grapple"]],
}


static func players_for(test: String) -> int:
	if test in ["free_move", "match"]:
		return 4
	return 8 if test.begins_with("load") else 2


## En las pruebas de puntería y del medidor los bots casi no se mueven a propósito: ahí
## no se puede hablar de jugadores trabados.
static func expects_movement(test: String) -> bool:
	return not test.begins_with("aim") and test != "meter"


## Un lanzamiento por proceso: [nombre, argumentos].
static func commands(test: String, run: int, settings: Dictionary[String, String], base_port: int,
		out_dir: String) -> Array[Array]:
	var players: int = players_for(test)
	var proxy_port: int = base_port + 1
	var seconds: String = settings["seconds"]
	var common: PackedStringArray = ["--seconds=" + seconds]
	var result: Array[Array] = []
	var host: PackedStringArray = ["--transport=enet", "--host", "--port=%d" % base_port,
		"--max-players=%d" % players, "--seed=%d" % (run * 100 + 1),
		"--out=" + out_dir.path_join("host")]
	host.append_array(common)
	host.append_array(PackedStringArray(TESTS[test][0]))
	result.append(["host", host])
	# El proxy vive un poco más que todos: conexión, preparación y cierre.
	result.append(["proxy", PackedStringArray(["--proxy", "--listen=%d" % proxy_port,
		"--target=127.0.0.1:%d" % base_port, "--rtt=" + settings["rtt"],
		"--loss=" + settings["loss"], "--jitter=" + settings["jitter"], "--seed=%d" % run,
		"--seconds=%d" % (seconds.to_int() + 25), "--out=" + out_dir.path_join("proxy")])])
	for i: int in players - 1:
		var guest: PackedStringArray = ["--connect=127.0.0.1:%d" % proxy_port,
			"--seed=%d" % (run * 100 + 2 + i), "--rtt=" + settings["rtt"],
			"--loss=" + settings["loss"], "--jitter=" + settings["jitter"],
			"--out=" + out_dir.path_join("guest%d" % (i + 1))]
		guest.append_array(common)
		guest.append_array(PackedStringArray(TESTS[test][1]))
		result.append(["guest%d" % (i + 1), guest])
	return result
