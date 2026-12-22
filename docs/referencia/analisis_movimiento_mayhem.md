# Mayhem: análisis del sistema de movimiento

> Revisión de solo lectura de `6uara/mayhem` (rama `main`, commit `628cb3b`), 21/12/2026.
> **Nota:** la rama `feat/new-enemy-types` no existe en el remoto. Las ramas vivas son `main`, `develop`, `feat/fire-pool`, `feat/mayhem-tools`, `feat/run-summary`, `feat/toon-look`, `fix/test-coverage-sweep` y `docs/regularizacion`. Ninguna de ellas es de movimiento, así que el análisis usa `main`.

---

## 1. Resumen

| Tema | Respuesta |
|---|---|
| Motor | **Godot 4.7** (Forward+), física **Jolt** |
| Lenguaje | **GDScript con tipado estático** (warnings de tipado activados) |
| Género | FPS arena/hordas con movimiento de alta velocidad (slide, bhop, dash, grapple) |
| Arquitectura | Composición: `Player` (CharacterBody3D) + componentes `Node` |
| Física a 60 Hz | `run/max_fps=60`, tick de física por defecto (60) |
| Tests | GUT. 29 tests entre movimiento, dash charges y grapple |
| ¿Hay que portar? | **No.** Ya está en Godot 4 + GDScript. El trabajo es **extraerlo y desacoplarlo**, no reescribirlo |

**Conclusión corta:** el movimiento es reutilizable casi tal cual. Lo que lo ata a Mayhem son 5 dependencias concretas (autoloads, `Player`, `StatsComponent`, `PhysicsLayers` y la lectura directa de `Input`). Sacándolas queda un módulo de ~600 líneas listo para cualquier juego en primera persona.

---

## 2. Arquitectura

### 2.1 Árbol de nodos del jugador

```
Player (CharacterBody3D)            look + input de armas + FOV por velocidad
├─ CollisionShape3D                  cápsula r=0.4, h=1.8, centrada en y=0.9
├─ HeadPivot (y=1.6)                 pitch; de acá salen las balas (Player)
│  └─ ViewBob                        bob / lean / golpe de aterrizaje (CameraFeelComponent)
│     └─ CameraRig                   kick visual del retroceso (CameraRecoilComponent)
│        └─ Camera3D                 solo FOV (95° base)
├─ MovementComponent (Node)          TODA la física del jugador
├─ GrappleComponent (Node)           raycast + tirón hacia el ancla
├─ CameraFeelComponent (Node)        cosmético, nunca toca la puntería
├─ MovementVfxComponent (Node)       trail de dash + chispas de slide
├─ StatsComponent (Node)             multiplicadores de upgrades
├─ DashTrail / SlideSparks           GPUParticles3D
```

**La gran idea de diseño:** cada capa de la cámara tiene un único dueño, y todo lo que está debajo de `HeadPivot` es cosmético por construcción. Hay un test (`test_view_bob_can_never_move_the_aim`) que lo garantiza. Esto es lo que permite meter mucho "juice" de cámara sin romper la puntería.

### 2.2 Máquina de estados (`movement_component.gd`, 437 líneas)

| Estado | Gravedad | Control | Sale a |
|---|---|---|---|
| `GROUNDED` | No (en el piso) | Acelera hacia `wish_dir * speed`, fricción sin input | AIRBORNE (salto o caer), SLIDING, DASHING, GRAPPLING |
| `AIRBORNE` | Asimétrica (cae 1.7× más fuerte) | Solo **giro**, sin drag; nunca acelera por encima de la velocidad actual | GROUNDED o SLIDING al aterrizar, DASHING, GRAPPLING |
| `SLIDING` | Sí + aceleración en pendiente | Giro débil (1.2 rad/s), fricción 3 m/s² | AIRBORNE (slide-jump = bhop), GROUNDED (soltar o < 3 m/s) |
| `DASHING` | **No** (ráfaga plana) | Ninguno, dirección fija | SLIDING (si mantenés agacharse y estás en el piso), GROUNDED/AIRBORNE |
| `GRAPPLING` | No (la reemplaza el tirón) | Ninguno | Soltar E, saltar, llegar o pasarse del ancla |

