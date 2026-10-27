# Cyber City 2099 — Flujo del jugador y sistema visual de interfaz

Estado: dirección aprobada para integrar el prototipo jugable. Este documento concreta la experiencia descrita por el director del proyecto y sustituye la navegación técnica por pestañas como referencia de producto.

Las capturas externas entregadas por el usuario son referencia exclusiva de acabado gráfico: limpieza, jerarquía, contraste, uso de imágenes y densidad. Sus nombres, funciones, pestañas, economía y estructura de contenido no forman parte del diseño de Cyber City 2099.

## 1. Recorrido principal

```text
Inicio
  ├─ Continuar → Nexus HUD
  ├─ Nueva partida → Creador → Confirmación → Nexus HUD
  ├─ Cargar partida → Selector de vidas → Nexus HUD
  ├─ Ajustes
  └─ Tienda

Nexus HUD
  ├─ Misiones
  ├─ Mapa → Ciudad → Sector → Ubicación → Viaje → Mapa local
  ├─ Canal de noticias
  ├─ Mensajes / contactos
  ├─ Mercado
  ├─ Actividad de campo
  └─ Navegación persistente: Inventario, Cyberware, Perfil y Estadísticas

Amenaza confirmada → Advertencia → Combate → Resultado → Campo o mapa
```

El jugador no navega por sistemas de desarrollo. Se mueve entre aplicaciones de un dispositivo personal llamado **Nexus**, que da una explicación interna al HUD, al mapa, al inventario y a las comunicaciones.

## 2. Principios de experiencia

1. Cada pantalla responde qué está ocurriendo, dónde está el jugador y qué puede hacer a continuación.
2. Hora, ubicación, créditos y estado neural permanecen visibles dentro de una partida.
3. Las acciones principales tienen controles grandes y legibles en formato vertical 720 × 1280.
4. La interfaz revela complejidad por niveles: ciudad, sector, ubicación y detalle.
5. Las transiciones comunican viaje, peligro, cambios del mundo o deterioro neural; no son galerías separadas.
6. El modo Developer queda fuera del recorrido del jugador.

## 3. Lenguaje visual

La interfaz combina novela gráfica tecnológica y anime cyberpunk con una ejecución limpia. Negro y gris carbón dominan; la ciudad aparece en fotografías e ilustraciones oscuras detrás del contenido. Las líneas son finas y los bloques tienen aire. El neón se usa para selección, recursos y peligro, no para encerrar cada elemento.

### Paleta funcional

| Token | Color | Uso |
| --- | --- | --- |
| Fondo profundo | `#050812` | Base y zonas de descanso visual |
| Superficie | `#080B0EE8` | Paneles y tarjetas editoriales |
| Cian Nexus | `#20E6DC` | Navegación, selección y datos activos |
| Magenta identidad | `#D62D65` | Personaje, facciones y eventos narrativos |
| Ámbar alerta | `#F4B942` | Riesgo, coste y acciones temporales |
| Rojo combate | `#FF365E` | Daño, hostilidad y confirmaciones peligrosas |
| Texto primario | `#F2F7FA` | Lectura principal |
| Texto secundario | `#8CA5B8` | Metadatos y ayuda |

La paleta funcional anterior define los roles semánticos del sistema. El dispositivo Nexus permite elegir un perfil visual global desde `GameSettings.interface.theme_id`: `nexus_cyan`, `vanta_violet`, `aegis_amber`, `mirage_rose` o `verdant_kernel`. Los perfiles cambian superficie, selección, líneas y glow; advertencia, peligro y éxito conservan su significado y siempre se acompañan de texto o forma.

La calibración aparece antes del creador de identidad y también desde Ajustes. La previsualización es reversible y solo `APLICAR` persiste el perfil del dispositivo.

### Jerarquía

- Marca y nombre de pantalla: 28–44 px.
- Datos críticos y botones: 18–24 px.
- Texto de contenido: 16–20 px.
- Metadatos: nunca menores de 14 px en la referencia 720 × 1280.
- Cada pantalla dispone de un solo foco visual dominante.

## 4. Pantallas

### Menú principal

Una vista vertical de Cyber City ocupa el fondo. La marca y el estado de red aparecen arriba; las acciones se agrupan abajo en un panel oscuro. **Continuar** es la acción primaria cuando existe una vida. Nueva partida, Cargar, Ajustes y Tienda mantienen jerarquías secundarias claras.

### Creador de personaje

