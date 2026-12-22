# Informe de la prueba de red

**22 de diciembre de 2026. Estado: pasa en el banco local. Falta la prueba que decide, sobre Steam.**

La pregunta es si el movimiento, con gancho, rifle y pistola pesada, se siente bien online sobre Steam con 100 ms de ida y vuelta. En una sola PC, con lag simulado y bots, los cuatro números del criterio pasan. Eso dice que la base de red es correcta. **No responde la pregunta todavía:** faltan las corridas por Steam entre dos PCs (N6.1) y la prueba con personas (N6.5).

## Resultado contra el criterio

Banco ENet, 5 corridas de 60 s por prueba (8 en `grapple`, para juntar enganches), 1 % de pérdida por sentido, ping total medido de 102 a 108 ms.

| Métrica | Mediana | Peor corrida | Pasa con | Resultado |
|---|---|---|---|---|
| Correcciones por minuto, bot `ground` | 0,0 | 0,0 | ≤ 1 | Pasa |
| Correcciones por minuto, bot `grapple` | 0,0 | 0,0 | ≤ 3 | Pasa |
| Impactos confirmados, rifle contra blanco a 12 m/s (1660 vistos) | 100 % | 100 % | ≥ 95 % | Pasa |
| Impactos confirmados, rifle contra jugador que esquiva (1005) | 100 % | 100 % | ≥ 95 % | Pasa |
| Impactos confirmados, pistola contra blanco a 12 m/s (410) | 100 % | 100 % | ≥ 95 % | Pasa |
| Impactos confirmados, pistola contra jugador que esquiva (318) | 100 % | 100 % | ≥ 95 % | Pasa |
| Anfitrión con 8 jugadores, ms por tick (p95) | 6,99 | **8,46** | ≤ 8 | Pasa, con poco margen |

El invitado hizo 23 enganches en la prueba de gancho; el plan pide 20.

### Por latencia (N6.3)

Una corrida de 40 s por celda. Con 0 ms pedidos quedan unos 20 ms propios del banco.

| Ping medido | Correcciones, `ground` | Correcciones, `grapple` | Rifle contra jugador que esquiva |
|---|---|---|---|
| 20 a 24 ms | 0 | 0 | 134 de 134 |
| 60 a 63 ms | 0 | 0 | 136 de 136 |
| 102 a 104 ms (corridas de 60 s) | 0 | 0 | 1005 de 1005 |
| 149 a 155 ms | 0 | 0 | 129 de 130 |

### Debuffs con aviso y sin aviso (N5.3)

Tres corridas de 60 s por fila. `0` aplica el debuff en el acto; `8` lo anuncia 8 ticks antes.

| Prueba | Aviso | Correcciones cerca del debuff, por minuto | Error máximo |
|---|---|---|---|
| `ground` | 0 ticks | mediana 0, peor 2 | 0,59 m |
| `ground` | 8 ticks | 0 | 0,13 m |
| `grapple` | 0 ticks | mediana 1, peor 2 | 0,41 m |
| `grapple` | 8 ticks | 0 | 0,13 m |

**Conviene avisar 8 ticks antes** (133 ms): sin aviso, el jugador afectado sufre tirones. El aviso debería alcanzar hasta unos 260 ms de ping, pero solo se midió con 100. En una corrida anterior de 40 s, `grapple` con aviso tuvo una corrección de 0,46 m que no se repitió en estas.

### ¿El medidor mide?

Tantos ceros obligan a desconfiar del instrumento. Al correr al invitado 1 m a propósito, registra **exactamente un evento** (N1.4).

## Que todos se puedan mover

`pyq movilidad` abre 4 jugadores y cada PC comprueba que ve a los 4, que nadie apareció en el (0, 0, 0) ni encima de otro, que todos se movieron y que maneja a su jugador y a ninguno más. Pasa.

La prueba se validó rompiendo el juego a propósito de tres formas, y detectó las tres: invitados sin control de su entrada, anfitrión manejando a todos, y aparición en el origen. También se probó el teclado real, con ventana, en dos invitados a la vez y en uno que sale y vuelve a entrar. Corre en cada push a GitHub.

