# CLAUDE.md: Pan y Queso, prueba de red

## Qué es

Prueba técnica de un shooter 4v4 con movimiento de alta velocidad. Responde **una sola pregunta: ¿el movimiento de Mayhem, con gancho, un rifle y una pistola pesada se sienten bien online sobre Steam, con 100 ms de ida y vuelta?** Si la respuesta es no, el juego se replantea. Todo lo que no ayude a responderla queda afuera.

**Esta rama (`base-2v2`)** suma la base de la partida 2v2: hitos J0 a J2 de la Puerta B. Guara lo pidió el 30/12/2026, antes de probar por Steam y sabiendo que ese resultado puede obligar a rehacer partes. `main` sigue siendo la prueba de red; no se mezcla sin que Guara lo pida.

## Documentos

| Archivo | Para qué |
|---|---|
| `docs/01_SPEC_RED.md` | Fuente de verdad técnica |
| `docs/02_PLAN_HITOS.md` | Hitos N0 a N6, tareas y criterio final |
| `docs/03_PROMPTS.md` | Un prompt por hito |
| `docs/05_BASE_2V2.md` | Partida 2v2: reglas, interruptores, supuestos y pruebas |
| `docs/04_SERVIDOR_Y_CLIENTE.md` | Qué decide el servidor y qué el cliente |
| `data/balance/*.csv` | Todos los números |
| `docs/referencia/` | Contexto de diseño. Si contradice a la spec, manda la spec |

## Stack

- Godot 4.8 (pedido por Guara, 22/12/2026; Mayhem usa 4.7), Forward+, Jolt.
- GDScript con tipado estático en todo.
- **netfox**, netfox.internals y netfox.extras, versión fija y commiteada en `addons/`.
- **GodotSteam** (GDExtension) 4.24 o más nueva, con `SteamMultiplayerPeer`. App ID de prueba: 480.
- **Dos transportes, una sola simulación:** Steam es la prueba que vale. ENet local es el banco para tests y bots en una sola PC, porque Steam no permite dos sesiones en la misma máquina.
- Tests con GUT: `./pyq tests`. Tareas del proyecto: `./pyq` (consola) o el panel "Pan y Queso" del editor.
- Mayhem clonado aparte, **solo lectura**.

## Reglas de red (romper una es un bug)

1. **El servidor decide.** Es la PC del anfitrión, que también juega. El invitado solo envía entrada: nunca posición, daño ni impactos.
2. **Todo lo que cambia la simulación es entrada o estado registrado.** Si una variable influye en el próximo tick y no está en la lista de §4 de la spec, hay que agregarla.
3. **En la simulación no se usa** `Input`, `Time`, `randf`, `Tween`, `Timer`, `await` ni `Engine.time_scale`.
4. **La simulación puede correr varias veces por tick.** Sonido, partículas, señales y contadores solo con `is_fresh`.
5. **Los apretones se derivan** comparando los botones de este tick con los del anterior, nunca con `is_action_just_pressed`.
6. Nada de arrays, diccionarios ni Resources compartidos como estado: solo tipos por valor.
7. Solo `scripts/net/transport/` conoce Steam o ENet. El resto usa la API de multiplayer de Godot.
8. Al tocar la conexión, la aparición o la entrada, correr `./pyq movilidad`: ningún jugador puede quedar trabado ni manejado por otra PC.
9. Las rondas también son entrada por tick: `RoundSchedule` se consulta con el tick que se simula, nunca con el actual. El árbitro solo mira ticks que ya no pueden cambiar.
10. `move_and_slide()` siempre va entre multiplicar y dividir por `NetworkTime.physics_factor`.

## Reglas de código

- Sin números mágicos: salen de los `.tres` generados desde los CSV.
- Composición, escenas chicas, señales hacia arriba y llamadas hacia abajo.
- Identificadores en inglés; comentarios y textos en español.
- Para la API de netfox, mandan el código y los ejemplos de la versión instalada, no la memoria ni la spec.

## Leyes de diseño (no "arreglar")

| Ley | Motivo |
|---|---|
| En el aire no hay freno y aterrizar no cuesta velocidad | El impulso es un recurso |
| Volver a slide al aterrizar no da boost | Evita spamear |
| Los jugadores no chocan entre sí | Menos predicciones fallidas; igual que en Mayhem |
| Las armas no tienen dispersión en esta prueba | Se mide la red, no el azar |
| El marcador de impacto espera al servidor | No mentirle al jugador |

## Forma de trabajo

- Un commit por tarea: `N<hito>.<n>: <descripción>`, o `J<hito>: <descripción>` para el 2v2.
- No avances de hito sin que el usuario confirme que lo probó.
- Informá los números medidos aunque sean malos. **Nunca cambies un umbral para que pase.**
- Si algo es ambiguo o imposible, preguntá. Si suponés, marcalo con `# SUPUESTO:`.
- Se pueden sumar addons que mejoren el producto o el desarrollo (Guara, 22/12/2026). Versión fija, commiteados y anotados en el README.
- No podés probar Steam vos solo: dejá los pasos exactos para que el usuario lo haga en dos PCs, y no des por bueno un resultado que no viste.

## Fuera de alcance

Draft, habilidades y sus estados (J3 y J4), registro por ronda (J6), 4v4 real, otras armas, retroceso, animaciones, menús completos, buscador de partidas, servidores dedicados, arte y sonido final.