El retrato seleccionado domina la pantalla. El jugador elige presentación masculina o femenina, variante de piel, uno de ocho cabellos y nombre. Todas las miniaturas proceden de recortes aislados: ningún asset puede contener píxeles del retrato vecino. El resultado se guarda dentro de `Life.protagonist`.

### Nexus HUD

La barra superior contiene hora, día, ubicación, red, nivel, progreso y créditos. El centro muestra una tarjeta visual del objetivo y una lista corta de acciones disponibles sobre un fondo propio del interior tecnológico del dispositivo. Los bordes del Nexus mantienen paquetes de red, rutas y telemetría de estado que se actualizan con la vida, la hora, la ubicación, la revisión y el estado neural. Las aplicaciones secundarias usan iconos pequeños cerca del borde inferior. La barra persistente mantiene Inventario, Cyberware, Perfil y Estadísticas. El mapa global nunca se usa como fondo del Nexus: queda reservado para las vistas de mapa y campo.

### Mapa

La primera vista enseña la ciudad completa con los cuatro sectores registrados: comercial/residencial, corporativo, industrial y puerto/utilities. Un toque en un sector aproxima la cámara con una animación breve y carga su ilustración detallada. Los iconos son archivos individuales con margen interno y `keep_aspect`; nunca se coloca una lámina de ocho completa. Una ubicación seleccionada muestra horario, tiempo, coste, nodo de carretera y medio de transporte antes de confirmar.

El mapa ocupa el viewport seguro completo; el día, la hora, los créditos, la ubicación y el estado neural se superponen con superficies transparentes. Los sectores se seleccionan mediante nodos con iconos dentro del propio mapa, no mediante una fila de botones separada. En la vista global, cada distrito presenta un icono principal y tres señales compactas que resumen su actividad; no son ubicaciones falsas ni reemplazan el zoom de distrito. El filtro es un único control compacto y los modos de transporte aparecen solo después de seleccionar un destino. La posición inicial es Mercado Neón. Cada punto de interés está vinculado a un nodo del catálogo de carreteras y las rutas recorren polilíneas explícitas, cruces y portales entre sectores. Los puntos de tránsito se desplazan sobre la ruta calculada y no atraviesan edificios. La ficha contextual y sus acciones `IR // EJECUTAR` y `DESCANSAR` viven dentro del lienzo para que nunca queden debajo del mapa.

Los iconos de ubicación describen el lugar en vez de repetir el mismo marcador: comercio, servicio, peligro, facción, inteligencia, objetivo, misión, transporte, viaje, propiedad, evento temporal y crisis. La posición actual es una insignia superpuesta y no sustituye el icono base de la ubicación. Una ubicación oculta conserva una señal parcial `NO DESCUBIERTA` hasta que la inteligencia la revele; entonces muestra su icono real y se vuelve seleccionable. Cada sector abre inicialmente con el filtro Normal para que nunca parezca vacío por conservar un filtro anterior.

### Combate

Una advertencia de entrada separa exploración y combate. El enemigo ocupa el centro, con vida, intención y distancia cerca de su figura. Las opciones de combate están debajo y el equipo disponible forma una bandeja inferior. Rojo y ámbar quedan reservados para peligro e intención hostil.

### Inventario y Cyberware

Inventario muestra un busto blanco de hombros hacia arriba, con cabello y ojos negros, elegido según la presentación del personaje. Cyberware cambia a un escáner anatómico completo con huesos, columna y conexiones neurales. Sus diez slots canónicos son Neural, Óptico, Brazos, Manos, Torso, Circulatorio, Esqueleto, Piel, Piernas e Interno; cinco se colocan a cada lado y muestran el contenido real del estado neural. Las siluetas permanecen separadas de los paneles interactivos y no contienen texto horneado.

Los slots de Arma, Armadura y Cyberware abren selectores contextuales. Solo enseñan instancias compatibles que pertenecen al jugador; un resultado vacío se comunica con un panel informativo. Las operaciones de equipar, desequipar, instalar y retirar persisten la vida. No se ofrecen generadores de equipo, loot de prueba ni instalaciones de demostración desde estas ventanas.

## 5. Tratamiento de assets

- Toda lámina se corta desde una cuadrícula registrada y añade margen de seguridad dentro de cada celda.
- Todo icono integrado se entrega como PNG RGBA con fondo realmente transparente; un recorte rectangular con fondo negro no cumple el requisito.
- Los recortes se revisan aislados antes de entrar en `game/assets`.
- Iconos de inventario y mapa usan contenedor cuadrado, margen de 12–16 %, ajuste proporcional y fondo independiente.
- Retratos mantienen encuadre, ropa, iluminación y escala entre variaciones.
- La UI añade marcos, selección, estados y texto. Esos elementos no se hornean en la imagen.

