# Cyber City 2099 — Catálogo visual de Noticias

El lote actual contiene 50 banners panorámicos originales en
`game/assets/news/`. Todos usan una composición cercana a 3:1, no incluyen
texto ni logotipos y dejan una zona de contraste bajo para superponer titulares
desde el HUD.

El catálogo fuente es `game/content/definitions/news_images.json`. Cada entrada
incluye sectores y temas para que el generador de noticias pueda seleccionar
una imagen compatible con la noticia. El HUD carga solo archivos existentes,
por lo que una noticia nunca queda con un panel vacío si se incorpora una
variante futura antes de importar su asset.

La vista `CYBER://INDEX` selecciona tres imágenes distintas usando el tiempo
actual de la vida como semilla visual. Cuando el reloj del mundo cambia, el
conjunto mostrado también cambia sin añadir estado nuevo a `Life`. Los
titulares y la semántica de alerta permanecen separados de la imagen para
permitir más de 1.000 noticias reutilizando el lote.

Las imágenes se agrupan en:

- calle y vida comercial;
- corporativo y vigilancia;
- industria y trabajo;
- puerto y transporte;
- crisis urbanas;
- facciones y operaciones de seguridad.

La cobertura actual queda validada por `run_news_assets_tests.gd`, que comprueba
los 50 archivos, sus importaciones, sus identificadores únicos y la relación
panorámica para tarjetas de Noticias.
