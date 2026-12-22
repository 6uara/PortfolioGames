# PAN Y QUESO (título provisional): pasos 1 a 5

> Shooter competitivo 4v4 en primera persona con el movimiento de Mayhem y un draft de 16 habilidades únicas.
> Cubre **concepto, alcance, core loop, riesgos y prototipo**. El GDD se escribe después de pasar el prototipo.
> Fecha: 22/12/2026. Motor: Godot 4.x + GDScript tipado. Los números editables están en `balance/`.

**Convención:** 🟡 = supuesto mío, a confirmar. Todos los números son puntos de partida sin probar.

---

## 1. Concepto

### 1.1 Pitch

**Un 4v4 a toda velocidad donde las 16 habilidades del juego se reparten como en el patio: elegís una, el rival elige otra, y lo que no agarraste lo vas a tener en contra.**

### 1.2 Lo que pediste y cómo lo interpreté

| Pediste | Interpretación |
|---|---|
| 4v4 con gunplay y movimiento | FPS por rondas, una vida por ronda, con slide, bhop, dash, mantle y **gancho** de Mayhem para todos |
| 16 habilidades estilo pan y queso | Draft por turnos de 16 habilidades únicas, en **dos mitades de 8**. 8 jugadores × 2 = 16, así que **no sobra ninguna** |
| Habilidades que generan estados | Cada habilidad aplica un buff o un debuff: 8 y 8 (ver §5) |
| Ronda por eliminación, sin objetivo por ahora | Gana el último equipo con alguien vivo (ver §3) |
| Loadout por jugador | Antes de cada ronda elegís **una** de dos armas: pistola pesada o rifle (ver §5.4) |

### 1.3 Fantasía, público y plataforma

- **Fantasía:** ser el que entra enganchado por arriba, aturde a uno, le pega a otro en el aire y da vuelta un 1 contra 3.
- **Público:** jugadores de CS, Deadlock y shooters de movimiento que juegan en grupo de amigos.
- **Plataforma:** PC (Steam), mouse y teclado 🟡. Sin web ni móvil.

### 1.4 Referencias