Orden por frame en `_physics_process`: ticks de dash charges → buffer de salto → leer input → transiciones (`_handle_action_input`) → tick del estado → `move_and_slide()` → `_post_move` (coyote, aterrizaje, cambios de estado por piso).

---

## 3. Todos los parámetros

### 3.1 MovementComponent

| Grupo | Parámetro | Valor | Qué hace | Derivado |
|---|---|---|---|---|
| Suelo | `base_move_speed` | 7.5 m/s | Velocidad de carrera | |
| | `acceleration` | 60 m/s² | Hacia la velocidad objetivo | 0→7.5 en **0.125 s** |
| | `friction` | 45 m/s² | Frenado sin input | 7.5→0 en **0.167 s** |
| | `jump_velocity` | 8.0 m/s | Impulso de salto | Apex **1.33 m**, subida 0.33 s |
| | `gravity` | 24 m/s² | ≈ 2.45× la real | |
| Aire | `air_control` | 18 m/s² | Giro en el aire, sin drag | |
| | `fall_gravity_scale` | 1.7 | Caída más pesada (40.8 m/s²) | Bajada desde el apex 0.26 s, salto total **≈0.59 s** |
| | `jump_cut_multiplier` | 0.45 | Soltar salto subiendo corta el arco | Tap ≈ 0.4 m vs hold 1.33 m |
| | `coyote_time` | 0.10 s | Salto válido tras dejar el borde | |
| | `jump_buffer_time` | 0.12 s | Salto apretado antes de tocar el piso | |
| Slide | `slide_boost` | 2.5 m/s | Una vez por entrada desde carrera | Entrada a **10 m/s** |
| | `slide_friction` | 3 m/s² | Decaimiento | Plano: 10→3 m/s en ~2.3 s |
| | `slide_min_speed` | 3 m/s | Debajo de esto te parás | |
| | `slope_accel_scale` | 1.35 | Gravedad proyectada en pendiente | Bajadas aceleran |
| | `slide_head_drop` | 0.55 m | Baja la cámara (tween 0.12 s) | |
| | *(hardcodeado)* giro | 1.2 rad/s | Steering del slide | ⚠️ número mágico |
| Dash | `dash_speed` | 16 m/s | | |
| | `dash_duration` | 0.16 s | | Recorre **2.56 m** |
| | `dash_charges_max` | 3 | Cargas | |
| | `dash_cooldown` | 5 s | **Por carga, independiente** | |
| | `dash_exit_speed_fraction` | 0.75 | Velocidad que conservás al terminar | Salís a **12 m/s** |
| Mantle | `mantle_reach` | 1.0 m | Raycast hacia la pared | |
| | `mantle_clear_height` | 1.9 m | Altura que debe estar libre | |
| | `mantle_boost` | 6.5 m/s | Impulso vertical | |
| | *(hardcodeado)* | 0.9 m | Altura del rayo de pecho | ⚠️ |
| | *(hardcodeado)* | 2.0 m/s | No hace mantle si ya subís más rápido | ⚠️ |
| Audio | *(hardcodeado)* | 4.0 m/s | Velocidad de caída mínima para sonar aterrizaje | ⚠️ |

### 3.2 GrappleComponent

| Parámetro | Valor | Qué hace |
|---|---|---|
| `max_range` | 28 m | Alcance del raycast desde la cabeza |
| `pull_speed` | 22 m/s | Velocidad objetivo hacia el ancla |
| `pull_acceleration` | 40 m/s² | Cuánto se curva tu velocidad hacia el ancla (más bajo = arcos más amplios) |
| `cooldown` | 5 s | Empieza al soltar |
| `arrive_distance` | 2.5 m | Se suelta solo al llegar |
| `release_up_boost` | 2 m/s | Saltito al soltar, para salir de bordes |
| `min_flight_time` | 0.15 s | Gracia antes de evaluar "me pasé del ancla" |

Solo engancha en la capa `grapple_anchor` (capa 9) y la geometría `world` bloquea el rayo. Es un **tirón (pull)**, no un péndulo: no hay cuerda de largo fijo.

### 3.3 Cámara y sensación de velocidad

