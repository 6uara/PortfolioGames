# Qué decide el servidor y qué decide el cliente

El **servidor** es la PC del anfitrión, que también juega. **Cliente** es cada jugador en su propia PC. El anfitrión no tiene atajos: su jugador pasa por el mismo código que los demás.

La regla: **el cliente manda intenciones y el servidor manda resultados.** El cliente no espera la respuesta para mover a su propio jugador: calcula lo mismo que va a calcular el servidor y, si difiere, se corrige.

## Reparto

| Cosa | Quién decide | Qué hace el cliente mientras tanto |
|---|---|---|
| Teclas, mouse, hacia dónde miro | **Cliente dueño** | Es lo único que manda |
| Posición y velocidad propias | Servidor | Las predice: se mueve en el acto |
| Slide, dash, salto, mantle y sus cargas | Servidor | Los predice |
| Gancho: si engancha, dónde y cuándo suelta | Servidor | Lo predice |
| Balas, recarga y cadencia | Servidor | Las predice |
| Si un disparo pegó, y dónde | Servidor | Muestra la trazadora; el marcador de impacto **espera** |
| Vida, muerte y reaparición | Servidor | Espera |
| Lentitud y aturdimiento | Servidor, que los anuncia unos ticks antes | Los aplica en el mismo tick que el servidor |
| Cuándo empieza y termina la ronda, quién gana, puntaje | Servidor, que lo anuncia medio segundo antes | Muestra lo anunciado |
| Daño del cierre y del desgaste | Servidor | Lo predice: sale de su posición y del reloj |
| Movilidad por matar, vida de la Vaquita | Servidor | Espera |
| Posición de los rivales | Servidor | Los muestra unos 50 ms atrás, interpolados. No los predice |
| Quién juega, dónde aparece, con qué arma arranca | Servidor | Pide el arma |
| Cámara, HUD, trazadoras, sonido | **Cliente** | No afectan la partida |

## Lo que viaja

- **Cliente → servidor, cada tick:** movimiento, mirada, botones, qué momento del rival estaba viendo y el arma que quiere. Van también los dos ticks anteriores, por si se pierde un paquete. Nunca posición, daño ni "le pegué".
- **Servidor → todos, cada tick:** el estado completo de cada jugador.
- **Servidor → todos, confiable:** lista de jugadores, debuffs programados y resultado de cada disparo.

## Cuánto se le cree al cliente

| Dato | Límite |
|---|---|
| Movimiento | Se recorta a largo 1: no se puede correr más rápido |
| Mirada | Se acepta. Un aimbot no se detecta acá |
| Momento que veía del rival | Se rebobina hasta `max_rewind_ms` (250 ms), no más |
| Arma | Solo las que existen, y en ronda solo se cambia en la preparación |
| Dónde están los rivales | Llega siempre, no solo con todos a la vista: un cliente modificado podría mostrarlos |
| Números no válidos | Se descartan |

El anfitrión tiene ventaja: juega sin ping y su PC es la que decide. Entre amigos se acepta; para un juego competitivo hace falta un servidor dedicado, y eso queda fuera de esta prueba.

## Que nadie quede trabado en el (0, 0, 0)

El síntoma clásico: el primero que se conecta anda y el resto queda clavado en el origen. Casi siempre es una de estas causas.

| Causa | Cómo se evita acá |
|---|---|
| La autoridad de la entrada se asigna cuando el nodo ya está en el árbol, o en una sola PC | `NetPlayer.setup()` la asigna **antes** de `add_child()`, igual en todas las PCs |
| El nombre del nodo cambia entre PCs y los mensajes no encuentran destino | El nombre sale del peer id: `Player<id>` |
| El punto de aparición lo pone solo el servidor y al cliente no le llega | Viaja el número de lugar y cada PC calcula la misma posición |
| Dos sistemas escriben la posición | Solo la escribe la simulación en rollback |
| Todos leen el teclado, o se activa la cámara de otro | Solo el dueño tiene fuente de entrada y cámara activa |
| El jugador aparece antes de que el reloj de red esté en hora | El cliente se presenta recién después de sincronizar |

Se comprueba con `./pyq movilidad` (en Windows, `pyq movilidad`): abre 4 jugadores y **cada PC** verifica que ve a los 4, que aparecieron separados y fuera del origen, que todos se alejaron más de 5 m, y que maneja a su propio jugador y a ningún otro. Mirar solo desde la PC del primero no alcanza, porque ahí el error no se ve.

Hay que correrla después de tocar la conexión, la aparición o la entrada.

## Al agregar algo nuevo

1. ¿Cambia quién gana? Lo decide el servidor.
2. ¿El jugador tiene que sentirlo al instante? Se predice, y su estado va en `PlayerState`.
3. ¿Afecta a otro jugador? No se predice: se espera al servidor o se anuncia con anticipación.
4. ¿Es solo para ver u oír? Es del cliente, y se dispara solo la primera vez que corre el tick (`is_fresh`).
