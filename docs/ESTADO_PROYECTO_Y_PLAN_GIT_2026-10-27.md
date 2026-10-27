# Cyber City 2099 — avance, pendientes y plan de Git

**Corte:** 27 de octubre de 2026  
**Proyecto:** RPG móvil vertical desarrollado en Godot 4.7.2, renderizador Compatibility.  
**Propósito de este documento:** conservar el estado comprobado, ordenar el trabajo siguiente y servir como lista concreta para publicar el proyecto en `fersare/CYBERCITY` sin perder el historial remoto ni excluir assets fuente.

## 1. Dirección del juego

Cyber City 2099 busca ser una vida de rol inmersiva en una ciudad futurista. El jugador debe poder decidir cómo vivir, investigar, viajar, explorar, combatir, comprar y relacionarse con la ciudad. Recruitment y el combate forman parte del juego, pero no deben reducirlo a un gacha ni a una secuencia de peleas y recompensas.

La calidad final depende de tres cosas conectadas: sistemas que reaccionen a las decisiones, interfaces con identidad propia y arte/motion creado para cada uso. Las imágenes de referencia orientan la composición; no cuentan como interfaz terminada. Antes de cerrar una pantalla hay que compararla con su referencia dentro del juego y revisar que el flujo funcione con mouse y toque.

## 2. Avance comprobable

El repositorio tiene documentos de estado para las siete primeras fases. Su etiqueta de “validado” describe las comprobaciones técnicas registradas, no una aprobación visual global del jugador.

| Área | Estado registrado | Alcance comprobable y reserva |
|---|---|---|
| Base y primer recorrido | Fase 1 aceptada; fases 2–6 con auditoría técnica principal completada, pendientes de aceptación del usuario según sus documentos | Protagonista/RPG base, combate, equipo, cyberware y exploración inicial. Sus informes están en `PHASE_1_STATUS.md` a `PHASE_6_STATUS.md`. |
| Mapa global y viaje | Fase 7 integrada y validada en su informe | Cuatro sectores, veinte ubicaciones, puntos de interés semánticos, grafo vial declarado en `game/content/definitions/map_routes.json`, líneas M1/Vector Transit con estaciones y enlaces explícitos, transporte y tiempo transaccionales. El documento registra 674 comprobaciones base, humo visual y UX de viaje. La revisión visual posterior del usuario sigue pendiente. |
| Operaciones | Reconstrucción v2 documentada e integrada como aplicación propia | Lista, expediente, investigación, etapas, evidencia, decisiones y enlace con la ubicación. Referencia: `design/OPERATIONS_V2.md`. Hace falta conservar esa presentación al conectar exploración y combate. |
| Internet y Ghostline | Secciones y decisiones de producto documentadas; Ghostline v5 tiene una entrega implementada registrada | Sitios con identidad diferenciada, feed, cuentas, verificación, perfil propio, publicaciones e imágenes. Referencias: `design/INTERNET_V3.md` y `design/GHOSTLINE_V5.md`. La aprobación visual final de cada página no debe darse por hecha. |
| Recruitment | Reconstrucción v3 especificada en detalle | Banner, fondo y personaje separados, Cipher visible, pool mixto, garantías, información, historial, prueba y revelaciones. Referencia: `design/RECRUITMENT_V3.md`. Requiere revisión integrada de economía, entrega de premios, animación y escala móvil antes de declararse cerrado. |
| Combate | V3 descrita como jugable e integrada, con pruebas; quedan pendientes artísticos | La interacción acordada es deslizar arriba para atacar, abajo para esquivar y mantener presionado/deslizar a la izquierda para cubrir/desviar; los demás controles se conservan. La velocidad debe sentirse responsiva sin ocultar lo que sucede. Referencia: `design/COMBAT_INTEGRATION_V3.md`. |
| Exploración por ubicación | V4 explícitamente en reconstrucción; no está terminada ni aprobada globalmente | Veinte lugares conectados mediante salidas reales, escenas interiores, comercios, hallazgos y encuentros. Retirar correr/andar/esperar como sustitutos de explorar. Referencias: `design/EXPLORATION_V4.md` y `design/EXPLORATION_COMBAT_REBUILD.md`. |

## 3. Pendientes de juego y orden de trabajo

### Prioridad inmediata: cerrar la publicación en Git

El usuario ya pidió incorporar el proyecto al repositorio. La carpeta local y la rama remota tienen historiales diferentes; primero se debe preservar e integrar el `main` de GitHub, después publicar el contenido en lotes seguros. El inventario y las reglas exactas están en la sección 5.