| Componente | Parámetro | Valor |
|---|---|---|
| Player | FOV base | 95° (configurable) |
| | `SPEED_FOV_PER_UNIT` | +1.1° por m/s sobre 7.5 |
| | `SPEED_FOV_MAX` | +12° |
| | `SPEED_FOV_BLEND` | 5 (lerp) |
| CameraFeel | `stride_length` | 2.4 m por ciclo de 2 pasos |
| | `bob_vertical` / `bob_horizontal` | 0.05 / 0.035 m |
| | `bob_ads_scale` | 0.25 |
| | `strafe_tilt_degrees` / `slide_tilt_degrees` | 1.8° / 3.2° |
| | `land_punch_scale` / `land_punch_max` | 0.011 m por m/s / 0.16 m |
| | `land_stiffness` / `land_damping` | 150 / 15 (resorte amortiguado) |
| SpeedLines | `min_speed` → `max_speed` | 9 → 20 m/s |

### 3.4 Upgrades de movimiento (`data/upgrades/*.tres`)

| Upgrade | Stat | Multiplicador | Stacks | Costo |
|---|---|---|---|---|
| Move speed | `move_speed` | ×1.12 | 3 | 160 |
| Jump height | `jump_velocity` | ×1.15 | 2 | 130 |
| Air control | `air_control` | ×1.3 | 2 | 140 |
| Dash charge | `dash_charges` | +1 | 2 | 320 |
| Dash cooldown | `dash_cooldown` | ×0.8 | 3 | 180 |
| Grapple range | `grapple_range` | ×1.25 | 2 | 170 |
| Grapple cooldown | `grapple_cooldown` | ×0.75 | 2 | 190 |

Las armas también afectan: `ads_move_speed_multiplier` 0.7 a 0.85 al apuntar.

### 3.5 Piezas de nivel que alimentan el movimiento

| Pieza | Valor clave | Rol |
|---|---|---|
| `BouncePad` | `bounce_velocity` 15 m/s (apex 4.69 m), no reduce velocidad entrante, **no toca la horizontal** | Combina con dash y slide |
| `ZipLine`, `MovingPlatform`, `DisappearingPlatform`, `GrappleAnchor` | | Rutas de traversal |

---

## 4. Por qué se siente bien

Ordenado por impacto. Los comentarios del código explican el "por qué" de cada uno, lo cual es oro.

1. **El momentum es un recurso que se gana y se conserva.** Es la ley de diseño del sistema: en el aire no hay drag, aterrizar no cuesta velocidad horizontal (hay test), y nada limita la velocidad "por justicia". Todo lo demás está al servicio de esto.
2. **Cadenas con traspaso de velocidad.** Correr → slide (+2.5) → slide-jump (conserva todo) → aterrizar con agacharse (vuelve a slide **sin** boost, para que spamear no sea gratis) → dash (sale a 12 m/s) → slide. Cada transición entrega velocidad a la siguiente: eso es lo que crea skill ceiling.
3. **Salto perdonador en tres capas:** mantener = auto-bhop, buffer de 0.12 s, coyote de 0.10 s. El jugador nunca siente que el juego "se comió" el input.
4. **Peso:** gravedad 2.45× la real y caída 1.7× más fuerte que la subida. Saltos cortos y decididos (≈0.6 s), nada flotante. Jump cut para que tap y hold sean saltos distintos.
5. **Respuesta casi instantánea en el piso:** llega a velocidad máxima en 0.125 s y frena en 0.167 s.
6. **Mantle automático:** la geometría que te frena es un bug "por decreto". Ningún borde a la altura de la rodilla te mata la corrida.
7. **La velocidad se ve:** FOV +12°, speed lines desde 9 m/s, chispas en slide, trail en dash, inclinación en slide. Sin esto, 7 y 14 m/s se ven iguales.
8. **La cámara vende el cuerpo:** bob atado a **distancia recorrida** (no al tiempo), solo hacia abajo (peso en la pierna), golpe de aterrizaje con resorte que rebota, pasos sincronizados con el bob.
9. **Dash con cargas independientes** (modelo Deadlock): gastar 2 no duplica la espera de la primera.

---

## 5. Problemas técnicos encontrados

