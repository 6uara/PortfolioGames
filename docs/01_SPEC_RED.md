# Spec técnica: prueba de red

> Los fragmentos de código muestran la intención y **no fueron ejecutados**. La API exacta se confirma contra la versión de netfox instalada.

## 1. Arquitectura

```
PC 1: anfitrión                      PC 2: invitado
servidor + jugador A  ◄── Steam ──►  jugador B
decide todo, 60 ticks/s              predice al suyo, muestra al rival en el pasado
```

El anfitrión juega sin lag, así que **todas las métricas se toman en el invitado**. Después se intercambian los roles.

| | Steam (la prueba que vale) | ENet local (banco de pruebas) |
|---|---|---|
| Para qué | Medición final y prueba humana | Tests, bots y desarrollo en una PC |
| Necesita | Dos PCs y dos cuentas de Steam | Una PC |
| Lag simulado | Opciones de Steam (§11) | `lag_proxy` (§11) |

**Argumentos** (después de `--`):

| Argumento | Uso |
|---|---|
| `--transport=steam` o `enet` | Por defecto, `steam` |
| `--host` | Crea la partida y juega |
| `--lobby=ID` | Se une por Steam |
| `--connect=127.0.0.1:7778` | Se une por ENet |
| `--proxy --listen=7778 --target=127.0.0.1:7777` | Proxy de lag, solo ENet |
| `--rtt=100 --loss=1 --jitter=5` | Condiciones simuladas; `jitter` solo en ENet |
| `--weapon=rifle` o `heavy_pistol` | Loadout |
| `--bot=ground`, `grapple`, `strafe` o `aim` | Juega solo, en cualquiera de los dos transportes |
| `--seconds=60 --out=user://runs/x` | Corta y guarda los CSV |

### 1.1 Conexión por Steam

1. Iniciar Steam con App ID 480 y llamar a `Steam.run_callbacks()` en cada frame.
2. Llamar a `Steam.initRelayNetworkAccess()` al abrir y mostrar el estado del relay en pantalla.
3. **Anfitrión:** crear una sala solo para amigos, de 2 lugares. Cuando la sala se confirma, crear `SteamMultiplayerPeer` con `create_host(0)`.
4. **Invitado:** entrar a la sala, obtener el Steam ID del dueño y usar `create_client(id, 0)`.
5. No usar `host_with_lobby` ni `connect_to_lobby`: conectan a todos entre sí, y acá todo pasa por el anfitrión.
6. Activar `no_nagle` para no juntar paquetes.
7. Al conectar, los dos comparan la **versión del build** y una huella de los CSV. Si difieren, se corta con un mensaje claro.

La pantalla inicial tiene cuatro cosas: Crear, Invitar amigo, un campo para pegar el ID de la sala y la elección de arma. El campo es el respaldo si la ventana de invitaciones de Steam no aparece al correr desde el editor.