## Lo que esto no prueba

- **Steam.** No se probó ni una conexión: hacen falta dos PCs y dos cuentas. Se verificó que GodotSteam 4.24 carga en Godot 4.8 y que existe todo lo que el código usa. El formato de sus estadísticas de ping queda como supuesto.
- **Cómo se siente.** Un bot no se queja. Las preguntas están en el plan, §4.
- **Dos procesadores distintos.** Acá anfitrión e invitado corren en la misma máquina y calculan idéntico. Entre dos PCs puede haber diferencias mínimas que sumen correcciones.
- **Costo de dibujar.** El tiempo del anfitrión se midió sin ventana. Lo que tarde en dibujar va aparte.
- **Pérdida en ráfagas.** La pérdida simulada es pareja; el wifi real pierde varios paquetes seguidos.

## Límites conocidos

- **Anfitrión con 8 jugadores.** Se midió en un Xeon de 2,3 GHz con 4 hilos compartidos entre los 8 jugadores y el proxy. Una PC de escritorio debería andar mejor, pero hay que medirlo.
- **Subida del anfitrión.** Con 8 jugadores usa unos 575 kB/s (4,7 Mbit/s); con 2, unos 26 kB/s. Para un 4v4 en conexiones hogareñas conviene comprimir el estado, que hoy va en números de 32 bits.
- **Ventaja del anfitrión.** Juega sin ping.
- **Morir ya cubierto.** El servidor rebobina hasta 250 ms para darle la razón al que dispara.

## Diferencias con la spec

| Qué | Por qué |
|---|---|
| Godot 4.8 en vez de 4.7 | Pedido por Guara |
| Todo el estado del jugador va en una sola propiedad (`PlayerState`) | Con una propiedad por variable, netfox no daba abasto con 8 jugadores |
| `shared_state_sync.gd` reemplaza el envío de estados de netfox | netfox arma el paquete una vez por invitado; acá, una vez para todos. El p95 bajó de 16,1 a 7,0 ms. El addon no se modificó |
| netfox sincronizado a la física | `move_and_slide()` necesita correr en el frame de física |
| La cápsula del cuerpo termina debajo de la cabeza | Si no, un tiro a la cabeza podía contar como cuerpo |
| El daño entra en el tick siguiente | La víctima pudo haberse simulado antes que el tirador |
| Aturdido se puede mirar, no actuar | Trabar la cámara marea y no cambia la prueba |
| El proxy descuenta 20 ms | Es el ping que el banco ya tiene; así el total da 100 |
| Los disparos del último medio segundo no cuentan si no llegó la respuesta | Todavía estaba en viaje |
| Filas nuevas en los CSV | Números que hacían falta y no estaban; las supuestas dicen `SUPUESTO` |

## Recomendación

**Hacer ya la prueba por Steam.** No hace falta ir a 30 ticks ni al plan B del gancho. No conviene empezar el 2v2 hasta tener ese resultado.

1. Exportar con `pyq exportar` y copiar la carpeta a las dos PCs (README, "Jugar por Steam").
2. Correr los bots `ground`, `grapple` y `aim`, 5 veces cada uno, y repetir con los roles invertidos.
3. Hacer la prueba humana de 15 minutos.

| Si pasa esto | Hacer esto |
|---|---|
| Todo pasa y la prueba humana es positiva | Seguir con el 2v2 |
| Pasa acá y falla en Steam | Revisar la conexión: tamaño y agrupado de paquetes |
| Falla solo el gancho | Plan B de la spec, §7 |
| Falla el movimiento | Frenar y revisar la base |

## Pendiente

| Hito | Falta |
|---|---|
| N0.6 | Sala de Steam entre dos PCs |
| N1.1 | Confirmar que el ping total en Steam da 100 ± 15 ms |
| N6.1 | Bots por Steam, con los dos roles |
| N6.5 | Prueba humana |

Los datos crudos no van al repo. Se regeneran con `pyq medir`.