| # | Severidad | Problema | Dónde | Arreglo |
|---|---|---|---|---|
| 1 | Alta (para reutilizar) | **Lee `Input` directamente** dentro del componente. No se puede usar con IA, replays, rebinding por jugador ni tests sin simular input global | `movement_component.gd` en todo el archivo | Un `MovementInput` (struct/Resource) que se llena afuera y se pasa por frame |
| 2 | Alta (para reutilizar) | **Acoplado a autoloads de Mayhem:** `AudioPool`, `EventBus`, `SettingsManager`, `PhysicsLayers` | Movement, Grapple, CameraFeel | Emitir señales y que otro nodo reproduzca audio; inyectar capas como `@export_flags_3d_physics` |
| 3 | Media | `get_move_speed()` castea `body as Player` para leer el arma | `movement_component.gd:173` | Un multiplicador externo (`speed_multiplier: float`) que el dueño setea |
| 4 | Media | **Los números viven en `@export` del script**, no en un Resource. No se pueden tener perfiles (pesado/liviano) ni comparar versiones | Todos los componentes | `MovementProfile extends Resource` en `.tres` |
| 5 | Media | **Números mágicos** que no se pueden tunear: giro de slide 1.2 rad/s, rayo de pecho 0.9 m, umbral de mantle 2.0 m/s, sonido de aterrizaje 4.0 m/s | ver §3.1 | Pasarlos al Resource |
| 6 | Media | `_set_head_height()` crea un tween nuevo cada vez **sin matar el anterior**. Slide y salto en menos de 0.12 s ponen dos tweens a pelear por `head.position.y` | `movement_component.gd` `_set_head_height` | Guardar el tween y `kill()` antes de crear otro |
| 7 | Media | Grapple mide `min_flight_time` con `Time.get_ticks_msec()` (tiempo real), pero el juego usa **hitstop con `Engine.time_scale`**. Durante un hitstop la gracia se acaba antes de que el tirón actúe | `grapple_component.gd` `should_release` | Acumular `delta` en `_physics_process` |
| 8 | Media | Look en `_process` y física en `_physics_process` **sin physics interpolation**. Hoy lo tapa `max_fps=60`; a 144 Hz va a haber jitter | `player.gd`, `project.godot` | Activar `physics/common/physics_interpolation` o subir ticks |
| 9 | Baja | El dash no tiene reacción de cámara (el propio `HANDOFF_FEEL_AND_FIXES.md` lo marca como la mayor deuda de feel) | `camera_feel_component.gd` | Punch de FOV + kick con el resorte que ya existe |
| 10 | Baja | Sin tests para: cadena slide→jump→slide, salida del dash, mantle, slide en pendiente. Son justo las mecánicas que hacen especial al juego | `tests/` | Tests de integración con valores de §3 |
| 11 | Baja | `_was_on_floor` se escribe y nunca se lee | `movement_component.gd` | Borrar |
| 12 | Baja | El dash ignora colisiones (fija velocidad cada frame); contra una pared "empuja" 0.16 s sin feedback | `_tick_dashing` | Cortar el dash si `is_on_wall()` y la normal se opone |

---

## 6. Cómo reutilizarlo como módulo

### 6.1 Recomendación

**Extraer a un addon `addons/momentum_controller/`** y no a "copiar y pegar". Así el juego nuevo y futuros proyectos comparten una sola versión con sus tests.

### 6.2 Estructura propuesta

```
addons/momentum_controller/
├─ plugin.cfg
├─ resources/
│  ├─ movement_profile.gd        class_name MovementProfile extends Resource (todos los números de §3.1)
│  ├─ grapple_profile.gd         class_name GrappleProfile extends Resource
│  └─ camera_feel_profile.gd     class_name CameraFeelProfile extends Resource
├─ input/
│  └─ movement_input.gd          class_name MovementInput extends RefCounted
│                                 (move: Vector2, jump_pressed/held/released, crouch_held, dash_pressed, grapple_pressed/held)
├─ components/
│  ├─ movement_component.gd      sin Input, sin autoloads, sin Player
│  ├─ grapple_component.gd
│  ├─ camera_feel_component.gd
│  └─ dash_charges.gd            (ya está desacoplado: copiar tal cual)
├─ adapters/
│  └─ player_input_reader.gd     lee el InputMap y llena MovementInput (lo único que conoce Input)
├─ profiles/
│  └─ mayhem_default.tres        los valores actuales, como punto de partida
└─ tests/
```