### Mapa y viaje

- Revisar el mapa del Nexus en su relación de aspecto real; no comprimirlo ni girarlo para hacerlo caber.
- Repasar la geometría de rutas y metro contra las cinco imágenes del mismo mapa. Los trazos deben seguir calles, puentes, túneles y estaciones; no atravesar edificios ni agua.
- Mantener la red de metro tenue y detrás de nodos y paneles.
- Retirar las alternativas genéricas “rápida, segura y discreta” que el usuario rechazó. La selección debe explicar una ruta real y sus datos.
- Presentar la duración en minutos solo cuando sea breve; convertirla a horas/días cuando corresponda.
- Terminar la secuencia de transporte con fases visuales propias, sin limitarla a un fundido o un porcentaje genérico.
- Validar cancelación, saldo insuficiente, elección/cambio de transporte, regreso y llegada sin bloqueos.

### Exploración y ubicaciones

- Completar las veinte ubicaciones con escenas, ramales, salidas ancladas a puertas o caminos visibles y puntos de interacción útiles.
- Añadir interiores específicos para las tiendas y permitir comprar desde ese lugar con saldo, stock e inventario reales.
- Hacer que los puntos de enemigo del mapa enruten hasta el encuentro y abran combate al llegar; conservar el retorno adecuado para entradas de misión y modo libre.
- Enlazar cada misión con su escena/ubicación de destino. Mirar y elegir una salida no debe otorgar progreso por sí solo.
- Conservar tiempo y guardado transaccional para acciones que sí los consumen; todo error debe poder reintentarse sin duplicar pago, recompensa o movimiento.
- Crear o resolver dos imágenes que hoy no existen, pero sí aparecen referenciadas en `game/content/definitions/exploration_v4.json` (líneas 3600 y 3769): `game/assets/exploration/v4/loc_port_repair_branch.png` y `game/assets/exploration/v4/loc_port_barrier_branch.png`.
- Revisar en dispositivo el encuadre, lectura, flechas, controles táctiles y tiempos de transición. No volver al campo antiguo como fallback silencioso.

### Combate y presentación

- Completar el arte pendiente de personajes, poses, armas principales, defensas, habilidades, impactos y escenarios; mantener los personajes mirando hacia el enemigo, no hacia el jugador.
- Ajustar respuesta y ritmo para que se lea cada decisión sin que el combate se sienta lento.
- Conectar todos los accesos de combate —misión, exploración libre y punto de enemigo del mapa— al mismo sistema de encuentro y a sus retornos correctos.
- Probar los gestos en pantalla táctil y confirmar que no interfieran con controles ni acciones existentes.

### Revisión integrada de las aplicaciones

- Revisar Nexus, perfil, Recruitment, Operaciones, Internet/Ghostline, mapa y exploración usando las referencias de `design/ui_reference/` y los manifiestos de arte correspondientes.
- Comparar pantallas en 720×1280 y 540×960; comprobar scroll, botones, textos, navegación atrás y áreas táctiles.
- Mantener superficies planas, contornos técnicos, tipografía deliberada y animación ambiental que no tape la información.
- No marcar como aprobado un apartado solo porque abre o porque existe una referencia. Debe funcionar, verse coherente y superar una revisión del usuario.

## 4. Arte y contenido que sí pertenecen al proyecto

El inventario local incluye código Godot, catálogos, escenas, recursos de juego, fondos y personajes, arte final y de referencia, documentos de diseño, herramientas y música/efectos originales. `design/` contiene material de producción y revisión; no confundir referencias con assets listos para el juego.

Se deben subir los PNG/JPG/WebP fuente que forman parte del arte del proyecto, aunque sean pesados. La búsqueda actual no encontró archivos individuales mayores de 100 MiB en el conjunto que se publicará. Las dos imágenes de exploración ausentes no se pueden subir hasta que se creen o se corrijan sus referencias.

## 5. Estado exacto de Git

### Carpeta local

- Ruta: `C:\Users\fer06\Desktop\Pagina Web\Carpeta de archivos\CyberCity`.
- Rama local: `main`, todavía sin commit propio.
- No hay remoto configurado localmente (`origin` aún no existe).
- Antes de añadir este documento: 555 archivos en el índice y 5.179 archivos fuente/artísticos sin añadir; 5.734 candidatos en total.
- Inventario de los archivos aún sin añadir: `game` 2.536 archivos / 1,73 GiB; `design` 2.466 / 1,39 GiB; `art` 143 / 0,28 GiB; `Musica` 27 / 0,04 GiB; `Efectos de sonido` 7 / 0,02 GiB.
- Los 555 ya preparados para Git incluyen principalmente 48 documentos de `docs` (44,1 MiB), 411 archivos de `game`, 45 de `design`, 17 herramientas, archivos raíz y otros materiales.
- Total aproximado de fuente y arte candidatos a publicar: 3,5 GiB. El conteo aumentará en un documento al incorporar este archivo.

