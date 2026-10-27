# Cyber City 2099 — Dirección artística y puerta de aprobación

Fecha: 2026-09-05. Estado: dirección base propuesta por el usuario — novela gráfica tecnológica con estética anime cyberpunk; ejecución visual y recursos finales pendientes de revisión.

Referencia: identidad, facciones, mundo vertical, mapas y Game Sense del [Master Design](Cyber_City_2099_Master_Design.md). Este documento protege la calidad visual y el carácter original del proyecto. No convierte la maqueta técnica actual en referencia estética.

## 1. Regla de producción

La pantalla actual de polígonos, rectángulos y colores básicos es `PLACEHOLDER`. Su composición prueba motor, portrait e input. Sus formas, paleta, tipografía, HUD, proporciones y decoración no pasan automáticamente a producción.

Un recurso solo entra al juego final si figura como `APPROVED` en el manifiesto visual después de revisión. “Ya funciona”, “se ve suficientemente bien” o “lleva tiempo integrado” no constituyen aprobación artística.

Estados obligatorios:

| Estado | Uso permitido |
| --- | --- |
| PLACEHOLDER | Prueba de lógica; debe llevar marca visible en builds internas |
| EXPLORATION | Boceto/moodboard; no se integra como contenido final |
| CANDIDATE | Propuesta comparable y evaluable |
| APPROVED | Dirección o recurso aprobado para producción |
| FINAL | Entregado, optimizado, licenciado y validado en dispositivo |

Mover entre estados requiere registro. Ninguna imagen generada, comprada o creada por Codex recibe `APPROVED` automáticamente.

### 1.1 Herramientas asignadas

**PixelLab** es la herramienta asignada para producir iconos, enemigos, sprites, animaciones y demás recursos modulares destinados al runtime. Esto incluye armas, objetos, cyberware, props y efectos cuando se construyan como assets de juego.

**ImageGen** queda asignado en este proyecto a personajes, mapa, eventos, NPC, exploración de dirección, mood frames, key art, escenarios, fondos ilustrados y escenas narrativas. Un concepto de ImageGen no sustituye el asset correspondiente de PixelLab cuando este deba ser un enemigo, icono, sprite o recurso modular de combate.

Cada entrada del manifiesto debe indicar la herramienta de origen. Cambiar la asignación de una familia visual requiere una decisión registrada; no se cambia por conveniencia durante la producción.

## 2. Norte creativo propuesto

Propuesta para validar, no canon final:

> Una megaciudad bella, opresiva y habitada, donde la tecnología premium es limpia y silenciosa, mientras la calle la repara, modifica y vuelve personal.

La imagen debe comunicar desigualdad mediante materiales, espacio, mantenimiento, densidad y comportamiento, no únicamente mediante neón. Cyber City debe sentirse original y funcional: infraestructura, vivienda, comercio, publicidad, vigilancia y rutas humanas comparten el encuadre.

Pilares propuestos:

1. **Verticalidad con propósito.** Altura, accesos y luz muestran poder social.
2. **Tecnología con procedencia.** Un objeto revela fabricante, edad, reparación y dueño.
3. **Humanidad visible.** Comida, ropa, rituales, grafiti y desgaste impiden una ciudad genérica.
4. **Claridad táctica.** Siluetas, telegraphs e interacción se leen en un teléfono.
5. **Contraste por sistema.** Cada facción y distrito tiene material, ritmo, forma y audio propios.
6. **Distorsión con significado.** Glitch aparece por red, daño o estado neural; no cubre todo como decoración.

## 3. Dirección base y variantes que deben compararse

El usuario propone una novela gráfica tecnológica con estética anime cyberpunk. Esa es la base de la siguiente exploración visual. Ya no se comparan tres familias artísticas distintas: se comparan tratamientos dentro de esa dirección. Esto no aprueba automáticamente ninguna imagen ni los placeholders actuales.

### Lenguaje visual propuesto para desarrollar

- Personajes de lenguaje anime: rostros expresivos, siluetas diferenciadas y poses claras. Las proporciones exactas se elegirán con los candidatos.
- Entintado definido y grosor de línea controlado; sombras por planos de color, como en animación cel shading.
- Fondos urbanos ilustrados con perspectiva, profundidad, infraestructura y señales de vida cotidiana.
- Cyberware integrado en anatomía, vestuario y fabricación; tecnología con identidad de facción.
- Luz de neón localizada, reflejos y contrastes diseñados, conservando lectura del personaje en móvil.
- Composición de novela gráfica en retratos y momentos narrativos; exploración y combate mantienen su presentación activa 2.5D.