### 6.3 Cambios concretos (en orden)

| Paso | Cambio | Verificación |
|---|---|---|
| 1 | Copiar `dash_charges.gd` + su test | Test unitario pasa |
| 2 | Crear `MovementProfile` con todos los `@export` + los 4 números mágicos. `mayhem_default.tres` con los valores de §3.1 | El `.tres` abre en el inspector con los valores correctos |
| 3 | `MovementComponent.tick(input: MovementInput, delta)` en vez de leer `Input` | Test: un input simulado produce un salto de 1.33 m |
| 4 | Reemplazar `AudioPool`/`EventBus` por señales: `dashed`, `slid`, `jumped`, `landed(fall_speed)` | El módulo compila en un proyecto vacío sin autoloads |
| 5 | `speed_multiplier: float` reemplaza el cast a `Player`; `stat_provider: Callable` opcional reemplaza `StatsComponent` | Sin upgrades, usa los valores base |
| 6 | Capas como `@export_flags_3d_physics var world_mask` | Mantle y grapple funcionan con otras capas |
| 7 | Arreglar problemas 6, 7 y 8 de §5 | Tests nuevos |
| 8 | Portar los 29 tests y sumar los de §5.10 | Suite verde |

### 6.4 Qué cambia según el juego nuevo (supuestos a confirmar)

- **Si es primera persona 3D:** el módulo entra casi entero.
- **Si es tercera persona:** sirve la física (Movement + Grapple + DashCharges). `CameraFeelComponent` hay que rehacerlo para una cámara orbital.
- **Si es 2D:** se reutilizan las **ideas y los números** (coyote, buffer, jump cut, gravedad asimétrica, cadenas de momentum, cargas de dash), no el código.

> **Pregunta de diseño abierta:** ¿el juego nuevo es FPS 3D como Mayhem? Cambia cuánto del módulo se reutiliza tal cual.

---

## 7. Consejos para tu crecimiento como Technical Designer

1. **Pasá los números del código a Resources y medí en unidades del jugador, no del motor.** En Mayhem los mejores comentarios traducen parámetros a experiencia ("apex 1.33 m, despeja un borde a la rodilla"). Hacelo sistemático: por cada parámetro, una columna "derivado" como la tabla de §3.1 (tiempo hasta velocidad máxima, altura de salto, metros del dash). Así el balance se discute con números que un diseñador entiende, y la IA puede proponer cambios sin tocar código.
2. **Escribí reglas de diseño como tests.** Mayhem ya tiene tests como `test_landing_costs_no_horizontal_speed` o `test_view_bob_can_never_move_the_aim`: son leyes de diseño ejecutables. Ese es el corazón del rol técnico con IA: cuando Claude Code cambia algo, el test te dice si rompió la *intención*, no solo el código. Sumá los que faltan para las cadenas de momentum.
3. **Documentá el "por qué", no el "qué".** El repo tiene un nivel excelente de comentarios de intención ("un arco simétrico es la fuente más ruidosa de flotante"). Eso es un **registro de decisiones** disperso. Juntarlo en un `DECISIONS.md` evita que vos o una IA "arreglen" algo que era así a propósito (por ejemplo, el slide sin boost al re-entrar).

---

## 8. Archivos clave

| Archivo | Líneas | Contenido |
|---|---|---|
| `scripts/components/movement_component.gd` | 437 | Máquina de estados y toda la física |
| `scripts/components/grapple_component.gd` | 135 | Grapple |
| `scripts/components/camera_feel_component.gd` | 166 | Bob, lean, golpe de aterrizaje |
| `scripts/util/dash_charges.gd` | ~65 | Cargas de dash (lógica pura) |
| `scripts/actors/player.gd` | 182 | Look y FOV por velocidad |
| `scripts/systems/bounce_pad.gd` | ~55 | Pads |
| `docs/Mayhem/03 Player and Movement.md` | | Documentación propia del repo |
| `docs/HANDOFF_FEEL_AND_FIXES.md` | | Deuda de feel conocida (dash sin cámara) |
| `tests/integration/test_player_movement.gd` | 315 | Tests de movimiento |