### Repositorio remoto

- URL: `https://github.com/fersare/CYBERCITY`.
- Es privado; el usuario autenticado tiene permisos de escritura.
- Rama predeterminada: `main`.
- Último commit observado al preparar este documento: `cc1616dcb1c49a512bfad6e834d45fc99bf04cca` (`Add files via upload`).
- Su árbol contiene 50 archivos en la raíz y todavía no tiene directorios del proyecto. Varias rutas raíz coinciden con archivos locales; hay que comparar y conservar el historial y el contenido remoto antes de integrar.

### Qué debe entrar

1. Código, escenas, definiciones y recursos fuente de `game/`.
2. Documentación y catálogos del proyecto en la raíz y `docs/`.
3. Referencias visuales, hojas de producción, capturas de revisión que formen parte del historial del diseño y manifiestos de `design/`.
4. Arte final y material original de `art/`.
5. Herramientas de proyecto en `tools/` y archivos de limpieza documentados.
6. Música y efectos originales en `Musica/` y `Efectos de sonido/`.
7. `.gitignore`, `.gitattributes` y este documento de estado.

### Qué debe quedarse fuera

Las reglas de `.gitignore` excluyen deliberadamente:

- `.tooling/`, SDKs y runtimes descargados.
- `game/.godot/`, cachés de importación/shaders y `game/android/` generado.
- `builds/` (APK y exportaciones de escritorio/web reproducibles) y `reports/` generados.
- Datos de perfiles de prueba y cachés bajo `design/verification/`.
- Secretos y configuración local: `.env*`, `.keystore`, `.jks`, archivos de editor y registros temporales.
- `C:\Users\fer06\.codex\` (sesiones de Codex, imágenes generadas y bases de historial): está fuera del proyecto; no pertenece al repositorio del juego.

No borrar las copias locales de estas carpetas como parte de la publicación. Excluirlas de Git no significa eliminarlas del disco.

### Procedimiento de publicación seguro

1. Añadir `origin` apuntando exactamente al repositorio existente y hacer `fetch` de `main`; no reemplazar el remoto ni descartar sus 50 archivos.
2. Comparar los archivos raíz homónimos y resolver cada diferencia conservando contenido útil de ambos lados. Nunca usar `push --force`, `reset --hard` o `push --mirror`.
3. Revisar el índice y `.gitignore`; confirmar que SDK, builds, cachés, perfiles y secretos siguen fuera, y que los assets fuente siguen dentro.
4. Construir una secuencia de commits basada en el `main` remoto, en lotes: código/documentación; `game/assets` (~1,73 GiB); `design` (~1,39 GiB); `art`, música y efectos (~0,34 GiB). Ajustar lotes tras revisar el tamaño real del pack.
5. Subir cada tramo como avance normal de `main`, sin reescribir historia; verificar después de cada push el commit remoto y el árbol publicado.
6. Confirmar que el documento, los 20 sectores/escenas presentes y los catálogos aparecen en GitHub. Registrar por separado cualquier asset aún ausente.

GitHub limita un push individual a 2 GiB; por eso el primer envío del repositorio no debe ser un único pack de 3,5 GiB. Fuente: [documentación de GitHub sobre el límite de push de 2 GiB](https://docs.github.com/en/get-started/using-git/troubleshooting-the-2-gb-push-limit).

## 6. Cómo retomar este proyecto

1. Primero completar la incorporación segura a `fersare/CYBERCITY` y dejar aquí el resultado real de los pushes.
2. Después retomar Exploración V4: cerrar los dos assets ausentes, completar escenas/interiores/POI y probar el recorrido completo mapa → viaje → ubicación → interacción/encuentro.
3. Revisar visualmente el mapa y la secuencia de transporte con la dirección que el usuario ya fijó; no volver a proponer alternativas rechazadas.
4. Cerrar combate móvil y sus entradas desde misión, mapa y exploración.
5. Hacer revisión integrada de las aplicaciones una por una con sus referencias visibles.

Al actualizar este archivo, separar siempre: **hecho y comprobado**, **implementado sin aprobación visual**, **en curso** y **pendiente**. No convertir una propuesta o un PNG de referencia en un avance implementado.
