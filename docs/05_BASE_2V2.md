# Base de la partida 2v2 (J0 a J2)

Hitos J0 a J2 de la Puerta B, sin habilidades, estados ni draft. Guara pidió avanzar el 30/12/2026, antes de la prueba por Steam. Las propuestas quedaron aceptadas; las que cambian una regla tienen interruptor.

## Probarla

- **De a uno:** `pyq jugar --2v2 --invitados=3 --bots`. Hacé clic en la ventana del anfitrión para tomar el mouse.
- **Entre amigos:** en la pantalla de inicio, **Partida 2v2** y **Crear partida**. Empieza sola con 4 jugadores; con menos, el anfitrión aprieta **Enter** (hace falta al menos uno por equipo).

Los que entran se reparten uno a cada equipo. Quien llega con una ronda empezada mira hasta la siguiente. Si un equipo se queda sin nadie, se vuelve al calentamiento.

## La ronda

| Momento | Qué pasa |
|---|---|
| 8 s de preparación | Todos quietos en su base. Se elige arma con 1 y 2 |
| 0 s | Pelea. Una vida por ronda |
| 45 s | Todos a la vista: se ven las siluetas rivales a través de las paredes |
| 60 s | Cierre: 8 de daño por segundo fuera de 20 m del centro. Baja a 6 m a los 80 s |
| 90 s | Desgaste: 5 por segundo a todos. Pegarle a un rival frena el tuyo 3 s |

Gana el primero a 5 rondas. Si los últimos caen en ticks distintos, gana el que cayó después; en el mismo tick, el equipo que hizo más daño; si también empatan, la ronda se repite sin contar.

## Interruptores

Están en `data/balance/match.csv`. Después de editarlos, `pyq balance`. Las dos PCs necesitan el mismo CSV.

| Parámetro | Ahora | Qué cambia |
|---|---|---|
| `closing_enabled` | 1 | En 0 vuelven las fases del concepto original: a la vista a los 60 s y desgaste a los 75 s, sin cierre |
| `kill_refund_enabled` | 1 | Matar devuelve 1 dash y el gancho |
| `vaquita_enabled` | 0 | Premio de curación en el centro a los 20 s. Las propuestas piden jugar una partida sin y otra con |

La pistola pasó a 50 de daño al cuerpo y ×2.5 a la cabeza (`weapons.csv`). Para volver atrás: 60 y 2.1.

"Dos usos por ronda" y "cada debuff te saca una sola cosa" dependen de las habilidades: van en J3. Hasta entonces, el Aturdido del panel de prueba sigue sin dejarte disparar.

## El mapa

45 m de base a base, espejado: los dos equipos tienen exactamente lo mismo.

| Ruta | Dónde | Anclas |
|---|---|---|
| Alta | Plataforma de 4 m contra la pared norte, con rampas | 2 |
| Media | Plataforma central de 2.5 m, a la vista de todos | 3, con la más alta del mapa |
| Baja | Zanja de 2.5 m contra la pared sur, con una rampa en cada punta | 2, más una en el borde |

## Supuestos

Decisiones que los documentos no definían. Cualquiera se cambia fácil.

- No hay fuego amigo y las balas atraviesan al compañero.
- En la preparación nadie se mueve.
- Desde los 90 s, afuera del radio se suman el cierre y el desgaste (13 por segundo).
- Pegar frena el desgaste, no el cierre.
- 4 s entre rondas y 10 s entre partidas. Después arranca otra sola.
- Al devolver un dash, vuelve la carga a la que más le faltaba.
- Quien muere mira a su compañero desde atrás.

## Cómo está hecho

- **Las rondas son fechas en ticks.** El servidor anuncia cada una medio segundo antes (`RoundPlan`) y cada PC la empieza en el mismo tick. Re-simular el pasado usa la ronda de ese tick.
- **El resultado se decide medio segundo después** (`final_state_delay_ticks`), cuando ese tick ya no puede cambiar. Un disparo que venía viajando cuenta.
- `MatchRules` y `RoundJudge` son funciones puras con tests. `MatchDirector` corre en el servidor. `MatchView` y `MatchHud` solo muestran.

## Lo medido con bots

Una partida de 4 minutos con 4 bots, por ENet local, 100 ms y 1% de pérdida (30/12/2026). No reemplaza la prueba por Steam ni una con personas.

| Qué | Resultado |
|---|---|
| Primer daño, 7 rondas | Entre 2.6 y 9.9 s (J0 pide menos de 10 s) |
| Duración de la ronda | Entre 6.7 y 35.3 s |
| Impactos confirmados | 60 de 62. Los otros 2 los disparó alguien que ya había muerto en el servidor |
| Tiempo del anfitrión por tick, 4 jugadores (percentil 95) | 3.5 ms |
| Correcciones por minuto | 1.2, de hasta 1 m, **todas al morir** el propio jugador |

La última fila no es un error de movimiento: te enterás de tu muerte unos 100 ms después de que ocurrió, y en ese rato te seguías moviendo. El resumen del banco la marca como "UNA ITERACIÓN MÁS" porque le aplica el umbral de `ground`, que en esa prueba no incluye muertes.

En una variante con fases cortas y la Vaquita prendida, la partida llegó al final y arrancó otra sola.

## Falta

- Jugarlo con personas. Los bots prueban que las reglas andan, no que sea divertido.
- J3 (estados y 8 habilidades), J4 (draft), J5 (feel) y J6 (registro por ronda).