### Variante A — Entintado de alto contraste

Contornos más marcados, sombras amplias y acentos de color selectivos. Evaluar fuerza de silueta y claridad de detalles en pantalla pequeña.

### Variante B — Anime cinematográfico

Línea más fina, sombras cel shading y luz ambiental atmosférica sobre fondos urbanos detallados. Evaluar coherencia entre personajes animables y escenario.

### Variante C — Gráfica urbana texturizada

Misma base anime, con tramas y textura de impresión controladas, superficies reparadas y señalética expresiva. Evaluar que el detalle no ensucie rostros ni telegraphs.

Estas variantes son propuestas de ejecución. Las tres usan el mismo encuadre vertical, personaje y objetivo interactivo. Se comparan por identidad, legibilidad, coste de producción, animación, memoria y capacidad de ampliar contenido. El usuario revisa los candidatos antes del vertical slice artístico.

## 4. Composición portrait

El escenario se diseña para 9:16 y se adapta a pantallas más altas mediante extensión segura, nunca recortando información esencial.

Zonas conceptuales:

- Superior: profundidad, skyline, amenazas lejanas y contexto.
- Centro: plano de acción, personajes, objetivos y telegraphs.
- Inferior: acciones táctiles y estado inmediato, respetando safe area.
- Bordes: foreground y oclusión atmosférica sin cubrir controles.

La zona jugable conserva contraste detrás de actores. Carteles, lluvia, partículas y reflejos no atraviesan continuamente siluetas o indicadores. El mapa global es una pieza visual navegable; sus nodos internos no aparecen como una cuadrícula abstracta.

## 5. Pipeline 2.5D propuesto

Cada localización candidata separa al menos:

```text
sky/far atmosphere
far architecture
mid architecture
gameplay plane
interactive props
foreground occlusion
lighting/emissive masks
weather/VFX masks
collision/navigation metadata
```

Parallax usa amplitudes pequeñas y previsibles para evitar mareo. Foreground nunca bloquea prolongadamente al personaje ni telegraphs. Capas decorativas pueden reducirse por perfil gráfico.

La resolución fuente se decidirá tras una prueba de memoria. No fijar “4K por capa” por costumbre. Recortar transparencias, agrupar atlases con criterio y medir overdraw. Conservar archivos fuente editables fuera del runtime según la política de repositorio que se defina.

## 6. Personajes y sprites

El protagonista recibe el mismo nivel de detalle, expresividad y personalización visual que los personajes de Recruitment.

Propuesta de pipeline a validar:

- Diseño frontal, posterior, perfil y expresiones antes de animar.
- Silueta legible al tamaño real de combate.
- Separación modular de cuerpo, ropa, equipo y cyberware solo donde aporte personalización.
- Rig 2D o híbrido con poses dibujadas clave para evitar movimiento de marioneta.
- Animaciones de combate centradas en anticipación, contacto y recuperación.
- Versiones de rendimiento solo después de aprobar el personaje objetivo.

La rareza de Recruitment puede mejorar detalle, animación y complejidad, pero no degrada deliberadamente a personajes 3★ ni al protagonista. Skins no conceden stats.

## 7. Lenguaje visual del mundo

La paleta global exacta está pendiente. El negro puro se reserva para contraste; la ciudad conserva información en sombras. Neón es fuente localizada, no filtro global.

Direcciones existentes que deben desarrollarse sin limitarse a un color:

| Grupo | Material y forma propuestos | Movimiento/luz |
| --- | --- | --- |
| FRSARE | clínica, metal preciso, unión orgánico-mecánica | pulsos medidos, rojo profundo localizado |
| VANTA | superficies continuas, redes y vacíos controlados | información silenciosa, azul/violeta estructural |
| AEGIS | módulos, protección y fabricación militar | señales funcionales, advertencia naranja |
| NEXORA | concreto, infraestructura y escala industrial | ciclos mecánicos, amarillo de seguridad |
| VITARA | vidrio, tejido y biotecnología limpia | luz difusa, verde clínico con variación orgánica |
| MIRAGE | capas mediáticas, lujo y atención dirigida | magenta/cyan/dorado solo donde controla percepción |
| Calle/Undercity | reparación, reutilización y mezcla cultural | fuentes irregulares, señalética humana |

