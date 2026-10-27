# Cyber City 2099 — Transporte del Nexus

## Regla de diseño

El mapa muestra la infraestructura antes de pedir una decisión. El jugador ve la red de metro, las estaciones y una ruta posible sobre el mapa; el modal de transporte solo aparece después de elegir un destino y un medio disponible. Así, el coste y la interacción no sustituyen la lectura espacial de la ciudad.

## M1 // Vector Transit

`M1 // Vector Transit` es una línea visible en verde ácido, separada visualmente de la ruta personal cian. Recorre los cuatro sectores en este orden:

```text
Corporativo → Comercial/residencial → Industrial → Puerto/utilities
```

En la ciudad global funciona como esquema de red con estaciones. Dentro de cada sector sigue una polilínea explícita asociada a carreteras, cruces y portales registrados. No se calcula como una recta entre edificios. Un pulso recorre la línea para indicar servicio y los nodos de estación informan que el modo Metro está disponible.

La ruta elegida por el jugador conserva su color de navegación y sus puntos animados propios. Cuando usa Metro, la ruta solo incorpora los tramos y portales que declaran soporte para `m1_vector`.

## Autorización de viaje

Después de seleccionar destino, el Nexus ofrece el medio que puede completar la ruta y muestra origen, destino, minutos, tarifa y saldo antes de iniciar el viaje.

| Medio | Interacción | Resultado visible |
| --- | --- | --- |
| Metro | Deslizar la credencial Nexus a la derecha a través del validador M1. | Lectura de tarjeta, comprobación de red y apertura de acceso. |
| Taxi | Deslizar la misma credencial por una terminal de ruta. | Validación de tarifa y enlace con el vehículo asignado. |
| Vehículo | Mantener la llave y girarla 90° a la derecha. | Contacto, verificación de coste operativo y motor estable. |
| A pie / subterráneo | Usa la confirmación accesible general. | No fuerza una metáfora de pago o encendido que no corresponde al modo. |

El teclado mantiene alternativas accesibles: `Enter` realiza el gesto asistido y `Escape` cancela. Cancelar también funciona mientras se valida; invalida la operación pendiente y no puede producir una autorización tardía.

Una tarifa insuficiente muestra un estado rojo claro y el mensaje de que no se cobró nada. La terminal queda visible hasta que el jugador la cierre o elija otra opción. La interacción no inventa saldo, propiedad de vehículo ni disponibilidad de ruta.

## Pago y persistencia

`NexusTransportAuthorizer` solo autoriza la intención con una copia del contexto visual. Nunca recibe ni modifica `LifeState`, el reloj, el inventario ni los créditos.

Tras la autorización, `TravelService.travel` vuelve a validar ruta, horario y saldo, y realiza el débito junto con cambio de ubicación, reloj, eventos y guardado. La operación usa una única persistencia e idempotencia; si falla, restaura ubicación, créditos, reloj, eventos y estado aleatorio anteriores. Por ello, deslizar una tarjeta o girar una llave nunca puede cobrar dos veces ni dejar un pago sin viaje.

## Sonido y transición

La tarjeta usa contacto, validación y rechazo breves. El vehículo usa contacto de arranque y salida; su canal de conducción se detiene al llegar al destino. Una vez que `TravelService` confirma el resultado, la transición muestra origen, destino, modo, carretera o línea, etapas de enlace y progreso; se cierra sola y mantiene la entrada bloqueada hasta completar el viaje.

## Criterios verificables

- La M1 es visible en el mapa global y en cada sector que atraviesa.
- Un trayecto Metro no puede usar un tramo de carretera o portal sin soporte M1.
- Una tarjeta Metro o Taxi y una llave de Vehículo solo producen una autorización por gesto.
- Saldo insuficiente, cancelación y liberación o giro incompleto no modifican `LifeState`.
- Un fallo de persistencia posterior a la autorización conserva el estado anterior.
