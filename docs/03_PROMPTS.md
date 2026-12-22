# Prompts por hito

> Pegalos en orden, en Claude Code abierto en la carpeta del proyecto. Probá cada hito antes de seguir.

## N0: conexión por Steam

```
Leé CLAUDE.md, docs/01_SPEC_RED.md y docs/02_PLAN_HITOS.md completos.

Hacé el hito N0 (N0.1 a N0.7): proyecto, netfox, GodotSteam y dos cápsulas conectadas, primero por ENet en una PC y después por Steam en dos.

- Antes de escribir código de red, leé el código y los ejemplos de las versiones de netfox y GodotSteam que instales. Si la spec no coincide con esa API, manda el addon: contame la diferencia.
- La simulación no puede saber qué transporte se usa.
- No des N0.6 por terminado: lo pruebo yo con dos PCs y dos cuentas.
- Si netfox o GodotSteam no funcionan en la versión de Godot elegida, frená y mostrame el error.
- Un commit por tarea ("N0.<n>: ...").

Al terminar: commits, versiones exactas de Godot, netfox y GodotSteam, tests, y los pasos para N0.6 en cada PC, incluido qué copiar a la segunda.
```

## N1: instrumentos

```
Leé CLAUDE.md, spec §1, §11, §12 y §14, y el hito N1 del plan.

Hacé N1.1 a N1.5: lag simulado en los dos transportes, bots, métricas y panel.

- N1.4 es la más importante: demostrá que el medidor detecta un error puesto a propósito. Sin eso, ningún número posterior sirve.
- Las métricas no pueden modificar la simulación.
- Un commit por tarea.

Al terminar: commits, tests, el CSV de una corrida de ejemplo y cómo lo repito.
```

## N2: movimiento

```
Leé CLAUDE.md, spec §3 a §6 y §8, y docs/referencia/analisis_movimiento_mayhem.md.
Código original: ../mayhem/scripts/components/movement_component.gd (solo lectura).

Hacé N2.1 a N2.7.

- Primero la simulación sin red con sus tests; después, el rollback.
- Compará variable por variable contra spec §4. Si encontrás otra que influya en el próximo tick, agregala y avisame.
- No cambies el comportamiento de Mayhem salvo lo que pide la spec.
- Un commit por tarea.

Al terminar: commits, tests, correcciones por minuto de las 3 corridas y qué tengo que probar yo.
```

## N3: gancho

```
Leé CLAUDE.md, spec §7 y §13, y ../mayhem/scripts/components/grapple_component.gd (solo lectura).

Hacé N3.1 a N3.5.

- El gancho es de todos los jugadores: medí siempre con los dos enganchándose a la vez.
- Si no llega al criterio, buscá la causa en corrections.csv (en qué estado y momento ocurre) antes de tocar números.
- No uses el plan B sin avisarme.
- Un commit por tarea.

Al terminar: commits, tests, resultados y causa probable de las correcciones que queden.
```

## N4: rifle y pistola

```
Leé CLAUDE.md, spec §8 y §9, y el hito N4.

Hacé N4.1 a N4.6.

- hit_math.gd y StateHistory son funciones puras: tests primero.
- view_tick tiene que ser el mismo valor que usa RemoteView para dibujar al rival.
- Un disparo se resuelve una sola vez aunque el tick se re-simule. Escribí un test que lo pruebe.
- La pistola pesada es la prueba más dura: un tiro a la cabeza mata. Medila aparte del rifle.
- El invitado nunca informa impactos al anfitrión, salvo en el registro de métricas.
- Un commit por tarea.

Al terminar: commits, tests, porcentaje confirmado por arma y por blanco y una lista de los tiros que fallaron con su posible causa.
```

## N5: estados

```
Leé CLAUDE.md, spec §10 y el hito N5.

Hacé N5.1 a N5.3.

- Los estados guardan ticks de inicio y fin, nunca un temporizador.
- Medí las dos variantes (0 y 8 ticks de aviso) con las mismas semillas.
- Un commit por tarea.

Al terminar: commits, tests y la tabla comparativa.
```

## N6: medición final

```
Leé CLAUDE.md y docs/02_PLAN_HITOS.md §2, §3 y §4.

Hacé N6.2 y N6.3 por ENet. Para N6.1 dame los comandos de cada PC: los corro yo y te paso los CSV. Con todo eso escribí N6.4 y dejame lista la prueba humana (N6.5).

- No cambies código de juego durante la medición. Si encontrás un bug, avisame, arreglalo y repetí todas las corridas.
- INFORME.md incluye la mediana, la peor corrida, los límites de la prueba y tu recomendación. No suavices un resultado malo.

Al terminar: el informe y los comandos para jugar de a dos.
```

## Si algo sale mal

```
Frená. No agregues código todavía.

1. Describí el síntoma y en qué tick, estado, lado (anfitrión o invitado) y transporte (Steam o ENet) aparece, con datos de los CSV.
2. Escribí un test que falle por esa causa.
3. Revisá las 8 reglas de red de CLAUDE.md y decime si se rompió alguna.
4. Proponé el arreglo más chico y esperá mi OK si cambia la spec.
```
