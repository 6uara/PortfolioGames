# Plan de la prueba de red

> Una tarea, un commit. Al terminar cada hito, el usuario prueba y confirma.
> Primero se construyen los instrumentos (N1) y después lo que se mide.

| Hito | Resultado |
|---|---|
| N0 | Dos cápsulas conectadas por Steam |
| N1 | Lag simulado, bots y métricas |
| N2 | Movimiento base en red |
| N3 | Gancho en red |
| N4 | Rifle y pistola con compensación |
| N5 | Lento y Aturdido en red |
| N6 | Medición final sobre Steam e informe |

## 1. Hitos

### N0: conexión por Steam

| # | Tarea | Verificación | Aceptación |
|---|---|---|---|
| N0.1 | Proyecto, carpetas, capas, input map, GUT | Abrir y correr GUT | Sin errores |
| N0.2 | Instalar netfox (última estable; v1.35.3 es la que vimos) y GodotSteam (4.24 o más nueva); fijar 60 ticks | Abrir en Godot 4.7 | Sin errores; versiones anotadas en el README |
| N0.3 | Importador de CSV a `.tres` | Correrlo | Los valores coinciden con los CSV |
| N0.4 | Interfaz de transporte y versión ENet | Anfitrión e invitado en una PC | Conectan y desconectan sin errores |
| N0.5 | Cápsula que camina con entrada y estado en rollback | Mover en uno y mirar en el otro | Se ve en los dos |
| N0.6 | Transporte Steam y pantalla inicial | **El usuario, con dos PCs y dos cuentas** | La sala se crea, el invitado entra y las cápsulas se mueven |
| N0.7 | Control de versión del build | Cambiar un CSV en una PC | Se corta con un mensaje claro |

**Frenos:**

- Si netfox o GodotSteam fallan en 4.7, probar una vez la versión de Godot más alta en la que funcionen los dos y preguntar antes de seguir.
- Si N0.5 anda por ENet pero N0.6 no, el problema es de Steam. Revisar en este orden: sesión iniciada, estado del relay, creación de la sala, App ID 480.
- Si el 480 no permite crear salas, avisar: hace falta un App ID propio (USD 100) y lo decide el usuario.

### N1: instrumentos

| # | Tarea | Verificación | Aceptación |
|---|---|---|---|
| N1.1 | `lag_proxy.gd` para ENet y opciones de lag de Steam | Leer el ping en cada transporte | Total de 100 ms ± 15 en los dos |
| N1.2 | Bots `ground` y `strafe` | Correr dos bots por ENet | 60 s sin humano |
| N1.3 | Métricas de corrección y del anfitrión | Correr y abrir los CSV | Todas las columnas de spec §12 |
| N1.4 | **Prueba del medidor:** el anfitrión corre al invitado 1 m a propósito | Tecla del panel | Aparece exactamente un evento |
| N1.5 | Panel: ping, tick, error actual, eventos por minuto (F1) | Mirarlo | Coincide con el CSV |

### N2: movimiento

| # | Tarea | Verificación | Aceptación |
|---|---|---|---|
| N2.1 | `MovementSim` sin red, con botones derivados | Tests | Salto entre 1.30 y 1.42 m (1.33 teórico; a 60 ticks da cerca de 1.40); dash 2.56 m ± 0.15; slide entra a 10 m/s |
| N2.2 | Cargas de dash como dos valores | Tests | Cada carga vuelve sola a los 6 s |
| N2.3 | `head_height` simulado | Slide y salto rápido | La cámara no tiembla |
| N2.4 | Conectar al rollback con todo el estado de spec §4 | Dos clientes | Mismo movimiento en los dos |
| N2.5 | `test_resim_is_identical`: simular 120 ticks, volver al 60 y repetir | Test | Diferencia < 0.001 m |
| N2.6 | `RemoteView` con interpolación | Mirar al bot con lag | El rival se mueve parejo |
| N2.7 | Medir el bot `ground` con lag, 3 corridas de 60 s | Resumen | Se informa el número |

### N3: gancho

| # | Tarea | Verificación | Aceptación |
|---|---|---|---|
| N3.1 | Arena de spec §13 | Recorrerla | Las 8 anclas funcionan |
| N3.2 | `GrappleSim` sin red | Tests | Llega, se suelta y recarga según el CSV |
| N3.3 | Al rollback, más re-simulación en medio del vuelo | Test | Diferencia < 0.001 m |
| N3.4 | Cuerda visible para los dos | Mirar al rival | Sale de su mano y termina en el ancla |
| N3.5 | Bot `grapple`; medir los dos a la vez | Resumen | 20 enganches por jugador, se informa el número |

### N4: rifle

