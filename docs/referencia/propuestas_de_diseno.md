# PAN Y QUESO: qué agregaría al diseño

> Propuestas sobre `01_concepto_a_prototipo.md`, contrastadas con juegos parecidos. Fecha: 22/12/2026.
> **P1 confirmada por Guara el 22/12/2026. El resto sigue sin confirmar.** Cada propuesta dice qué cambia, por qué y cómo saber si funcionó.
> 🟡 = número de partida sin probar. Los valores están en `variantes_propuestas.csv`.

## 1. Resumen

El diseño ya tiene identidad: movimiento, draft y estados. Le falta **ritmo** (qué pasa dentro de la ronda y a lo largo de la partida) y **límites** (cuántas habilidades y cuánto control aguanta un jugador).

| # | Propuesta | Problema que ataca | Costo | Cuándo |
|---|---|---|---|---|
| P1 | **Draft en dos mitades:** 8 habilidades al empezar y 8 después de la tercera ronda | Draft largo, siempre igual y sin vuelta atrás | Bajo | Prototipo |
| P2 | **Dos usos por ronda** de cada habilidad | Demasiadas habilidades volando a la vez | Muy bajo | Prototipo |
| P3 | **Cada debuff te saca una sola cosa,** y aturdido podés disparar | Morir sin poder jugar | Bajo | Prototipo |
| P4 | **Un premio en el centro y un cierre desde afuera** | Esconderse o escapar | Medio | Prototipo, con y sin premio |
| P5 | **Matar te devuelve movilidad** | El que queda en desventaja no puede dar vuelta la ronda | Muy bajo | Prototipo |

También hay tres ajustes chicos en §7: la pistola, la tarjeta de muerte y el Manto.

---

## 2. P1: draft en dos mitades ✅ confirmada

### Cómo funciona

1. Al entrar a la partida se sortean las 16 habilidades en **dos grupos de 8**, con 4 buffs y 4 debuffs cada uno. Todos ven los dos grupos desde el principio.
2. **Primera mitad**, antes de la ronda 1: se reparte el grupo 1. Cada jugador tiene una habilidad.
3. Se juegan **3 rondas**.
4. **Segunda mitad:** se reparte el grupo 2, con el orden invertido. Cada jugador completa sus dos habilidades.

```
Grupo 1 (antes de la ronda 1):     A1 B1 B2 A2 B3 A3 A4 B4
Grupo 2 (después de la ronda 3):   B4 A4 A3 B3 A2 B2 B1 A1
```

Es el mismo orden que ya tenías, cortado al medio. En 2v2 son dos grupos de 4: `A1 B1 B2 A2` y `A2 B2 B1 A1`.

### Por qué

| Qué mejora | Detalle |
|---|---|
| Se empieza a jugar antes | La espera inicial máxima baja de 2 min 40 s a 1 min 20 s |
| Se aprende de a poco | Las primeras rondas tienen 8 habilidades en juego, no 16 |
| La segunda elección responde a algo | Ya viste quién te está ganando y con qué |
| Varía más | Una misma habilidad solo puede salir primera en la mitad de las partidas, porque la otra mitad cae en el grupo 2 |
| Permite planear | "Agarro Vulnerable ahora porque en la segunda mitad viene Ímpetu" |

### Qué funcionó en otros juegos