## 6. Movimiento y respuesta

- Entrada de pantalla: 180–260 ms, desplazamiento vertical corto y fundido.
- Selección: cambio inmediato de borde, brillo discreto y respuesta háptica configurable.
- Botones: placa oscura con degradado cian/magenta muy tenue, pistas internas, cuatro pines de estado y microglitches breves en el perímetro. El texto permanece estable; el glitch nunca desplaza la etiqueta ni bloquea la pulsación.
- Navegación principal: Nexus, Inventario, Cyberware y Perfil forman un carrusel circular. Se cambia mediante la barra inferior o un deslizamiento horizontal; la pestaña activa mantiene borde, texto y señal cian iluminados.
- Cabecera en partida: Atrás usa historial real; Ajustes abre la configuración global y Menú guarda la vida antes de regresar al inicio.
- Fondos: cada ventana combina una imagen propia con geometría procedural animada. Nexus usa cuatro variantes del interior tecnológico del dispositivo, una por tema, con una zona central de bajo contraste; Inventario usa plano técnico y barrido ámbar; Cyberware, anillos neurales; Perfil, biometría; Mapa, radar; Misiones, ruta táctica; Noticias, barrido de emisión; Ajustes, flujo de señales.
- Densidad: Nexus puede mostrar hasta cuatro bandas ambientales y las transiciones pueden mostrar rails laterales de estado. La decoración permanece detrás de las superficies interactivas y nunca atraviesa texto crítico.
- Transiciones: cada handoff muestra destino, hora, ubicación, vida abreviada, revisión, neural, créditos, secuencia de eventos y tema. Los paquetes avanzan por líneas rectas desde los rails hacia el enlace central; una lluvia vertical de letras y números aporta el lenguaje Matrix sin cubrir el foco. Los códigos ambientales son diegéticos y no representan nuevas estadísticas jugables.
- Viaje entre ubicaciones: después de confirmar, el estado se persiste primero y la transición se ejecuta automáticamente con origen, destino, modo, ruta, identificador de carretera, paquetes y las etapas `HANDSHAKE`, `ROUTING`, `VERIFYING`, `MOUNTING` y `LINK STABLE`. La entrada queda bloqueada durante el handoff y no aparece un botón `CONTINUAR`.
- Confirmaciones: el modal usa una huella procedural. `SI // EJECUTAR` y `NO // RECHAZAR` se alternan con un único switch; mantener la huella durante 0,8 s ejecuta la decisión. Una liberación temprana reinicia la lectura. `Escape` y volver ofrecen una salida accesible.
- Zoom de mapa: 280–420 ms con interpolación suave.
- Advertencia de combate: 600–900 ms antes de habilitar acciones.
- Estados de carga ofrecen progreso o actividad visible; ninguna pulsación queda sin respuesta.

## 7. Accesibilidad y rendimiento

El contraste y el tamaño tienen prioridad sobre decoración. Destellos, vibración y movimiento respetan Ajustes. La retícula y las líneas decorativas no atraviesan texto. Las imágenes verticales usan `keep_aspect_covered`; retratos e iconos usan `keep_aspect_centered`. Las texturas de atlas se recortan fuera de ejecución para evitar filtrado entre celdas.

## 8. Criterio de aceptación de integración

La interfaz se considera integrada cuando un jugador puede abrir el juego, crear o cargar una vida, llegar al Nexus HUD, consultar su equipo, abrir el mapa, viajar con una transición, entrar a campo, recibir una advertencia de combate y regresar tras el resultado sin utilizar controles de Developer Mode.

## 9. Referencias estudiadas

- *User interface design in video games*, Game Developer: clasificación de UI diegética, meta, espacial y no diegética, aplicada aquí al dispositivo Nexus.
- *Art Direction for AAA UI*, GDC/DICE LA: consistencia del lenguaje visual, jerarquía y relación entre dirección artística y componentes.
- *Interface In Game*: comparación de menús, HUD, mapas, inventarios, tiendas y pantallas de personaje ya publicadas.

Las referencias sirven para estudiar jerarquía y comportamiento. Los marcos, paleta, iconografía, composición y marca de Cyber City 2099 se mantienen propios.