Los nombres exactos se confirman en la [guía](https://godotsteam.com/tutorials/multiplayer_peer/) y la [referencia](https://godotsteam.com/classes/multiplayer_peer/) de GodotSteam. La guía mueve al jugador con autoridad del cliente: **acá no se copia esa parte**.

## 2. Carpetas

```
addons/            netfox, netfox.internals, netfox.extras, godotsteam, gut
data/balance/      CSV          data/resources/   .tres generados
scenes/            start_screen, main, arena_net, net_player, remote_view, debug_panel
scripts/net/       launcher, player_input, net_player, state_history, shot_resolver
scripts/net/transport/  net_transport (interfaz), steam_transport, enet_transport, lag_proxy
scripts/sim/       movement_sim, grapple_sim, dash_charges, weapon_sim, status_sim, hit_math
scripts/data/      Resources con class_name
scripts/debug/     net_metrics, bot_input, debug_panel
tools/             import_balance.gd, summarize_runs.gd
tests/unit/  tests/net/
```

`scripts/sim/` no conoce la red: recibe entrada y `delta`, y modifica estado. Por eso se prueba sin conectar nada.

## 3. Escena del jugador

```
NetPlayer (CharacterBody3D)         autoridad: anfitrión (peer 1)   capa 2, máscara 1
├─ CollisionShape3D                 cápsula r=0.4 h=1.8 en y=0.9, recurso propio por jugador
├─ HeadPivot                        altura simulada; de acá sale el disparo
│  └─ Camera3D                      solo activa en el dueño
├─ PlayerInput                      autoridad: el jugador dueño
├─ MovementSim / GrappleSim / WeaponSim / StatusSim
├─ RollbackSynchronizer             estado (§4) y entrada (§5)
├─ TickInterpolator                 solo para el jugador propio
└─ RemoteView                       malla visible del rival (§8)
```

- Asignar autoridades en todos los peers al aparecer y después llamar a `process_authority()` o `process_settings()`, según la versión.
- `enable_input_broadcast = false`: la entrada va solo al anfitrión.
- El jugador del anfitrión usa el mismo código que el del invitado, sin atajos.
- La cámara propia aplica el mouse **en cada frame**, sin esperar al tick.
- Capas: 1 `world`, 2 `player`, 9 `grapple_anchor`.

## 4. Estado registrado por tick

| Dueño | Propiedad | Tipo | En Mayhem |
|---|---|---|---|
| NetPlayer | `transform`, `velocity`, `health` | Transform3D, Vector3, float | Igual |
| MovementSim | `state` | int | Enum de 5 estados |
| | `dash_time_left`, `dash_direction` | float, Vector3 | Privadas |
| | `slide_boost_spent`, `coyote_left`, `jump_buffer_left` | bool, float, float | Privadas |
| | `prev_buttons` | int | No existe |
| | `head_height` | float | **Tween**: hay que simularlo |
| | `dash_recharge_0`, `dash_recharge_1` | float | `Array[float]`: se separa en dos |
| GrappleSim | `is_grappling`, `anchor` | bool, Vector3 | Igual |
| | `cooldown_left`, `flight_time` | float | `flight_time` usa reloj real |
| WeaponSim | `weapon_id`, `fire_cooldown_left`, `reload_left`, `ammo` | int, float, float, int | Igual |
| StatusSim | `slow_start_tick`, `slow_end_tick`, `stun_start_tick`, `stun_end_tick` | int | No existe |
| NetPlayer, solo 2v2 | `round_id`, `attrition_pause_end` | int | No existe |

**Por qué importa `head_height`:** el disparo y el gancho salen de la cabeza. Si la altura no se simula, un disparo durante el slide sale de lugares distintos en cada lado.

## 5. Entrada

| Propiedad | Tipo | Nota |
|---|---|---|
| `move` | Vector2 | Normalizado a longitud 1 como máximo; el servidor también lo limita |
| `yaw`, `pitch` | float | Ángulos absolutos; pitch limitado a ±89° |
| `buttons` | int | Bits: jump, crouch, dash, grapple, fire, reload |
| `view_tick` | float | Tick del rival que se está mostrando (§8) |

```gdscript
# Un toque más corto que un tick no se puede perder: se acumula entre ticks.
func _process(_delta: float) -> void:
    _latched |= _read_held_buttons()

func _gather() -> void:
    buttons = _latched | _read_held_buttons()
    _latched = 0
```

`pressed = buttons & ~prev_buttons` y `released = prev_buttons & ~buttons`. `prev_buttons` se actualiza al final del tick.

## 6. Orden del tick

```gdscript
func _rollback_tick(delta: float, tick: int, is_fresh: bool) -> void:
    _apply_look(input.yaw, input.pitch)
    _refresh_floor()                         # is_on_floor() queda viejo al rebobinar
    status.tick(tick)                        # qué estados rigen en ESTE tick
    dash_charges_tick(delta)
    grapple.tick_timers(delta)
    movement.tick(input, delta)              # mismo orden que Mayhem
    velocity *= NetworkTime.physics_factor
    move_and_slide()
    velocity /= NetworkTime.physics_factor
    movement.post_move(delta)
    weapon.tick(input, delta, tick, is_fresh)
    movement.prev_buttons = input.buttons
```

- `_refresh_floor()`: la [documentación](https://foxssake.github.io/netfox/latest/netfox/tutorials/rollback-caveats/) sugiere un `move_and_slide()` con velocidad cero. **Probar que no pegue al piso en el primer tick de un salto**; si pasa, reemplazarlo por `test_move()` hacia abajo.
- `post_move` necesita la velocidad de caída previa al movimiento, igual que en Mayhem.
- Conservar de Mayhem: buffer de salto, coyote, corte de salto, boost de slide una sola vez, slide al aterrizar y salida del dash.
- Corregir: el dash termina si choca de frente con una pared.

## 7. Gancho

- La capa del ancla es estática, así que servidor y cliente hacen el mismo rayo y deberían elegir lo mismo.
- Se guarda el **punto** de enganche, no el nodo.
- `flight_time` suma `delta`.
- Durante el gancho no hay gravedad. Se suelta al soltar el botón, al saltar, al llegar a 2.5 m o al alejarse después de 0.15 s.
- Al soltar: +2 m/s hacia arriba y arranca la recarga de 8 s.
- **Plan B**, solo si N3 no pasa tras dos iteraciones: dirección fija hacia el ancla, sin curva.

## 8. Cómo se ve al rival

El rival nunca se predice. Se muestra **3 ticks antes** del último estado recibido, interpolado:

```
render_tick = último_tick_recibido_suavizado − remote_interp_ticks
```

- `StateHistory` guarda los últimos 64 estados: tick, posición, yaw, pitch, `head_height`.
- `render_tick` avanza parejo con el tiempo y corrige de a poco. Nunca salta más de 1 tick por frame, salvo reaparición.
- Si falta un estado, interpola entre los que tiene. Si no hay uno posterior, se queda en el último: **no extrapola**.
- `view_tick` es exactamente ese `render_tick`, con decimales. Es lo que permite compensar el disparo.

## 9. Armas y compensación de lag

| Paso | Cliente | Servidor |
|---|---|---|
| 1 | Dispara: trazadora y sonido al instante | Recibe la entrada del tick T |
| 2 | Calcula contra lo que ve y anota `client_hit` | Valida cadencia, munición, vida y aturdimiento |
| 3 | | Limita `view_tick` a [T − 15, T] (250 ms) |
| 4 | | Busca al rival en su historial en `view_tick`, interpolado |
| 5 | | Rayo contra el mundo; después, contra la cabeza (esfera) y el cuerpo (cápsula) |
| 6 | Muestra el marcador de impacto | Aplica daño y responde `shot_result(tick, zone, damage)` |

- **Rifle:** automático. La cadencia conserva el sobrante entre disparos: 9 por segundo no es un número entero de ticks, y redondear daría 8.6.
- **Pistola pesada:** un disparo por apretón. Mata de un tiro a la cabeza, así que es la prueba más exigente de la compensación: un error se nota enseguida.
- El arma se elige al entrar y se puede cambiar al reaparecer.
- La intersección es **matemática** (`hit_math.gd`), no usa los cuerpos físicos. Evita tener que rebobinar el motor de física.
- Un disparo se resuelve **una sola vez** por jugador y tick, aunque el tick se re-simule.
- El historial del servidor se actualiza si una re-simulación cambia el pasado.
- Los tiros del anfitrión pasan por el mismo camino, con el `view_tick` de lo que él ve.
- Efecto conocido: el que recibe el tiro puede morir ya cubierto. El tope de 250 ms lo limita.

## 10. Estados de prueba

`slow` y `stun` se aplican con teclas del panel, para medir el caso más común del juego final: **el rival te cambia el movimiento**.

El servidor los agenda para el futuro: `start_tick = tick_actual + debuff_delay_ticks` (8). El aviso llega antes de que empiece y los dos lados lo aplican en el mismo tick. Se compara contra 0.

| Estado | Efecto |
|---|---|
| `slow` | Velocidad máxima ×0.6. El exceso se frena a 20 m/s². Durante dash y gancho no actúa |
| `stun` | 0.8 s sin aceptar entrada, con inercia y gravedad. Corta gancho y dash |

## 11. Lag simulado

**En Steam**, solo en el invitado, con `setGlobalConfigValueInt32` y `setGlobalConfigValueFloat`:

| Opción | Valor |
|---|---|
| Demora de envío y de recepción | `(target_rtt_ms − ping_real) / 2` cada una, con mínimo 0 |
| Pérdida de envío y de recepción | 1% cada una |

- El ping real se mide antes, durante 5 s, sin demora artificial. Si ya supera los 100 ms, se usa tal cual y se anota.
- Steam [no ofrece variación aleatoria](https://partner.steamgames.com/doc/api/steamnetworkingtypes): la que haya es la de la conexión real.
- Estas opciones se aplican a todo el proceso. Volver a 0 al terminar.

**En ENet**, `lag_proxy`: un reenviador UDP con un socket por invitado, demora de `rtt / 2 ± jitter` por sentido, pérdida y semilla fija. Los paquetes pueden llegar desordenados: es parte de la prueba.

El simulador de [netfox.extras](https://foxssake.github.io/netfox/latest/netfox.extras/guides/network-simulator) funciona solo en el editor, por eso no se usa.

## 12. Métricas

El anfitrión envía en modo prueba la posición final del invitado en cada tick. El invitado la compara con su **primera** predicción de ese tick.

| Archivo | Columnas |
|---|---|
| `corrections.csv` | tick, error_m, state, grappling, near_debuff |
| `shots.csv` | tick, shooter, weapon, client_hit, server_hit, zone, view_age_ms, target_speed |
| `server_ticks.csv` | tick, sim_ms, resim_ticks, players |
| `run.json` | versiones, transporte, rol, argumentos, ping real y total, pérdida, bytes por segundo, tamaño máximo de paquete |

- **Un evento de corrección** empieza cuando el error supera 0.25 m y termina cuando baja de 0.10 m.
- Los eventos a menos de 0.3 s del inicio de un debuff se informan **aparte**, no se ocultan.
- `summarize_runs.gd` lee una carpeta e imprime la tabla del criterio (§3 del plan).

## 13. Arena

Mapa gris de 60 × 40 m:

- Dos plataformas de 8 × 8 m a 3 m de alto, en x = ±18.
- Dos rampas de 20° que suben a ellas.
- Escalones de 0.5, 1.0 y 1.5 m para probar el mantle.
- Ocho anclas: cuatro a 8 m y cuatro a 12 m de altura, repartidas de forma simétrica.
- Un pasillo recto de 40 m con un blanco que se mueve a 12 m/s.
- Dos puntos de aparición enfrentados.

## 14. Bots

| Bot | Rutina |
|---|---|
| `ground` | Correr, slide, salto, dash y cambio de dirección, en ciclo |
| `grapple` | Buscar ancla, engancharse, soltar a mitad de camino, dash |
| `strafe` | Ir y venir a 7.5 m/s con dashes al azar con semilla |
| `aim` | Apuntar al centro del rival **como lo ve en pantalla** y disparar |

El bot reemplaza solo la lectura del teclado: usa el mismo `PlayerInput` y el mismo camino de red.
