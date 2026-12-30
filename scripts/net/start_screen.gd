class_name StartScreen
extends Control
## Crear, entrar con el ID de la sala, elegir arma. Pegar el ID es el respaldo si la
## ventana de invitaciones de Steam no aparece al correr desde el editor.

signal start_requested(options: LaunchOptions)

@onready var _mode: OptionButton = %Mode
@onready var _weapon: OptionButton = %Weapon
@onready var _transport: OptionButton = %Transport
@onready var _address: LineEdit = %Address
@onready var _status: Label = %Status
@onready var _host_button: Button = %Host
@onready var _join_button: Button = %Join


func _ready() -> void:
	_host_button.pressed.connect(_on_host)
	_join_button.pressed.connect(_on_join)
	_transport.item_selected.connect(func(_index: int) -> void: _refresh())
	# Sin GodotSteam instalado, lo único que se puede usar es el banco local.
	_transport.select(0 if SteamTransport.is_available() else 1)
	_refresh()


func show_status(text: String) -> void:
	_status.text = text


func _on_host() -> void:
	var options: LaunchOptions = _base_options()
	options.host = true
	start_requested.emit(options)


func _on_join() -> void:
	var options: LaunchOptions = _base_options()
	var text: String = _address.text.strip_edges()
	if options.transport == "steam":
		if not text.is_valid_int():
			show_status("Pegá el ID de la sala: es un número largo.")
			return
		options.lobby_id = text.to_int()
	else:
		options.connect_address = text if not text.is_empty() else "127.0.0.1:7777"
	start_requested.emit(options)


func _base_options() -> LaunchOptions:
	var options := LaunchOptions.new()
	options.transport = "steam" if _transport.selected == 0 else "enet"
	options.mode = LaunchOptions.MODE_MATCH if _mode.selected == 0 else LaunchOptions.MODE_NET
	options.max_players = LaunchOptions.MATCH_PLAYERS if options.is_match() \
		else LaunchOptions.NET_PLAYERS
	options.weapon = Balance.WEAPON_NAMES[_weapon.selected]
	return options


func _refresh() -> void:
	var steam: bool = _transport.selected == 0
	_address.placeholder_text = "ID de la sala" if steam else "127.0.0.1:7777"
	if steam and not SteamTransport.is_available():
		show_status("Falta GodotSteam. Mientras tanto se puede jugar por ENet local.")
	else:
		show_status("")