| Referencia | Qué tomamos | Qué no |
|---|---|---|
| Counter-Strike | Rondas cortas, una vida, tensión del 1 contra 3 | Economía, precisión solo estando quieto |
| Deadlock, modo Street Brawl | 4v4 al mejor de 5 rondas con un draft corto entre medio ([wiki](https://deadlock.wiki/Street_Brawl)) | Torres, ítems, creeps |
| Dota 2, Ability Draft | Armar tu personaje eligiendo habilidades sueltas | Partidas largas, estadísticas de héroe |
| Mayhem | Movimiento, armas y varias utilidades | Hordas, tienda |

### 1.5 Qué lo hace distinto

1. **Las 16 habilidades están en todas las partidas.** Lo que cambia es quién tiene cada una. Elegir también es negar.
2. **Moverte bien no te arruina la puntería.** Es la diferencia central con CS.
3. **Un equipo se arma como un rompecabezas.** Uno deja Vulnerable, otro pega con Potenciado. Los combos salen de lo que cada equipo pudo elegir.

---

## 2. Alcance

### 2.1 Versión 1.0 🟡

| Ítem | Cantidad |
|---|---|
| Modos | 4v4 y 2v2 (8 habilidades, 2 por jugador) |
| Mapas | 3 simétricos, de unos 90 m de base a base |
| Habilidades | 16 |
| Armas | 2: pistola pesada tipo Deagle y rifle tipo AK-47. Se elige una por ronda |
| Partida | Primero a 5 rondas; 10 a 15 min estimados, más hasta 1 min 20 s por cada mitad del draft |
| Conexión | Salas con código para amigos primero; después, partida rápida |

### 2.2 Fuera de alcance

| Fuera | Motivo |
|---|---|
| Ranked con ELO y temporadas | Sin mucha gente conectada no funciona |
| Anti-cheat de terceros | El servidor autoritativo alcanza para la etapa de amigos |
| Zona de control, núcleo u otros objetivos | Sacados por decisión de Guara; pueden volver después del prototipo |
| Economía o compra de armas | El draft ya es la capa de decisión previa |
| Personajes con kit propio | Las habilidades son el personaje |
| Más de 16 habilidades | Con 16 ya hay **120 pares posibles** en un mismo jugador para balancear |
| Bots inteligentes | Solo blancos móviles para practicar en el prototipo |
| Skins, pase de batalla, consolas, crossplay | Después de validar que es divertido |

---

## 3. La ronda: solo eliminación

### 3.1 Regla principal

Una vida por ronda. **Gana el equipo que elimina a los 4 rivales.** El primero a 5 rondas gana la partida.

### 3.2 El problema y cómo se resuelve

Sin objetivo, al equipo que va ganando le conviene esconderse, y con gancho y dash escaparse es fácil. Si el reloj diera la ronda al que tiene más vivos, eso sería la mejor estrategia. Por eso **la ronda nunca termina por tiempo**: el tiempo empuja a pelear 🟡.

| Momento | Fase | Qué pasa |
|---|---|---|
| 0 a 60 s | Normal | Buscar, pelear, usar habilidades |
| 60 s | **Todos a la vista** | Todos los vivos quedan Marcados hasta el final. Nada lo quita, ni Velado ni Imparable |
| 75 s | **Desgaste** | Todos pierden 5 de vida por segundo y no se puede curar |
| 75 s en adelante | Pelear frena el desgaste | Pegarle a un rival frena **tu** desgaste durante 3 s |

- Con vida completa y sin pegarle a nadie, morís a los 100 s de ronda.
- Usa el estado Marcado que ya existe, así que cuesta poco programarlo.
- El desgaste puede matar, y esa muerte cuenta como cualquier otra.

**Riesgo que queda:** en el desgaste, el que tiene más vida puede escaparse y esperar. Es una ventaja ganada antes, y el rival lo ve todo el tiempo. Se mide en la Puerta B.

### 3.3 Muertes simultáneas

| Caso | Gana |
|---|---|
| Los últimos de cada equipo mueren en ticks distintos | El que murió después |
| Mueren en el mismo tick | El equipo que hizo más daño en la ronda, sin contar el desgaste |
| También empatan en daño | Se repite la ronda |

### 3.4 Qué tiene que dar el mapa

Sin un objetivo que junte a los equipos, los junta el mapa:

- Simétrico y chico: unos 60 m entre los puntos de aparición, para el primer contacto antes de los 15 s.
- Las mejores anclas y la altura están en el centro, a la vista de todos.
- Sin rincones con una sola entrada.

### 3.5 Objetivos guardados

Quedan descartados por ahora, no borrados: **zona de control que se muda** (3 posiciones, cambia cada 25 s, 30 s de control ganan) y **núcleo neutral** que se lleva al arco rival. Si la eliminación sola aburre, la zona es la primera que probaríamos.

---

## 4. El draft pan y queso

### 4.1 Reglas

| Regla | Valor |
|---|---|
| Grupos | Al empezar se sortean **dos grupos de 8**, con 4 buffs y 4 debuffs cada uno. Todos ven los dos desde el principio |
| Primera mitad | Antes de la ronda 1 se reparte el grupo 1. Cada jugador juega con una habilidad |
| Segunda mitad | Después de la ronda 3 se reparte el grupo 2. Cada jugador completa sus dos |
| Quién empieza | Sorteo con animación de los dos capitanes caminando pie contra pie |
| Qué se elige | Una habilidad por turno, visible para todos, única en la partida |
| Tiempo por turno | 10 s, con preselección. Si se agota, se asigna tu preselección o una al azar |
| Peor caso | 8 × 10 s = 1 min 20 s por mitad |
| Orden dentro del equipo | Lo acuerda el equipo antes de empezar y vale para las dos mitades |

- Una ronda que se repite por empate no cuenta para las 3.
- Como se gana con 5 rondas, la segunda mitad se juega siempre.
- La segunda elección responde a lo que ya viste del rival. Por eso se sacó el canje entre compañeros: era otra decisión en la misma pausa.

### 4.2 Orden de turnos

El patio usa A-B-A-B, pero eso favorece siempre al que empieza. Este orden conserva la idea y lo corrige:

```
Grupo 1 (antes de la ronda 1):     A1 B1 B2 A2 B3 A3 A4 B4
Grupo 2 (después de la ronda 3):   B4 A4 A3 B3 A2 B2 B1 A1
```

La segunda mitad es la primera al revés: quien elige primero también elige último, y el otro equipo abre. En 2v2 son dos grupos de 4, con 2 buffs y 2 debuffs: `A1 B1 B2 A2` y `A2 B2 B1 A1`.

Ventaja del equipo A según cuánto más fuertes sean las mejores habilidades (promedio de 20.000 sorteos):

| Momento | Valor parejo decreciente | Pocas muy fuertes (cada una vale 80% de la anterior) | Muy concentrado (60%) |
|---|---|---|---|
| Rondas 1 a 3, solo con el grupo 1 | 0% | 5.7% | 28.8% |
| Desde la ronda 4, con los dos grupos | 0% | 0% | 0% |

**Lectura:** es un cálculo simple que supone que todos eligen siempre la mejor disponible. Con la partida completa ningún equipo tiene ventaja en promedio, pero **las 3 primeras rondas favorecen un poco al que abre**. Si hay habilidades rotas, esa ventaja se vuelve grande. Por eso la meta es que ninguna se elija siempre primera.

### 4.3 El problema de los últimos turnos

El último de cada mitad recibe lo que queda, y partir el draft **no lo resuelve**. En el caso intermedio, el jugador más beneficiado de una partida se lleva en promedio 21.5% del valor y el menos beneficiado 7.2%; lo parejo sería 12.5%.

1. Quien elige último en una mitad elige primero en la otra.
2. Si en los tests molesta, agregar una habilidad a cada grupo y que sobre una por mitad.

---

## 5. Habilidades y armas

### 5.1 Kit base de todos

Correr, slide, bhop, mantle, **2 cargas de dash** que recargan en 6 s cada una y el **gancho**.

| Gancho | Valor | Motivo |
|---|---|---|
| Alcance y velocidad | 28 m, 22 m/s | Iguales a Mayhem |
| Recarga | 8 s 🟡 (Mayhem: 5) | Con 8 jugadores enganchándose, 5 s puede ser caótico |
| Dónde engancha | Solo en anclas marcadas 🟡, como en Mayhem | El rival puede prever por dónde venís, y es un control del diseño del mapa |

Cada ruta principal tiene al menos 2 anclas, para poder entrar enganchado desde los dos lados.

### 5.2 Estados

Son la pieza central: cada habilidad aplica un estado, y los estados se combinan entre compañeros.

| Debuff | Efecto | Máximo |
|---|---|---|
| **Aturdido** ⛔ | No movés, disparás ni usás habilidades. Conservás la inercia y se corta el gancho | 0.8 s |
| **Cegado** ⛔ | Pantalla blanca que se aclara. La mitad si no mirabas | 1.5 s |
| **Silenciado** ⛔ | Sin habilidades. El movimiento base sigue | 2.5 s |
| **Anclado** ⛔ | Sin salto, dash ni gancho | 1.5 s |
| **Lento** | Velocidad máxima ×0.6. Frena el exceso de a poco, no de golpe | 4 s |
| **Vulnerable** | Recibís ×1.2 de daño | 3 s |
| **Marcado** | El rival ve tu silueta a través de las paredes | 3 s |

| Buff | Efecto | Máximo |
|---|---|---|
| **Acelerado** | Velocidad en piso ×1.3 y slide sin fricción | 4 s |
| **Potenciado** | Hacés ×1.2 de daño | 5 s |
| **Protegido** | 40 de vida temporal, se gasta primero | 4 s |
| **Regenerando** | 40 de vida en 3 s. Recibir daño lo corta | 3 s |
| **Velado** | Casi invisible. Se corta al disparar o recibir daño | 4 s |
| **Imparable** | Limpia tus debuffs y te hace inmune | 2.5 s |

**Reglas** (⛔ = control duro):

1. El mismo estado no se acumula: queda el que termina más tarde.
2. Estados distintos conviven y se multiplican. Acelerado y Lento juntos dan ×0.78.
3. Después de un control duro tenés **4 s de resistencia**: el siguiente dura la mitad. Evita que te encadenen sin poder jugar.
4. Los debuffs afectan solo a rivales. El empuje de la granada también te mueve a vos.
5. Cada estado tiene su ícono, color y sonido, y **se ve en el cuerpo del rival**, no solo en la interfaz.

### 5.3 Las 16 habilidades

✅ = entra en el prototipo (4 buffs y 4 debuffs). Los nombres son provisionales. Datos completos en `balance/habilidades.csv` y `balance/estados.csv`.

**Dan un buff**

| Habilidad | Categoría | Estado | A quién | Además |
|---|---|---|---|---|
| ✅ **Sobremarcha** | Movimiento | Acelerado 4 s | vos | Te acelera al instante |
| **Estela** | Movimiento | Acelerado 2 s | vos y aliados | Dejás un rastro 5 s; pisarlo acelera |
| **Rebobinar** | Movimiento | Protegido 2 s | vos | Volvés a donde estabas hace 2.5 s con la vida actual y velocidad 0 |
| ✅ **Ímpetu** | Ataque | Potenciado 5 s | vos | Potenciado solo mientras vas a 10 m/s o más |
| ✅ **Cura** | Defensa | Regenerando 3 s | vos o un aliado a 10 m | 40 de vida |
| ✅ **Temple** | Defensa | Imparable 2.5 s | vos o un aliado a 10 m | Se puede usar aturdido o silenciado |
| **Blindaje** | Defensa | Protegido 4 s | vos y aliados a 8 m | 40 de vida temporal |
| **Manto** | Defensa | Velado 4 s | vos | Desaparece con un sonido audible a 12 m |

**Aplican un debuff**

| Habilidad | Categoría | Estado | A quién | Además |
|---|---|---|---|---|
| ✅ **Embestida** | Movimiento | Lento 2 s | rivales que toques | Impulso de 14 m/s durante 0.4 s hacia donde miras |
| ✅ **Granada de impulso** | Ataque | Vulnerable 3 s | rivales | 35 de daño máximo y empuje de 12 m/s en 4 m; a vos te empuja igual y te hace 10 |
| **Disparo perforante** | Ataque | Marcado 3 s | rivales | Carga visible de 0.6 s; 60 de daño y atraviesa una pared de hasta 1 m |
| **Mina adhesiva** | Ataque | Anclado 1.5 s | rivales | Se activa a 2.5 m; avisa 0.5 s y hace 40; una activa por jugador |
| ✅ **Granada aturdidora** | Control | Aturdido 0.8 s | rivales | 4 m de radio; explota 0.7 s después de caer |
| **Cegadora** | Control | Cegado 1.5 s | rivales | Granada de 8 m de radio; necesita línea de visión |
| ✅ **Campo lento** | Control | Lento 4 s | rivales | Zona de 5 m de radio |
| **Silenciador** | Control | Silenciado 2.5 s | rivales | Granada de 4 m de radio |

**Combos que buscamos**

| Combo | Resultado |
|---|---|
| Mina (Anclado) + Granada de impulso (Vulnerable) | El rival no escapa y recibe más daño |
| Ímpetu (Potenciado) + rival Vulnerable | ×1.44 de daño: el rifle mata en 5 balas en vez de 7 |
| Estela (Acelerado) + Granada aturdidora | Todo el equipo entra junto mientras el rival no puede responder |
| Temple (Imparable) contra Aturdidora | La respuesta existe, y en el draft se puede negar |

**Leyes de diseño** (cada una puede ser un test):

- Ninguna habilidad mata sola a alguien con vida completa.
- Todo control duro avisa antes de pegar.
- Toda habilidad aplica al menos un estado.
- Cualquier par tiene que poder usarse junto, porque el draft no prohíbe ninguno.

### 5.4 Loadout

Cada jugador elige **una** de dos armas y la puede cambiar entre rondas, durante los 8 s de preparación 🟡. No hay límite por equipo ni costo. Los nombres definitivos no pueden ser marcas reales.

| | Pistola pesada (tipo Deagle) | Rifle (tipo AK-47) |
|---|---|---|
| Para quién | El que confía en un tiro preciso | El que sostiene la mira sobre un blanco rápido |
| Daño al cuerpo | 60 | 18 |
| Daño a la cabeza | **126: mata de un tiro** hasta 25 m | 36 |
| Cadencia | 2.2 por segundo, semiautomática | 9 por segundo, automático |
| Cargador y recarga | 7 balas, 2.2 s | 30 balas, 2.1 s |
| Retroceso | Un golpe fuerte de 3° que se recupera antes del próximo tiro | El patrón aprendible que ya tiene Mayhem |
| Caída por distancia | De 25 a 50 m, hasta ×0.6 | De 25 a 55 m, hasta ×0.6 |

**Tiempo para matar** con 125 de vida, a menos de 25 m y sin fallar:

| Situación | Pistola, cuerpo | Pistola, cabeza | Rifle, cuerpo | Rifle, cabeza |
|---|---|---|---|---|
| Sin estados | 3 tiros, 0.91 s | 1 tiro, instantáneo | 7 tiros, 0.67 s | 4 tiros, 0.33 s |
| Con Potenciado o Vulnerable (×1.2) | **2 tiros, 0.45 s** | 1 tiro | 6 tiros, 0.56 s | 3 tiros, 0.22 s |
| Con los dos (×1.44) | 2 tiros, 0.45 s | 1 tiro | 5 tiros, 0.44 s | 3 tiros, 0.22 s |

**Qué vigilar:**

- La pistola gana mucho con un solo multiplicador, porque baja de 3 tiros a 2. Es la primera sospechosa si alguien domina.
- Contra Protegido (+40 de vida) la pistola deja de matar de un tiro a la cabeza. Es su respuesta natural.

**Dos cambios respecto de Mayhem:**

| Cambio | Motivo |
|---|---|
| Dispersión en el aire del rifle: de ×3.5 a **×1.5** | Hoy el rifle castiga saltar, y acá saltar es el juego |
| Balas instantáneas (hitscan) en el prototipo | A 180 m/s, un blanco a 30 m que va a 12 m/s ya se corrió 2 m. Además es más simple para la red |

---

## 6. Core loop

| Loop | Qué pasa | Por qué es divertido |
|---|---|---|
| **30 segundos** | Tomar velocidad → encontrar un ángulo → aplicar un estado → pelear → salir enganchado o rematar | Moverte te consigue la pelea y los estados la definen |
| **5 minutos** | 3 a 4 rondas. Aprendés qué habilidades tiene cada rival y cambiás el plan | "Ya usaron la aturdidora, entremos ahora" |
| **Sesión (30 a 60 min)** | 2 a 4 partidas, con un draft nuevo en cada una | Cada partida te toca otro personaje |

---

## 7. Riesgos, en orden de validación

| # | Riesgo | Cómo se ve si falla | Cómo se valida |
|---|---|---|---|
| R1 | **La red no aguanta este movimiento**, ahora con 8 ganchos a la vez y uno de los jugadores como servidor | Correcciones visibles, gancho que salta, tiros que no cuentan | Puerta A, antes de cualquier contenido |
| R2 | **Esconderse o escapar conviene más que pelear** | Rondas que siempre llegan al desgaste | Puerta B, midiendo cuándo y cómo termina cada ronda |
| R3 | **La primera muerte decide todo:** un 4 contra 3 ya no se da vuelta | El equipo que mata primero gana más del 80% | Puerta B |
| R4 | Gana siempre el que mejor apunta | El movimiento no cambia el resultado | Precisión contra blancos rápidos y lentos |
| R5 | El draft se vuelve siempre igual | Las mismas 3 habilidades salen primero | Registrar turno y resultado de cada elección |
| R6 | No se lee qué está pasando | Los jugadores no saben qué los mató | Preguntar después de cada muerte |
| R7 | **Los controles cansan:** pasás más tiempo sin poder jugar que jugando | "Me mataron sin poder hacer nada" | Puerta B, midiendo el tiempo bajo control duro |
| R8 | Servidores vacíos | No se puede jugar | Salas para amigos y 2v2 desde el día uno |

### 7.1 Qué hay hoy para la red en Godot

La base que propongo probar es **[netfox](https://github.com/foxssake/netfox)** (licencia MIT): predicción del cliente, corrección desde el servidor y rollback. Mayhem no tiene nada de red hoy.

| Lo que advierte su [documentación](https://foxssake.github.io/netfox/netfox/tutorials/rollback-caveats/) | Qué implica acá |
|---|---|
| `move_and_slide()` no conoce los ticks de netfox | Ajustar la velocidad con `NetworkTime.physics_factor` antes y después |
| `is_on_floor()` queda viejo al rebobinar | Un movimiento con velocidad cero antes de consultarlo. Afecta coyote, slide y aterrizaje |
| Los RigidBody no funcionan con rollback | Las granadas se simulan a mano, como ya hace el proyectil de Mayhem |
| Las máquinas de estado y los cooldowns sufren al re-simular | Estado, cargas de dash, timers, ancla del gancho y estados activos tienen que guardarse por tick |

Cosas del código de Mayhem que hay que cambiar para esto:

- El movimiento lee `Input` directo. Tiene que recibir un `MovementInput` por tick.
- El gancho mide tiempo con el reloj real. Tiene que contar ticks.
- La dispersión usa un azar distinto en cada máquina. Necesita una semilla por tick y jugador.
- El hit stop frena `Engine.time_scale`. Online no se puede: pasa a ser solo visual.

**Lo que no pude confirmar:** que netfox funcione bien con Godot 4.7, y que resuelva solo la compensación de lag de los disparos. Su [RewindableAction](https://foxssake.github.io/netfox/latest/netfox/nodes/rewindable-action/) sincroniza *cuándo* se dispara, pero la página no habla de rebobinar a los rivales a lo que veía el tirador. Las dos cosas se prueban en N0 y N4.

### 7.2 Qué decide cada lado

| Cosa | Servidor | Cliente |
|---|---|---|
| Movimiento propio | Decide | Predice |
| Disparo | Decide el impacto | Muestra fogonazo y trazadora al instante |
| Daño, muerte, puntaje, draft | Decide | Espera confirmación |
| Fase de la ronda y desgaste | Decide | Muestra lo confirmado |
| Estados | Decide los que recibís del rival | Predice los buffs que te das vos |
| Rivales | Decide | Los muestra interpolados, un poco en el pasado |

### 7.3 Steam

Guara pidió hacer la prueba directo sobre Steam. Steam resuelve la invitación y la conexión; **la predicción, el rollback y la compensación de lag los sigue haciendo el juego**.

| Tema | Decisión | Fuente |
|---|---|---|
| Integración | **GodotSteam** como GDExtension, 4.24 o más nueva, con su `SteamMultiplayerPeer`. La 4.24 corrige que un jugador pudiera hacerse pasar por el anfitrión | [Novedades](https://godotsteam.com/blog/archive/2026/) |
| Quién es el servidor | **Uno de los dos jugadores.** La versión de servidor dedicado de GodotSteam no incluye esta conexión | [Guía](https://godotsteam.com/tutorials/multiplayer_peer/) |
| Qué hace falta para probar | **Dos PCs y dos cuentas.** Steam no permite dos sesiones en la misma máquina | [Discusión](https://github.com/GodotSteam/GodotSteam/discussions/881) |
| App ID | Empezar con el de prueba (480, Spacewar). El propio cuesta USD 100, que se recuperan al llegar a USD 1000 de ventas | [Tarifa](https://partner.steamgames.com/doc/gettingstarted/appfee) |
| Lag simulado | Steam trae demora y pérdida artificiales, sin variación aleatoria | [Opciones](https://partner.steamgames.com/doc/api/steamnetworkingtypes) |

- **Sobre el 480:** hay [quien reporta](https://forum.godotengine.org/t/if-i-want-to-test-the-online-multiplayer-functionality-using-steam-do-i-need-to-register-a-game-or-will-using-the-480-app-be-sufficient/131625) que no le funcionó para crear salas. Si nos pasa, hace falta el propio. No sirve para distribuir el juego.
- **Ventaja del anfitrión:** juega sin lag. Alcanza para amigos; para competir en serio habrá que resolver servidores dedicados por otro camino.
- **No confirmado:** no encontré a nadie que documente netfox funcionando sobre Steam. Es lo primero que se prueba.

---

## 8. Prototipo mínimo

Dos puertas. **Si la A no pasa, no se empieza la B.**

### 8.1 Prueba de papel (gratis, se puede hacer hoy)

16 cartas con las habilidades, separadas en dos grupos de 8, y el orden de turnos de §4.2, con 2 a 8 amigos. Hacer 3 drafts, con una pausa entre mitades, y preguntar: ¿dudaste al elegir?, ¿le sacaste algo al rival a propósito?, ¿miraste el segundo grupo antes de elegir del primero?, ¿el último se sintió estafado?

### 8.2 Puerta A: la red sobre Steam (2 jugadores, mapa gris)

Detalle listo para Claude Code en `prueba_red_claude_code/`.

| Hito | Entrega | Verificación manual |
|---|---|---|
| N0 | Dos PCs conectadas por una sala de Steam, con netfox | Las dos cápsulas se ven moverse, sin errores en consola |
| N1 | Lag simulado, bots y métricas | Un error puesto a propósito aparece en el registro |
| N2 | Movimiento base en red | Salto de 1.33 m y dash de 2.56 m, iguales en los dos lados |
| N3 | Gancho en red, los dos jugadores a la vez | 20 enganches de cada uno sin saltos visibles |
| N4 | Rifle y pistola con compensación de lag | Un tiro centrado en un blanco a 12 m/s cuenta como impacto |
| N5 | Lento y Aturdido aplicados por el rival | El gancho se corta en los dos lados a la vez |
| N6 | Medición final con bots y prueba de dos personas | Informe con la tabla de abajo completa |

**Criterio, con 100 ms de ida y vuelta y 1% de pérdida, medido en el invitado (el anfitrión no tiene lag):**

| Métrica | ✅ Pasa | ❌ No pasa |
|---|---|---|
| Correcciones de más de 0.25 m por minuto, sin gancho | ≤ 1 | > 4 |
| Lo mismo, con gancho | ≤ 3 | > 8 |
| Impactos que ve el tirador y confirma el servidor | ≥ 95% | < 85% |
| Tiempo de simulación por tick del servidor con 8 jugadores simulados | ≤ 8 ms | > 14 ms |

- **Entre medio:** una iteración más y se vuelve a medir.
- **Falla solo el gancho:** se prueba una versión más simple, con trayectoria fija hacia el ancla. Si tampoco pasa, se frena: el gancho es parte del kit base.
- **Falla el movimiento base:** se frena y se revisa el motor de red antes de invertir más.

### 8.3 Puerta B: la diversión (2v2, 8 habilidades)

El 2v2 mantiene la misma proporción: 4 jugadores × 2 = 8 habilidades. Alcanza con 4 personas.

| Hito | Entrega | Verificación manual |
|---|---|---|
| J0 | Mapa gris simétrico de 45 m con rutas alta, media y baja | Primer contacto en menos de 10 s |
| J1 | Loadout, vida, muerte y rondas por eliminación | Partida completa a 5 rondas; el arma se cambia entre rondas |
| J2 | Todos a la vista, desgaste y muertes simultáneas | Quieto y con vida completa, morís a los 100 s; cada caso de §3.3 se cumple |
| J3 | Sistema de estados y las 8 habilidades marcadas con ✅ | Cada estado se activa solo desde un panel de prueba; la resistencia reduce a la mitad el segundo control |
| J4 | Draft en dos mitades: sorteo de dos grupos de 4 (2 buffs y 2 debuffs), `A1 B1 B2 A2` antes de la ronda 1 y `A2 B2 B1 A1` después de la ronda 3 | Los dos grupos se ven desde el principio; nadie puede repetir habilidad; el tiempo agotado asigna una; en las rondas 1 a 3 cada uno tiene una sola |
| J5 | Feel básico: marcador de impacto, sonido de dash, estela y aviso de cada fase | Se sabe que empezó el desgaste sin mirar el reloj |
| J6 | Registro por ronda y variantes A/B editables | CSV con duración, fase final, primera muerte, armas y habilidades |

**Playtest:** 4 personas, 3 partidas, al menos 2 grupos distintos.

| Métrica | ✅ Es divertido si | ❌ No lo es si | Valida |
|---|---|---|---|
| Rondas que terminan antes del desgaste (75 s) | ≥ 75% | < 50% | R2 |
| Tiempo hasta el primer contacto | ≤ 15 s | > 30 s | R2 |
| El equipo que mata primero gana la ronda | 55% a 75% | > 85% | R3 |
| Reparto de armas elegidas | Ninguna pasa el 70% | Una pasa el 85% | Balance |
| Velocidad media en combate | ≥ 9 m/s | < 7.5 m/s | R4 |
| Duración media de ronda | 25 a 65 s | < 15 s o > 80 s | Loop |
| Habilidad más elegida primera, contando solo las mitades en las que estaba disponible | < 50% | > 75% | R5 |
| El equipo que abre gana las rondas 1 a 3 (orientativo hasta juntar 30 rondas) | 45% a 55% | > 65% | R5 |
| Jugadores que cambian de plan en la segunda mitad y saben decir por qué | ≥ 50% | < 25% | Draft |
| Tiempo de vida bajo control duro | ≤ 5% | > 10% | R7 |
| Piden otra partida | ≥ 3 de 4 | ≤ 1 de 4 | Core |

**Decisión:**

- **7 o más ✅ de 11 y ningún ❌ en la última fila:** se escribe el GDD y se pasa a 4v4.
- **❌ en R2 o R3:** adelantar las fases (45 y 60 s) y achicar el mapa. Si sigue mal, volver a la zona de control de §3.5.
- **❌ en "piden otra partida":** se replantea el concepto antes de agregar contenido.

**Preguntas al terminar:** ¿Qué ronda te acordás y por qué? ¿Qué te mató sin que entendieras? ¿Qué estado te frustró más? ¿Qué habilidad no querrías que te toque? ¿Te escapaste alguna vez en lugar de pelear?

---

## 9. Decisiones y supuestos

| # | Tema | Estado | Motivo |
|---|---|---|---|
| D1 | 4v4, gunplay y movimiento, 16 habilidades por draft | ✅ Pedido por Guara, 22/12/2026 | |
| D2 | Eliminación u objetivo ganan la ronda | ⛔ Reemplazada por D3 | |
| D3 | Solo eliminación por ahora | ✅ Pedido por Guara, 22/12/2026. Antes había elegido zona de control | |
| D4 | Todos tienen gancho | ✅ Pedido por Guara, 22/12/2026 | |
| D6 | La prueba de red va sobre Steam | ✅ Pedido por Guara, 22/12/2026 | |
| D7 | Loadout: pistola tipo Deagle o rifle tipo AK-47 | ✅ Pedido por Guara, 22/12/2026 | |
| D5 | Las habilidades generan estados (buffs y debuffs) | ✅ Pedido por Guara, 22/12/2026 | |
| D8 | El draft se parte en dos mitades de 8 | ✅ Elegido por Guara, 22/12/2026 | Se empieza a jugar antes y la segunda elección responde al rival |
| S1 | La segunda mitad va después de la ronda 3 y no hay canje entre compañeros | 🟡 | Menos decisiones en la misma pausa |
| S2 | El gancho usa anclas y recarga en 8 s | 🟡 | Rutas previsibles y menos caos con 8 jugadores |
| S3 | Una vida por ronda, sin reaparición | 🟡 | Es lo que da sentido a ganar por eliminación |
| S4 | Una sola arma, sin costo, cambiable entre rondas | 🟡 | Una sola capa de decisión previa |
| S5 | Fases: a la vista a los 60 s y desgaste a los 75 s | 🟡 | Evita que convenga esconderse |
| S6 | Título provisional "Pan y Queso" | 🟡 | Nombra la mecánica que lo distingue |

## 10. Glosario

| Término | Significado |
|---|---|
| Loadout | El arma que cada jugador elige para la ronda |
| Desgaste | Fase final: todos pierden vida salvo quien le pega a un rival |
| Anfitrión e invitado | El jugador cuya PC hace de servidor, y el que se conecta a ella |
| Mitad | Cada una de las dos partes del draft |
| Turno | Una elección dentro del draft |
| Tick | Un paso de simulación del servidor (60 por segundo) |
| Estado | Buff o debuff temporal sobre un jugador |
| Control duro | Debuff que te saca una acción: Aturdido, Cegado, Silenciado o Anclado |
| Rollback | Volver a un tick anterior y re-simular con la información correcta |
| Compensación de lag | Evaluar el disparo según lo que veía el tirador |

## 11. Consejos de Technical Designer

1. **Diseñá con presupuesto de red.** La columna `riesgo_red` de `habilidades.csv` es una herramienta de diseño: si dos habilidades son igual de divertidas, entra la más barata.
2. **Separá el estado de la habilidad.** Un `StatusEffectData` (qué hace) y un `AbilityData` (cómo se aplica) permiten que Claude Code cree habilidades nuevas combinando datos, y que un cambio en Lento se aplique a todas a la vez.
3. **Poné la puerta de salida antes de empezar.** Escribir hoy qué resultado te hace frenar evita defender la idea cuando ya le pusiste un mes.
