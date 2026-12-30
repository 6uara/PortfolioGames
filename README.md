# Pan y Queso: prueba de red y base del 2v2

Prueba técnica de un shooter con movimiento de alta velocidad. Responde una sola pregunta: **¿el movimiento, con gancho, rifle y pistola pesada, se siente bien online sobre Steam con 100 ms de ida y vuelta?**

Esta rama suma la partida 2v2 por rondas, sin habilidades ni draft: [`docs/05_BASE_2V2.md`](docs/05_BASE_2V2.md).

El resultado medido hasta ahora está en [`docs/INFORME.md`](docs/INFORME.md).

## Versiones

| Qué | Versión |
|---|---|
| Godot | 4.8-stable, sin .NET |
| netfox, netfox.internals, netfox.extras | 1.49.12, en `addons/` |
| GUT | 9.7.1, en `addons/` |
| GodotSteam (GDExtension) | 4.24, en `addons/`. Solo Windows, Linux y macOS de 64 bits |

## Probarlo en una sola PC

1. Abrí la carpeta en Godot 4.8. La primera vez tarda por la importación.
2. En el panel **Pan y Queso** (abajo a la derecha), tocá **Abrir partida**. Se abren un anfitrión y un invitado, con ping y pérdida simulados.
3. En cada ventana, **hacé clic para tomar el mouse**. Hasta entonces el jugador no se mueve. Esc lo suelta.

Se elige **Partida 2v2** o **Prueba de red** en la pantalla de inicio. El invitado juega lo que haya elegido el anfitrión.

Con **Los invitados se mueven solos** podés probar sin otra persona.

## Controles

| Acción | Tecla |
|---|---|
| Moverse | WASD |
| Saltar, trepar bordes | Espacio |
| Agacharse, slide | Ctrl |
| Dash | Shift |
| Gancho: mantener; soltar da impulso | E, mirando un ancla naranja |
| Disparar, recargar | Clic izquierdo, R |
| Elegir arma: en la preparación, o para la próxima vida | 1 rifle, 2 pistola |
| Solo el anfitrión: empezar la partida sin esperar a que se llene | Enter |
| Soltar el mouse | Esc |
| Panel de red | F1 |
| Solo el anfitrión: lentitud, aturdimiento, empujón | F2, F3, F4 |

## Consola

En Windows es `pyq`; en Linux y macOS, `./pyq`. Si Godot no está en el PATH, poné su ruta en la variable `GODOT`. En Windows conviene el ejecutable que termina en `_console`, porque el otro no muestra la salida.

| Comando | Para qué |
|---|---|
| `pyq jugar --invitados=1 --ping=100 --bots` | Partida local con lag simulado |
| `pyq jugar --2v2 --invitados=3 --bots` | Partida 2v2 contra bots que pelean |
| `pyq balance` | Regenerar los `.tres` después de editar un CSV |
| `pyq tests` | Todos los tests |
| `pyq movilidad` | Comprobar que ningún jugador quede trabado |
| `pyq medir ground,grapple --corridas=5` | Medir la red con bots |
| `pyq resumen runs/medir` | Tabla de una carpeta de corridas |
| `pyq exportar` | Builds de Windows y Linux en `builds/` |

Las pruebas de `medir` están en `scripts/debug/bench_plan.gd`.

## Jugar por Steam entre dos PCs

Steam no permite dos sesiones en la misma máquina: hacen falta dos PCs y dos cuentas que sean amigas.

GodotSteam ya viene en `addons/`. Para actualizarla, bajá la versión GDExtension de la [Godot Asset Store](https://store.godotengine.org/asset/godotsteam/godotsteam-gdextension/) y reemplazá la carpeta.

**En las dos PCs**

1. Steam abierto y con la sesión iniciada.
2. El mismo build: exportá con `pyq exportar` y copiá **toda** la carpeta `builds/windows`. Si las versiones o los CSV difieren, la partida rechaza al invitado y dice por qué.

**Anfitrión:** elegí Steam, **Crear partida** y después **Invitar amigo** o **Copiar ID**.

**Invitado:** pegá el ID y tocá **Entrar**.

El 480 es el App ID público de prueba de Steam. Lo comparten muchos desarrolladores, y a veces falla al crear la sala.

**Para medir**, las dos PCs a la vez. El invitado mide el ping real 5 segundos y le suma lo que falte para llegar a 100 ms:

```
Anfitrión:  pan_y_queso_red.exe -- --transport=steam --host --bot=grapple --seconds=60 --out=runs/steam/grapple/01/host
Invitado:   pan_y_queso_red.exe -- --transport=steam --lobby=ID --rtt=100 --loss=1 --bot=grapple --seconds=60 --out=runs/steam/grapple/01/guest1
```

El anfitrión espera hasta 10 minutos a que entre el invitado. El ID de la sala cambia en cada corrida: se copia con **Copiar ID**.

Después juntá las dos carpetas en `runs/steam` y corré `pyq resumen runs/steam`.

## Estructura

| Carpeta | Contenido |
|---|---|
| `data/balance/` | Todos los números, en CSV |
| `scripts/sim/` | Simulación: movimiento, gancho, armas, estados. No sabe de red |
| `scripts/match/` | Partida 2v2: rondas, fases, árbitro, Vaquita e interfaz |
| `scripts/net/` | Sesión, jugador, compensación de lag, HUD |
| `scripts/net/transport/` | Lo único que conoce Steam o ENet |
| `scripts/debug/` | Bots, métricas y resumen |
| `addons/pyq_tools/` | Panel del editor |
| `tests/` | Tests con GUT |

## Documentos

- [`docs/01_SPEC_RED.md`](docs/01_SPEC_RED.md): fuente de verdad técnica.
- [`docs/02_PLAN_HITOS.md`](docs/02_PLAN_HITOS.md): hitos y criterio.
- [`docs/04_SERVIDOR_Y_CLIENTE.md`](docs/04_SERVIDOR_Y_CLIENTE.md): qué decide el servidor y qué el cliente.
- [`docs/05_BASE_2V2.md`](docs/05_BASE_2V2.md): partida 2v2.
- [`docs/INFORME.md`](docs/INFORME.md): resultados y límites.