- **Deadlock, Street Brawl (4v4):** el draft de ítems se repite en cada ronda y dura 50 s ([wiki](https://deadlock.wiki/Street_brawl)). La crítica que recibió es que el héroe se elige libre y [los más fuertes aparecen en casi todas las partidas](https://www.pcgamer.com/games/moba/deadlocks-new-street-brawl-mode-is-like-a-better-version-of-the-infamous-moba-all-random-all-mid-but-i-think-it-could-stand-to-be-even-more-chaotic/). El sorteo de grupos ataca justo eso.
- **Omega Strikers:** después de cada set se elige de un pozo compartido de 8 mejoras, casi todas únicas ([guía](https://www.highgroundgaming.com/omega-strikers-best-awakenings/)).
- **Dota 2, Ability Draft:** se reparten 40 habilidades de un pozo de 48, así que sobran 8 ([guía de jugadores](https://dotafire.com/dota-2/guide/a-guide-to-ability-draft-7792)). Acá no sobra ninguna, y por eso al último le toca lo que queda.

### Qué no resuelve

Lo simulé con la misma cuenta del documento original (cada habilidad vale 80% de la anterior, 20.000 sorteos):

| | Draft único | Dos mitades |
|---|---|---|
| Ventaja del equipo que empieza | 0.7% | 0% |
| Parte del jugador más beneficiado | 21.3% | 21.5% |
| Parte del jugador menos beneficiado | 7.8% | 7.2% |

**No mejora el reparto entre jugadores.** Si el último se siente estafado, la solución sigue siendo emparejar las habilidades o que sobren dos.

También probé que **el equipo que va perdiendo elija primero** en la segunda mitad. Si es el mismo que empezó la partida, le da 4.8% de ventaja; si es el otro, nada. Es despareja y difícil de explicar, así que no la recomiendo.

### Cómo saber si funciona

✅ Los jugadores cambian de plan en la segunda mitad y saben decir por qué. ❌ La pausa del medio corta el ritmo o la usan para mirar el celular.

---

## 3. P2: dos usos por ronda

### El problema, en números

Con las recargas actuales de `habilidades.csv` (14 a 20 s) y los 8 jugadores vivos:

| Segundo de la ronda | Usos posibles hoy | Con tope de 2 |
|---|---|---|
| 30 | 35 | 32 |
| 45 | **51** | 32 |
| 60 | **67** | 32 |

Es un techo, porque la gente muere y guarda habilidades. Aun así, es más de una habilidad por segundo, además de ganchos y dashes.

### Cómo funciona

- Cada habilidad tiene **2 usos por ronda**. La recarga actual queda como espera mínima entre los dos.
- Con P1, las primeras 3 rondas tienen un techo de **16 usos**. El caos crece cuando la gente ya entiende.
- La interfaz muestra dos puntos junto a cada habilidad propia. La del rival no se muestra: hay que contarla.

### Por qué

- **Vuelve real una frase de tu core loop:** "ya usaron la aturdidora, entremos ahora". Con recargas de 18 s nadie lleva esa cuenta; con dos usos, sí.
- **Valorant fue en esa dirección.** En el [parche 11.08](https://playvalorant.com/en-us/news/game-updates/valorant-patch-notes-11-08/) subió varias recargas de 40 a 60 s para exigir más coordinación y mejor momento de uso. Antes, su equipo de balance había dicho que [estaba de acuerdo en que había demasiada utilidad](https://www.pcgamesn.com/valorant/riot-response-too-much-utility).
- **Es más barato para la red:** menos granadas y zonas simultáneas para simular.

### Cómo saber si funciona

✅ Los jugadores nombran qué habilidades gastó el rival. ❌ Mueren con los dos usos sin gastar en más de la mitad de las rondas: ahí el tope sobra o les falta confianza para usarlos.

---

## 4. P3: cada debuff te saca una sola cosa

### El problema

1. **El stun actual mata.** Dura 0.8 s sin poder hacer nada, y el rifle mata al cuerpo en 0.67 s. Quien te aturde con la mira puesta ya ganó. Rompe tu propia regla de que ninguna habilidad mata sola.
2. **La resistencia deja un hueco.** El segundo control dura la mitad, pero no se aclara qué pasa con el tercero. Si se encadenan Silenciado, Cegado, Anclado y Aturdido, son **4.4 s** seguidos de control.
3. **Lento no cuenta como control duro, y acá lo es.** Son hasta 4 s al 60% de velocidad en un juego que se trata de moverte.

### La regla nueva

> **Un debuff te saca una sola cosa. Siempre te queda una respuesta.**

| Estado | Te saca | Te deja | Hoy | Propuesto 🟡 |
|---|---|---|---|---|
| **Aturdido** | Moverte y usar habilidades | **Apuntar y disparar,** sin mira. Conservás la inercia | 0.8 s sin nada | 0.8 s |
| **Cegado** | Ver | Moverte y disparar | 1.5 s | Blanco total 0.5 s y se aclara hasta 1.5 s |
| **Anclado** | Salto, dash y gancho | Caminar, disparar, habilidades | 1.5 s | 1.5 s |
| **Silenciado** | Habilidades | Todo el movimiento y disparar | 2.5 s | 2.5 s, deja de contar como control duro |
| **Lento** | Velocidad | Todo lo demás | ×0.6 hasta 4 s, también en el aire | ×0.7, solo en el piso, y 1.5 s después de salir de la zona |

Aturdido saca dos cosas, movimiento y habilidades. Es la excepción a propósito, porque es el más corto y el más avisado.

**Inmunidad en lugar de resistencia:** después de Aturdido, Cegado o Anclado, sos inmune a los tres durante **3 s**. Se muestra con un contorno blanco para que el rival no desperdicie su habilidad.

**Lento solo en el piso** le da una respuesta de movimiento: saltar o engancharte para salir.

### Qué funcionó en otros juegos

- **The Finals** es el caso más parecido: un shooter con mucha movilidad. Su pistola aturdidora causaba "muertes lentas e inevitables". En la [versión 2.6.0](https://www.shacknews.com/article/139757/the-finals-update-2-6-0-patch-notes) la cambiaron para que el aturdido pudiera usar la mira, agacharse y usar habilidades. Sigue lento y sin saltar, "vulnerable, pero con una chance de pelear".
- **Overwatch 2** sacó la mayoría de los controles. Su director dijo que con varios stuns encadenados el juego se sentía [como estar dentro de un pinball](https://kotaku.com/overwatch-2-mei-cassidy-grenade-crowd-control-season-5-1850511922). Después agregó de vuelta una granada que frena y bloquea la movilidad, para poder responder a los personajes muy móviles. Conclusión: **sacar todo tampoco sirve**, y Anclado es una buena herramienta.
- **Valorant** bajó varios aturdimientos de 3.5 a 2.5 s en el 11.08, y buscó que cada debuff se comporte siempre igual.

### Cómo saber si funciona

✅ Tiempo de vida bajo control duro ≤ 5% y al menos 1 de cada 5 aturdidos sobrevive. ❌ "Me mataron sin poder hacer nada" aparece en más de una respuesta por partida.

---

## 5. P4: que el centro atraiga y el borde castigue

Hoy la ronda tiene presión, pero solo desde los 60 s, y con un hueco: en el desgaste, **el que va ganando en vida puede escaparse** con dash y gancho, y el que persigue pierde vida igual que él.

### Cómo funciona

| Momento | Hoy | Propuesto 🟡 |
|---|---|---|
| 15 s | Nada | Se anuncia la **Vaquita** en el centro |
| 20 s | Nada | Aparece la Vaquita: 100 de vida. El equipo que le da **el último tiro** se lleva el premio |
| 45 s | Nada | Todos a la vista |
| 60 s | Todos a la vista | **Cierre:** 8 de daño por segundo si estás a más de 20 m del centro. El radio baja a 6 m hasta el segundo 80. No se puede curar |
| 75 s | Desgaste para todos | Sigue el cierre |
| 90 s | Sigue el desgaste | 5 por segundo para todos, estén donde estén |

**Premio de la Vaquita:** 100 de curación repartidos entre los **vivos** del equipo, con tope de 50 por jugador y sin pasar la vida máxima.

| Vivos | Cura a cada uno |
|---|---|
| 4 | 25 |
| 3 | 33 |
| 2 | 50 |
| 1 | 50 |

**No es un objetivo:** no gana la ronda ni suma puntos, así que respeta tu decisión de solo eliminación. Es un motivo para cruzarse antes de los 45 s. "Vaquita" es un nombre provisional: lo que juntan entre todos y se reparte.

### Por qué

- **El cierre arregla el hueco:** esconderse afuera cuesta 8 por segundo, y esperar en el centro es gratis hasta el segundo 90. Escapar deja de ser la mejor jugada.
- **Todo pasa en un mismo lugar.** Las anclas y la altura ya estaban en el centro; ahora la Vaquita y el cierre también.
- **Ayuda más al que tiene menos vivos,** sin regalarle nada: hay que ir a buscarla.
- **El último tiro genera la jugada:** se puede robar desde lejos con la pistola, o bajar enganchado y tapar los tiros.

### Qué funcionó en otros juegos

| Juego | Cómo lo resuelve | Qué tomo |
|---|---|---|
| **Battlerite** (arena por eliminación) | Un orbe central a los 20 s, con 60 de vida. El último golpe cura y da energía a todo el equipo, y el doble de energía si queda uno solo ([wiki](https://battlerite.gamepedia.com/Energy_Rune)) | La Vaquita, casi igual |
| **Call of Duty, Gunfight** (2v2) | 40 s de ronda, después una bandera durante 10 s y, si nadie gana, [define la vida](https://www.callofduty.com/guides/multiplayer-modes/call-of-duty-guides-modern-warfare-iii-mode-gunfight) | Adelantar la presión. No tomo el desempate por vida: premia esconderse |
| **Titanfall 2, Live Fire** (6v6 con mucho movimiento) | Rondas de [1 minuto](https://www.pcgamer.com/respawn-reveals-new-titanfall-2-live-fire-mode-and-upcoming-ui-changes); gana la eliminación o quien tiene la bandera al final | Con este movimiento, 60 s alcanzan |
| **Overwatch, Eliminación** | Si se estira, [se abre un punto de captura](https://twinfinite.net/guides/overwatch-anniversary-lockout-elimination/) | Queda guardado, como tu zona de control |

Los tres últimos terminan usando un objetivo como desempate. **Que tu ronda no lo tenga es una apuesta propia**, y por eso hay que medirla primero.

### Cómo saber si funciona

✅ Al menos 75% de las rondas terminan antes del cierre, y los dos equipos disputan la Vaquita en más de la mitad de las rondas en que aparece. ❌ El que se lleva la Vaquita gana más del 70%: el premio es muy grande.

---

## 6. P5: matar te devuelve movilidad

**Regla:** al matar a un rival recuperás **1 carga de dash** y **el gancho**. No recuperás vida ni usos de habilidades.

### Por qué

- **La primera muerte pesa mucho en cualquier shooter sin reaparición.** En CS2, quien mata primero gana el [72% de 60.581 rondas profesionales](https://esportsodds.gg/learn/cs2-opening-duels) y entre [65 y 73% en partidas comunes](https://scope.gg/guides/cs2-first-kill-round-win-rate-premier-faceit/).
- **En 4v4 pesa un poco más que en 5v5.** Con un modelo simple donde cada pelea es una moneda, el 4 contra 3 lo gana el 66%; si tener más armas cuenta del todo, el 74%. Tu criterio de 55 a 75% es alcanzable, pero está cerca del borde.
- **Cumple tu fantasía** de dar vuelta un 1 contra 3: cada muerte te da la salida hacia la siguiente pelea.
- **No agranda la diferencia de vida,** que es lo que más ayuda al que ya va ganando.

**Riesgo:** el equipo que gana también recupera movilidad. Si la primera muerte pasa a valer más del 80%, se limita a cuando tu equipo tiene menos vivos.

---

## 7. Tres ajustes chicos

### 7.1 Pistola: de 60 a 50 de daño al cuerpo

Con 60, un solo multiplicador de ×1.2 baja de 3 tiros a 2 y **parte a la mitad el tiempo para matar**. El rifle, con el mismo buff, mejora solo 17%. Con 50 y ×2.5 a la cabeza:

| Situación, a menos de 25 m | 60 de daño (hoy) | 50 de daño |
|---|---|---|
| Cuerpo, sin estados | 3 tiros, 0.91 s | 3 tiros, 0.91 s |
| Cuerpo, con Potenciado **o** Vulnerable | **2 tiros, 0.45 s** | 3 tiros, 0.91 s |
| Cuerpo, con los **dos** | 2 tiros, 0.45 s | **2 tiros, 0.45 s** |
| Cabeza, sin estados | 1 tiro (126) | 1 tiro (125 justo) |
| Cabeza contra Protegido | 2 tiros | 2 tiros |

La pistola sin estados queda igual, y el salto grande pasa a ser el **premio del combo entre dos compañeros**.

### 7.2 Tarjeta de muerte

Al morir ves 3 s quién te mató, con qué arma, a qué distancia y **qué estados tenías encima**. Después mirás a un compañero y podés marcarle un lugar cada 5 s. En Rainbow Six Siege los muertos [siguen aportando con cámaras y drones](https://realsport101.com/article/rainbow-six-siege-gameplay-after-death-changes-detailed-test-server-changes-drone-controls-bulletproof-camera-rework), con la condición de que estar vivo siempre sea mejor. La tarjeta sirve además para depurar: si no la podés completar, tampoco la entiende el jugador.

### 7.3 Manto: invisible solo en movimiento

Velado funciona **mientras vas a 8 m/s o más**, y se nota una distorsión de cerca. En The Finals, la invisibilidad generó [quejas por ser imposible de ver](https://www.videogamer.com/news/the-finals-cloaking-ability), y la hicieron más visible en movimiento. Atarla a la velocidad evita que sirva para esconderse. No entra en el prototipo.

---

## 8. Lo que no agregaría

| Idea | Motivo |
|---|---|
| Habilidad definitiva que se carga | Una capa más sobre 16 habilidades; tapa el gunplay |
| Economía | El draft ya es la decisión previa, y da ventaja al que va ganando |
| Curación pasiva | Alarga la ronda y premia esconderse |
| Más controles duros | Con tres alcanza; cada uno suma tiempo sin jugar |
| Bloquear la habilidad con la que ganaste, como [Overwatch Lockout](https://twinfinite.net/guides/overwatch-anniversary-lockout-elimination/) | Buena idea, pero le saca a la gente lo que eligió en el draft |
| Más armas | Primero hay que saber si las dos actuales se reparten bien |

## 9. Después del prototipo

- **Muchos mapas chicos antes que pocos grandes.** [STRAFTAT](https://www.pcgamer.com/games/fps/best-fps-2024-straftat), hecho por dos hermanos, salió con más de 70 arenas y rondas de segundos. Es el modelo de alcance más realista para vos.
- **Que sea bueno con 4 amigos.** Spectre Divide tuvo 400.000 jugadores en su primera semana y [cerró a los seis meses](https://pcgamer.com/games/fps/spectre-divide-and-its-studio-are-shutting-down-after-just-six-months-the-industry-is-in-a-tough-spot-right-now), con un promedio de 263 conectados en febrero. El 2v2 con sala por código es tu seguro contra eso.
- **No reemplazar el modo que funciona.** Battlerite cambió su arena casual por un modo con objetivos, y sus reseñas positivas [bajaron de 91% a 31% en dos días](https://www.pcgamer.com/the-battlerite-community-isnt-thrilled-with-its-new-objective-based-battlegrounds-mode). Si la zona vuelve, que sea un modo aparte.

---

## 10. Cómo entraría en el prototipo

La Puerta A (red) **casi no cambia**: solo conviene probar Aturdido con disparo permitido. El resto entra en la Puerta B.

| Hito | Qué se suma | Verificación manual |
|---|---|---|
| J1 | Pistola con 50 de daño; matar recarga 1 dash y el gancho | 3 tiros al cuerpo matan; con las cargas en 0, una muerte te deja engancharte |
| J2 | Vaquita y cierre, cada uno con su interruptor | Quieto en el borde morís cerca del segundo 76; quieto en el centro, en el 115 |
| J3 | Dos usos por ronda, estados nuevos e inmunidad de 3 s | Aturdido podés disparar; un segundo control dentro de los 3 s no hace nada |
| J4 | Draft en dos grupos de 4 (2v2) | Después de la ronda 3 se abre la segunda mitad con el orden invertido |
| J5 | Tarjeta de muerte | Muestra los estados que tenías |
| J6 | El registro guarda qué interruptores estaban activos | Cada fila del CSV tiene su configuración |

### No probar todo junto

Si cambian cinco cosas y la partida mejora, no sabés cuál fue. Orden para una sesión de 4 personas:

1. **P2, P3 y P5 quedan siempre activas.** Corrigen problemas que ya se ven en los números.
2. **Partida 1:** sin Vaquita.
3. **Partida 2:** con Vaquita.
4. **Partida 3:** la eligen ellos. **Lo que eligen vale más que lo que contestan.**
5. El draft en dos mitades se compara con otro grupo, porque la segunda vez ya conocen las habilidades.

---

## 11. Lecciones de Technical Designer

1. **Buscá los saltos, no los promedios.** El daño avanza en tiros enteros. Un buff de 20% puede no hacer nada o duplicar un arma, y eso se ve en una tabla antes de jugar.
2. **Calculá el peor caso.** 51 usos en 45 s y 4.4 s de control encadenado salieron de multiplicar tu propio CSV. Pedile a Claude Code esa cuenta cada vez que cambies un dato.
3. **Escribí reglas que se puedan testear.** "Un debuff te saca una sola cosa" sirve para revisar cualquier habilidad futura.
4. **Copiá la función, no la forma.** El orbe de Battlerite sirve porque obliga a cruzarse. Que cure o dé otra cosa es secundario.