| # | Tarea | Verificación | Aceptación |
|---|---|---|---|
| N4.1 | `hit_math.gd`: rayo contra esfera y cápsula | Tests | Casos de frente, borde, atrás y desde adentro |
| N4.2 | `StateHistory` con interpolación | Tests | Tick 10.5 da el punto medio |
| N4.3 | `WeaponSim`: loadout, cadencia, cargador, recarga | Test | Rifle: 27 disparos en 3 s ± 1. Pistola: uno por apretón, máximo 2.2 por segundo |
| N4.4 | `ShotResolver` con `view_tick` y tope | Test con historial falso | Pega donde estaba el blanco, no donde está |
| N4.5 | Vida, muerte y reaparición en 1 s | Matar al rival con cada arma | Rifle: 7 al cuerpo o 4 a la cabeza. Pistola: 3 al cuerpo o 1 a la cabeza |
| N4.6 | Bot `aim` con las dos armas, contra blanco a 12 m/s y contra `strafe` | Resumen | Se informa el porcentaje |

### N5: estados

| # | Tarea | Verificación | Aceptación |
|---|---|---|---|
| N5.1 | `StatusSim` con `slow` y `stun` por ticks | Tests | Empiezan y terminan en el tick exacto |
| N5.2 | Aplicarlos al rival desde el panel | Aturdir en pleno gancho | El gancho se corta en los dos |
| N5.3 | Medir con `debuff_delay_ticks` 0 y 8 | Resumen | Tabla con las dos variantes |

### N6: medición final

| # | Tarea | Verificación | Aceptación |
|---|---|---|---|
| N6.1 | **Steam, dos PCs, con bots:** 5 corridas de 60 s por prueba, y otra vez con los roles invertidos | Resumen con los CSV de las dos PCs | Mediana y peor corrida |
| N6.2 | Carga por ENet: anfitrión con 7 invitados bot `grapple` (8 jugadores) | `server_ticks.csv` | Percentil 95 de `sim_ms` y modelo de CPU |
| N6.3 | Barrido en ENet: 0, 60, 100 y 150 ms | Resumen | Tabla por latencia |
| N6.4 | `INFORME.md` | Leerlo | Tabla de §3, diferencias entre Steam y ENet, límites y recomendación |
| N6.5 | Prueba humana por Steam (§4) | La hace el usuario | Respuestas anotadas |

## 2. Reglas de parada

- Un hito que no llega al número después de **dos iteraciones** se frena y se informa.
- N3 tiene plan B (spec §7). Usarlo requiere avisar.
- Ningún umbral se cambia sin que el usuario lo decida.

## 3. Criterio de aprobación

**Sobre Steam**, en el invitado, con 100 ms totales de ida y vuelta y 1% de pérdida por sentido. Vale la **mediana** de 5 corridas. La fila del anfitrión se mide por ENet, porque por Steam harían falta 8 cuentas.

| Métrica | ✅ Pasa | 🟡 Una iteración más | ❌ No pasa |
|---|---|---|---|
| Correcciones por minuto, bot `ground` | ≤ 1 | 1 a 4 | > 4 |
| Correcciones por minuto, bot `grapple` | ≤ 3 | 3 a 8 | > 8 |
| Impactos vistos por el invitado que el anfitrión confirma, por arma | ≥ 95% | 85 a 95% | < 85% |
| Tiempo del anfitrión por tick con 8 jugadores (percentil 95) | ≤ 8 ms | 8 a 14 ms | > 14 ms |

- Las correcciones cercanas a un debuff se informan aparte y no deciden.
- **Todo ✅ y prueba humana positiva:** se pasa al 2v2.
- **❌ en `ground`:** frenar. Se revisa la base de red.
- **❌ solo en `grapple`:** plan B; si falla, se rediseña el gancho, porque es de todos los jugadores.
- **✅ en ENet y ❌ en Steam:** el juego está bien y el problema es de la conexión. Revisar tamaño de paquete y agrupado.
- **❌ solo en el anfitrión:** probar 30 ticks midiendo todo de nuevo.

Los umbrales son un criterio de partida, no un estándar de la industria. La prueba humana puede contradecirlos.

## 4. Prueba humana

Dos personas por Steam, cada una en su casa si se puede. 15 minutos, cambiando de anfitrión a la mitad. No decirles cuánto lag hay.

1. ¿Sentiste que el juego te movió de lugar? ¿Cuándo?
2. ¿Hubo un tiro que debió pegar y no pegó?
3. ¿Moriste estando ya cubierto?
4. Del 1 al 5, ¿qué tan bien responde el gancho?
5. Como invitado, jugá 5 minutos sin lag agregado y 5 con 100 ms, sin saber cuál es cuál. ¿Los distinguís?
6. ¿Se nota la ventaja del anfitrión?

**Positiva:** 4 o más en la pregunta 4 y ninguna queja repetida por los dos.