Cada facción necesita además arquitectura, tipografía interna, vestuario, sonido y patrón de interfaz. Evitar que la identidad dependa solo de teñir el mismo asset.

## 8. HUD y tipografía

El HUD final debe sentirse propio del mundo sin sacrificar comprensión. Propuesta:

- Jerarquía clara: amenaza/defensa primero, recursos después, ambientación al final.
- Controles principales alcanzables con una mano y tamaño físico validado.
- Tipografía de lectura para cuerpo y una tipografía de display original/licenciada para identidad.
- Glitch no distorsiona números críticos salvo que exista copia accesible estable.
- Color nunca es la única señal de ataque, rareza o estado.
- Feedback responde al evento confirmado, no anticipa falsamente daño/recompensa.

La UI técnica actual no es wireframe del HUD final. El primer candidato de HUD se diseña sobre un mood frame aprobado.

## 9. Game Sense visual

Impacto combina pose, timing, audio, haptic, VFX y cámara dentro de un presupuesto sensorial. Perfect Dodge/Parry debe reconocerse sin texto, pero todas sus capas pueden reducirse.

Efectos neurales se distinguen de errores reales de interfaz. Deben tener inicio/fin legibles, cooldown y ajustes Reduced/Off cuando corresponda. Evitar flashes repetidos, vibración continua y texto ilegible.

## 10. Originalidad y procedencia

El arte puede estudiar convenciones del cyberpunk, fotografía urbana, moda, infraestructura y diseño industrial. No copia logos, personajes, interfaces, armas, encuadres distintivos ni terminología propietaria de otras franquicias.

Cada asset registra:

- `asset_id`, estado y responsable;
- fuente/archivo editable;
- licencia o procedencia;
- prompts/referencias cuando aplique;
- dimensiones, pivote, capas y atlas;
- versión aprobada y fecha;
- restricciones de modificación/uso.

Un moodboard no se distribuye como asset. Material de referencia se mantiene separado del contenido publicable.

## 11. Puertas de aprobación

### Gate A — Dirección

Tres mood frames comparables dentro de la dirección novela gráfica tecnológica + anime cyberpunk. Salida: un tratamiento visual elegido o iteración; ninguna variante gana por defecto. La propuesta verbal fija la base, pero la aprobación de su ejecución requiere ver los candidatos.

### Gate B — Localización objetivo

Un escenario vertical completo con capas, luz y objetivo interactivo. Se inspecciona a tamaño real de teléfono y en distintos ratios.

### Gate C — Personaje objetivo

Protagonista y un enemigo con turnaround, expresiones, silueta, equipo y poses de combate. Se aprueba antes del roster.

### Gate D — Movimiento

Ataque, dodge, block, parry, hit reaction y desplazamiento sobre el escenario aprobado. Se revisan claridad y sensación.

### Gate E — HUD

HUD candidate sobre combate real, con safe areas, escalas de texto y accesibilidad. Sustituye la UI técnica solo tras aprobación.

### Gate F — Rendimiento

Vertical slice en teléfono de referencia: memoria, FPS, carga, temperatura y legibilidad. Solo entonces los recursos pasan a FINAL.

## 12. Definition of Done visual

Un recurso final:

- coincide con la dirección aprobada;
- conserva lectura en pantalla física;
- tiene fuente y licencia registradas;
- usa capas/pivotes/nombres correctos;
- cumple presupuestos medidos;
- funciona con accesibilidad y perfiles gráficos;
- no contiene elementos de referencia copiados;
- recibió aprobación explícita en el manifiesto;
- sustituyó el placeholder sin romper gameplay.

## 13. Próximo entregable artístico

Preparar un brief único para los tres mood frames del Gate A: calle nocturna en Mid/Low City, protagonista visible, clínica corporativa al fondo, nodo interactivo y presencia de seguridad. El contenido debe ser idéntico entre opciones para comparar estilo, no composición narrativa distinta.

Hasta completar Gate A, continuar usando placeholders claramente marcados y evitar invertir en decoración técnica que vaya a descartarse.

### Estado del Gate A

Los tres candidatos iniciales están generados y registrados en `art/exploration/gate_a/GATE_A_MANIFEST.md`. Continúan en estado `CANDIDATE` hasta que el usuario elija un tratamiento o solicite una iteración.
