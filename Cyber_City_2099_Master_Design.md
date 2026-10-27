# CYBER CITY 2099
## Documento Maestro de Diseño, Sistemas, Arquitectura y Plan de Producción

**Estado:** Preproducción / diseño macro consolidado  
**Formato del documento:** Especificación maestra para desarrollo asistido con Codex  
**Plataforma objetivo principal:** Dispositivos móviles  
**Orientación:** Vertical / portrait  
**Presentación:** 2.5D falso con fondos ilustrados por capas, sprites y elementos interactivos  
**Modelo de mundo:** RPG sistémico de vida abierta, sin campaña principal obligatoria  
**Tiempo del mundo:** Avanza por acciones, no por tiempo real  
**Modelo de desarrollo:** Fases acumulativas sobre un único proyecto hasta v1.0  
**Nombre de trabajo:** *Cyber City 2099*  

---

# 0. Propósito del documento

Este documento consolida todas las decisiones de diseño acordadas para **Cyber City 2099** y debe funcionar como la fuente principal de verdad del proyecto.

Su propósito es evitar tres problemas:

1. Que Codex implemente sistemas contradictorios.
2. Que decisiones provisionales se conviertan accidentalmente en reglas permanentes.
3. Que, conforme aumente el tamaño del proyecto, se pierdan ideas, reglas, relaciones o dependencias entre sistemas.

La regla general es:

> **Código, datos, contenido, presentación y estado de cuenta deben mantenerse desacoplados siempre que sea posible.**

Cuando una decisión de este documento está marcada como **CANÓNICA**, no debe cambiarse sin una decisión explícita posterior.  
Cuando aparece como **PROVISIONAL**, se considera dirección de diseño y debe validarse mediante pruebas, simulaciones o balance.  
Cuando aparece como **PENDIENTE**, Codex no debe inventar silenciosamente una respuesta definitiva: debe dejar la arquitectura preparada para resolverla después.

---

# 1. Visión del producto

## 1.1 Fantasía central

**Cyber City 2099** no cuenta una historia lineal predefinida. El juego entrega al jugador un personaje, una ciudad, sistemas interconectados y libertad suficiente para que la historia emerja de sus decisiones.

La fantasía principal es:

> Entrar a Cyber City como alguien sin importancia y decidir qué tipo de vida construir hasta convertirse en una leyenda, retirarse, huir, unirse a una organización, encontrar una relación, colapsar, morir o simplemente seguir viviendo indefinidamente.

El jugador no recibe una misión central del tipo:

> “Derrota al villano principal y salva la ciudad.”

En su lugar existen:

- Storylines independientes.
- Misiones de facción.
- Contratos dinámicos.
- Character Episodes.
- Eventos urbanos.
- Crisis sistémicas.
- Conflictos corporativos.
- Rumores.
- Secretos.
- Objetivos personales.
- Progresión económica.
- Relaciones.
- Exploración.
- Endgame.
- Finales voluntarios y contextuales.

La run no tiene una duración máxima.

---

## 1.2 Principios de diseño

### CANÓNICO — Libertad antes que linealidad

La historia pertenece al jugador. El juego debe proporcionar oportunidades, consecuencias y contexto, no una ruta obligatoria.

### CANÓNICO — El mundo no existe únicamente para el jugador

Facciones, distritos, economía y conflictos evolucionan por medio del **World Director**. Algunos acontecimientos ocurrirán aunque el jugador no participe.

### CANÓNICO — Los sistemas deben crear historias

Una misión procedimental no debe ser únicamente “matar X enemigos”. Debe poder nacer de necesidades reales de facciones, crisis, escasez, represalias o relaciones.

### CANÓNICO — El poder no debe depender únicamente del nivel

La progresión combina:

- Nivel.
- Atributos.
- Habilidades.
- Armas.
- Mods.
- Cyberware.
- Crew.
- Información.
- Reputación.
- Acceso.
- Propiedades.
- Economía.
- Street Status.
- Legend Score.
- Conocimiento del mundo.

### CANÓNICO — El mundo no escala completamente con el jugador

Un criminal callejero básico no se transforma mágicamente en un enemigo de nivel 60. El jugador debe poder sentir que superó peligros antiguos.

La dificultad superior aparece mediante:

- Unidades más avanzadas.
- Mejores composiciones enemigas.
- Cyberware.
- Contramedidas.
- Netrunners.
- Drones.
- IA más agresiva.
- Black Ops.
- CERO.
- Tecnología experimental.
- World Threat.
- New Game+.

### CANÓNICO — Mobile first sin convertirlo en un juego casual superficial

El juego se diseña desde el principio alrededor de:

- Pantalla vertical.
- Inputs táctiles.
- Sesiones cortas o largas.
- Guardado frecuente.
- UI legible.
- Rendimiento móvil.
- Batería.
- Haptics.
- Contenido divisible.

El jugador debe poder jugar 5 minutos o 2 horas sin que ninguna de las dos opciones se sienta incorrecta.

---

# 2. Identidad del universo

## 2.1 Propiedad intelectual

**Cyber City 2099 es un universo original.**

Puede inspirarse en convenciones generales del género cyberpunk:

- Megacorporaciones.
- Implantes.
- Pobreza tecnológica.
- Ciudades verticales.
- Mercenarios.
- Hackeo.
- Militarización privada.
- Automatización.
- Crisis de identidad.
- Desigualdad.
- Capitalismo corporativo extremo.
- Vigilancia.
- Medicina de aumento humano.

No deben copiarse:

- nombres;
- personajes;
- corporaciones;
- logos;
- facciones;
- localizaciones;
- terminología propietaria;
- diseños específicos;
- interfaces;
- tramas;
- iconografía;
- armas reconocibles;

de otras franquicias.

El objetivo es que *Cyber City 2099* pueda publicarse comercialmente como IP propia.

---

# 3. Lore macro

## 3.1 Cronología base

### 2040–2059 — Dependencia tecnológica acelerada

La economía mundial aumenta su dependencia de grandes conglomerados privados.

Las compañías empiezan a controlar sectores antes considerados servicios públicos:

- logística;
- salud;
- infraestructura;
- seguridad;
- inteligencia artificial;
- redes de datos;
- energía;
- vivienda;
- biotecnología.

Estados Unidos continúa existiendo, pero aumenta:

- deuda;
- desigualdad regional;
- tensión laboral;
- automatización;
- dependencia corporativa.

---

### 2064 — Pacific Development Zone 7

Estados Unidos crea en la costa oeste una enorme Zona Económica Especial conocida inicialmente como:

**Pacific Development Zone 7**

El objetivo oficial es acelerar:

- reconstrucción industrial;
- inversión extranjera;
- investigación tecnológica;
- infraestructura;
- empleo.

A las compañías se les conceden:

- beneficios fiscales;
- legislación especial;
- autonomía operativa;
- terrenos;
- permisos experimentales.

Ese territorio se convertirá más adelante en Cyber City.

---

### 2068 — THE BLACKOUT

Ocurre un colapso internacional de infraestructura digital conocido posteriormente como:

# The Blackout

No se considera un apagón eléctrico convencional.

El evento afecta simultáneamente:

- infraestructura digital;
- redes financieras;
- comunicaciones;
- logística automatizada;
- sistemas autónomos;
- satélites;
- identidad digital;
- transporte;
- implantes conectados;
- servicios urbanos.

Consecuencias:

- sistemas financieros pierden datos;
- transporte automatizado falla;
- regiones quedan incomunicadas;
- cadenas logísticas se rompen;
- miles de sistemas conectados dejan de funcionar;
- ciertos implantes producen fallos;
- economías nacionales entran en crisis.

El origen real de The Blackout permanece sin resolver públicamente en 2099.

Posibles actores interesados en su verdad:

- VANTA.
- Blue Static.
- Glasshouse.
- Gobierno federal.
- FRSARE.
- Investigadores independientes.

**CANÓNICO:** The Blackout debe permanecer como uno de los grandes misterios del universo y puede alimentar múltiples Storylines sin convertirse obligatoriamente en “la campaña principal”.

---

### 2069–2078 — Fragmentación

Estados Unidos sobrevive como país, pero pierde capacidad efectiva de control sobre algunas regiones.

Aparecen:

- zonas corporativas;
- regiones altamente autónomas;
- territorios con infraestructura colapsada;
- ciudades con acuerdos especiales;
- regiones prácticamente abandonadas.

Cyber City se recupera con mayor rapidez que muchas otras regiones debido a infraestructura experimental parcialmente aislada y grandes inversiones privadas.

La población de la región crece enormemente.

---

### 2079 — THE PURCHASE

Ante problemas económicos y necesidades de reconstrucción, el gobierno acepta un acuerdo con un consorcio de grandes corporaciones.

Las compañías financian:

- infraestructura;
- reconstrucción;
- logística;
- seguridad;
- servicios.

A cambio obtienen:

- autonomía jurídica;
- derechos operativos;
- concesiones territoriales;
- control económico;
- influencia política.

Cyber City nace oficialmente como una megaciudad con un grado extraordinario de autonomía.

---

### 2099 — Presente del juego

Cyber City es una de las ciudades más poderosas de la costa oeste.

Estados Unidos sigue existiendo, pero Cyber City actúa en muchos sentidos como una ciudad-estado corporativa.

La autoridad está repartida entre:

- Metropolitan Council.
- Megacorporaciones.
- CCPD.
- CERO.
- seguridad privada.
- facciones criminales.
- movimientos sociales.
- sindicatos.
- mercados clandestinos.
- comunidades autónomas.

La ciudad puede considerarse una máquina enorme que funciona porque múltiples poderes dependen unos de otros.

---

## 3.2 Población

**PROVISIONAL:** área metropolitana estimada en 25–35 millones de habitantes.

La cifra definitiva dependerá del diseño físico de la ciudad.

---

## 3.3 Estructura vertical

Conceptualmente Cyber City puede dividirse socialmente en capas:

### Sky Districts
- torres corporativas;
- residencias de lujo;
- transporte privado;
- seguridad extrema;
- hospitales premium.

### Mid City
- comercio;
- oficinas;
- entretenimiento;
- vivienda de clases medias;
- servicios.

### Low City
- infraestructura antigua;
- industria;
- vivienda densa;
- mercados;
- pobreza;
- crimen.

### Undercity
- túneles;
- instalaciones abandonadas;
- redes antiguas;
- clínicas clandestinas;
- mercados ilegales;
- servidores ocultos.

La implementación física exacta queda para diseño con Codex y arte.

---

# 4. Megacorporaciones

Cyber City se estructura alrededor de seis grandes potencias corporativas.

Ninguna debe ser completamente “buena” o “mala”.

Cada una proporciona servicios reales y posee prácticas cuestionables.

---

## 4.1 FRSARE Industries

### Especialidad
- integración humano-máquina;
- neurotecnología;
- cyberware;
- prótesis avanzadas;
- aceleradores de reflejos;
- interfaces cerebrales;
- almacenamiento de memoria;
- estabilización neural;
- investigación de identidad.

### Filosofía pública

> “The body is temporary. Potential is not.”

### Posición
FRSARE es una de las empresas tecnológicamente más avanzadas de Cyber City.

### Relación con NIDS
FRSARE afirma públicamente que el NIDS está asociado principalmente con:

- abuso de cyberware;
- instalaciones ilegales;
- incompatibilidades;
- modificaciones defectuosas.

Existen rumores de que la compañía descubrió hace décadas que incluso implantes correctamente instalados pueden generar degradación acumulativa y ocultó parte de esa información.

### Estética conceptual
- negro;
- blanco clínico;
- metal;
- rojo profundo;
- interfaces precisas;
- tecnología limpia.

### Posibles subsidiarias
Nombres provisionales:

- Synaptic Labs.
- Redline Cybernetics.
- SomaCare.
- FRSARE Defense Technologies.
- Continuum Research.

No todas necesitan utilizar “FRSARE” públicamente.

### Gameplay
FRSARE puede proporcionar:
- cyberware premium;
- tratamientos;
- contratos corporativos;
- investigación;
- tecnología experimental;
- enemigos altamente modificados.

---

## 4.2 VANTA Networks

### Especialidad
- infraestructura digital;
- comunicaciones;
- centros de datos;
- IA;
- identidad digital;
- ciberseguridad;
- vigilancia;
- bases de datos.

VANTA no controla toda la red, pero una cantidad enorme de tráfico pasa por sistemas o infraestructura relacionados con ella.

### Poder principal
Información.

Puede afectar a una persona mediante:
- bloqueo de identidad;
- congelación de cuentas;
- filtración de datos;
- eliminación de permisos;
- vigilancia;
- manipulación de registros.

### Misterio
VANTA podría conservar fragmentos de datos recuperados de The Blackout.

### Estética conceptual
- azul oscuro;
- violeta;
- minimalismo;
- servidores masivos;
- interfaces limpias.

---

## 4.3 AEGIS Defense Group

### Especialidad
- armamento;
- seguridad;
- vehículos militares;
- drones;
- exoesqueletos;
- munición inteligente;
- cyberware de combate;
- automatización bélica.

### Filosofía
Reducir la dependencia humana de la guerra mediante sistemas automatizados.

### Contradicción
Los humanos continúan siendo más impredecibles que muchos sistemas autónomos, por lo que AEGIS mantiene unidades aumentadas.

### Estética
- industrial;
- gris;
- verde militar;
- naranja de advertencia.

---

## 4.4 NEXORA

### Especialidad
- energía;
- agua;
- residuos;
- construcción;
- carreteras;
- transporte;
- metro;
- infraestructura urbana;
- mantenimiento.

NEXORA puede parecer menos peligrosa que las demás, pero controla elementos sin los cuales la ciudad no funciona.

Si NEXORA deja de mantener un distrito, las consecuencias pueden ser enormes.

### Estética
- amarillo industrial;
- negro;
- concreto;
- maquinaria masiva.

---

## 4.5 VITARA Biolabs

### Especialidad
- medicina;
- órganos sintéticos;
- regeneración;
- genética;
- farmacéutica;
- metabolismo;
- longevidad;
- modificación biológica.

### Diferencia con FRSARE
FRSARE busca optimizar la integración cerebro-máquina.

VITARA trabaja principalmente sobre el cuerpo biológico.

### Zona gris
Necesita enormes cantidades de datos, tejidos y material genético. Pueden existir vínculos indirectos con redes clandestinas.

### Estética
- blanco;
- verde claro;
- vidrio;
- laboratorios extremadamente limpios.

---

## 4.6 MIRAGE Global

### Especialidad
- entretenimiento;
- noticias;
- publicidad;
- realidad aumentada;
- redes sociales;
- actores virtuales;
- deportes;
- música;
- streaming;
- análisis de atención.

### Poder
Control de percepción pública.

Mirage puede influir en:
- qué noticias se ven;
- quién se vuelve famoso;
- qué narrativa domina;
- cómo se interpreta una crisis.

### Tecnología
Producción audiovisual extremadamente convincente y sistemas capaces de alterar percepción pública a gran escala.

### Estética
- magenta;
- cyan;
- dorado;
- hiperpublicidad.

---

# 5. Relaciones corporativas iniciales

Estas relaciones son base, pero el World Director puede modificarlas dentro de límites.

### FRSARE ↔ VITARA
Competencia tecnológica e ideológica.

### FRSARE ↔ VANTA
Alianza funcional e incómoda.

### FRSARE ↔ AEGIS
Cooperación militar y pruebas de tecnología.

### NEXORA ↔ todas
Neutralidad pragmática; todas dependen de infraestructura.

### MIRAGE ↔ VANTA
Dependencia mutua y conflicto por control de datos.

---

# 6. Gobierno y seguridad

## 6.1 Metropolitan Council

Gobierno oficial de Cyber City.

**PROVISIONAL:** 11 miembros.

Seis asientos están fuertemente vinculados a intereses corporativos.

Los demás representan:
- administración;
- distritos;
- trabajadores;
- comercio independiente;
- sistema judicial.

Oficialmente las empresas no gobiernan Cyber City.

En la práctica, casi ninguna decisión importante puede ignorarlas.

---

## 6.2 CCPD

**Cyber City Police Department**

Policía urbana convencional.

Características:
- presencia desigual;
- saturación;
- corrupción variable;
- capacidad dependiente del distrito;
- inferior tecnológicamente a ciertas fuerzas privadas.

---

## 6.3 Corporate Security

Cada megacorporación posee fuerzas de seguridad propias.

Dentro de instalaciones privadas, pueden tener autoridad práctica superior a CCPD.

---

## 6.4 CERO

**Cybernetic Emergency Response Office**

Unidad especializada en:

- amenazas cybernéticas extremas;
- individuos con NIDS grave y comportamiento peligroso;
- terrorismo tecnológico;
- armamento experimental;
- criminales de amenaza extrema;
- cyberware militar descontrolado.

CERO debe convertirse en uno de los niveles superiores del sistema de respuesta.

### Game Sense
CERO necesita una firma sensorial reconocible:
- alerta única;
- haptic específico;
- pérdida/interferencia de señal;
- audio distintivo;
- HUD de emergencia.

---

# 7. Organizaciones clandestinas principales

## 7.1 Red Veil

### Especialidad
Mercado clandestino de cyberware.

Opera:
- contrabando;
- cirugías;
- tecnología robada;
- implantes militares;
- eliminación de seriales;
- software ilegal;
- rutas clandestinas.

### Gameplay
Ideal para:
- builds con cyberware;
- black market;
- modificaciones riesgosas;
- acceso a implantes ilegales.

### Estética
- rojo oscuro;
- negro;
- máscaras parciales;
- cyberware visible.

---

## 7.2 Null Saints

Movimiento originalmente filosófico que cree que:

> la identidad humana no depende del cuerpo biológico.

No todos son violentos.

Incluye:
- científicos;
- ingenieros;
- filósofos;
- fanáticos;
- mercenarios.

Su rama radical busca trascender completamente el cuerpo.

### Relación con NIDS
Consideran que el problema no es el cyberware, sino las limitaciones del cerebro biológico.

---

## 7.3 Deadline

Red internacional/local de mercenarios.

Funciona como mercado de contratos.

Posibles rangos:

- Unknown.
- Operator.
- Contractor.
- Specialist.
- Elite.
- Black Tier.
- Legend.

Deadline puede ser una fuente principal de contratos dinámicos.

---

## 7.4 Iron Serpents

Organización nacida de trabajadores logísticos y conductores afectados por automatización.

Controla:
- rutas;
- carreteras;
- túneles;
- transporte clandestino;
- vehículos modificados;
- contrabando;
- carreras.

No debe ser simplemente una copia de “nómadas”.

---

## 7.5 Glasshouse

Red criminal de información.

Especialidades:
- secretos;
- chantaje;
- identidades;
- espionaje;
- periodismo corrupto;
- filtraciones;
- borrado de historial;
- venta de inteligencia.

Principal rival natural: VANTA.

---

## 7.6 Ash Children

Comunidad surgida en zonas abandonadas por infraestructura y gobierno.

Comenzó como estructura de supervivencia:

- energía improvisada;
- defensa;
- clínicas;
- mercados;
- redes locales.

Con el tiempo algunas células desarrollaron:
- extorsión;
- tráfico;
- armas;
- violencia.

Dependiendo del distrito pueden ser vistos como criminales o protectores comunitarios.

---

## 7.7 Pale Hand

Organización enfocada en:
- órganos;
- tejidos;
- cyberware recuperado;
- cadáveres;
- material genético.

Su práctica más extrema es el **Harvesting**:

Atacar personas por el valor de sus implantes.

Posibles conexiones con clínicas corruptas o intermediarios relacionados con VITARA.

---

## 7.8 Blue Static

Colectivo digital descentralizado.

No está claro si es:
- una organización;
- múltiples células;
- una identidad compartida;
- una IA;
- una combinación de todo lo anterior.

Relacionado con:
- filtraciones;
- ataques a infraestructura;
- sabotaje;
- datos de The Blackout.

---

# 8. Movimientos sociales

## 8.1 Human First

Movimiento que busca límites estrictos a la modificación humana.

Incluye:
- moderados;
- políticos;
- religiosos;
- extremistas.

No debe representarse como un bloque homogéneo.

---

## 8.2 Open Body

Defiende la libertad total de modificación corporal.

Postura:

> regular cyberware equivale a controlar el cuerpo de las personas.

Puede apoyar clínicas clandestinas.

---

## 8.3 The Unplugged

Comunidades de mínima conectividad.

Rechazan:
- vigilancia;
- perfilado;
- dependencia de redes.

Pueden utilizar tecnología, pero prefieren sistemas aislados y redes cerradas.

---

## 8.4 Workers' Union 9

Sindicato/movimiento laboral que representa trabajadores desplazados por automatización.

La mayoría opera legalmente.

Algunas células realizan:
- sabotaje;
- ocupaciones;
- ataques a infraestructura.

Puede entrar en conflicto con:
- NEXORA;
- AEGIS;
- VANTA.

---

# 9. Organizaciones menores

El mundo no debe estar compuesto únicamente por grandes facciones.

Debe soportar organizaciones semiprocedurales:

- bandas pequeñas;
- clínicas ilegales;
- crews de carreras;
- colectivos de hackers;
- cultos;
- milicias;
- redes de contrabando;
- mercenarios;
- fixers independientes.

No todas necesitan lore extenso.

---

# 10. Núcleo de una run

## 10.1 Inicio

El personaje comienza:

- Level 1.
- Street Status: Nobody.
- recursos limitados;
- pocas conexiones;
- background;
- Starting Situation.

Narrativamente puede considerarse “nivel 0 social”, pero técnicamente el nivel comienza en 1.

---

## 10.2 Loop principal

```text
CYBER CITY / ESTADO LIBRE
        ↓
Elegir objetivo
        ↓
Preparación
        ↓
Viaje
        ↓
Exploración local
        ↓
Combate / diálogo / hacking / stealth
        ↓
Objetivo
        ↓
Loot
        ↓
Extracción
        ↓
Consecuencias
        ↓
Mejora
        ↓
Nuevas oportunidades
        ↓
CYBER CITY
```

El juego debe soportar que el jugador diga:

- “Quiero ganar dinero.”
- “Quiero conseguir cyberware.”
- “Quiero subir con Red Veil.”
- “Quiero explorar.”
- “Quiero conseguir un vehículo.”
- “Quiero buscar un romance.”
- “Quiero atacar FRSARE.”
- “Quiero convertirme en leyenda.”

---

# 11. Tiempo del mundo

## 11.1 CANÓNICO — Tiempo por acciones

El reloj del mundo NO avanza automáticamente por cada minuto real.

No avanza por:
- inventario;
- ajustes;
- mapa;
- gacha;
- lectura;
- build management.

Avanza por acciones.

### Ejemplos

Viajes:
- caminar: +X minutos;
- metro: +X;
- taxi: +X;
- vehículo: +X.

Actividades:
- clínica;
- reparación;
- reunión;
- restaurante;
- misión;
- descanso.

### WAIT

Debe permitir:
- 15 min;
- 30 min;
- 1 h;
- 3 h;
- 6 h;
- hasta mañana;
- hasta noche.

### REST

Puede recuperar:
- Neural Stress;
- HP;
- estados temporales.

No debe existir una barra de sueño obligatoria extremadamente punitiva.

---

## 11.2 Contratos temporales

Si un contrato expira en “18 horas”, se refiere a **18 horas ingame**.

Cerrar el juego durante tres días reales no debe hacer desaparecer contenido.

---

# 12. Creación de personaje

## 12.1 Apariencia

Debe permitir, como mínimo:

- cara;
- cabello;
- ojos;
- cuerpo;
- tatuajes;
- cicatrices;
- cyberware visible;
- ropa inicial.

El protagonista debe recibir tanta atención visual como los personajes gacha.

---

## 12.2 Background

Los backgrounds tienen ventajas y desventajas.

Ejemplos:

### Street Kid
- Street Knowledge.
- Gang Reputation.
- mejor acceso al mercado negro.

### Corporate Family
- Negotiation.
- Corporate Knowledge.
- dinero inicial.

### Nomad / Outsider
- Driving.
- Vehicle Repair.
- menor riesgo de viaje.

### Military Childhood
- Firearms.
- Combat Awareness.
- mejor arma inicial.

### Tech Family
- Engineering.
- Cyberware Maintenance.
- crafting eficiente.

**CANÓNICO:** ningún background pagable debe ser objetivamente superior.

---

## 12.3 Backgrounds y monetización

Todos los backgrounds importantes deben poder desbloquearse jugando.

Cipher puede acelerar su desbloqueo.

No deben existir backgrounds permanentes “solo de pago” con ventaja jugable.

---

## 12.4 Starting Situation

Separada del Background.

Ejemplos:

- Disowned.
- Gang Member.
- Arriving in Cyber City.
- Debtor.
- Corporate Fugitive.
- Ex-Cop.
- Military Deserter.
- Failed Celebrity.
- Underground Netrunner.

La combinación Background + Starting Situation crea variedad inicial.

---

# 13. Atributos y progresión

## 13.1 Level

**PROVISIONAL:** máximo 60.

El nivel representa capacidad/experiencia, no fama.

---

## 13.2 Puntos por nivel

**PROVISIONAL:**

- +2 Attribute Points.
- +1 Skill Point.

Debe balancearse mediante simulación.

---

## 13.3 Atributos

### Strength
Afecta:
- melee;
- armas pesadas;
- carga;
- acciones físicas;
- guard break.

### Agility
Afecta:
- dodge;
- parry;
- movilidad;
- sigilo;
- armas rápidas;
- reacción.

### Endurance
Afecta:
- HP;
- stamina;
- heridas;
- sangrado;
- supervivencia.

### Technique
Afecta:
- crafting;
- drones;
- reparación;
- armas tecnológicas;
- cyberware.

### Intelligence
Afecta:
- hacking;
- RAM;
- quickhacks;
- análisis;
- detección digital.

### Neural Integrity
Afecta:
- Neural Capacity;
- resistencia a NIDS;
- hack resistance;
- recuperación neural;
- uso de cyberware extremo.

---

## 13.4 Costes de atributos

**PROVISIONAL:**

- 1–10: 1 punto.
- 11–15: 2 puntos.
- 16–20: 3 puntos.

El objetivo es evitar maximizar todo.

---

## 13.5 Estadísticas derivadas

No se suben directamente:

- HP.
- Stamina.
- Armor.
- Critical Chance.
- Critical Damage.
- Attack Speed.
- Carry Capacity.
- RAM.
- Hack Power.
- Hack Resistance.
- Neural Capacity.
- Neural Recovery.
- Detection.
- Stealth.
- Movement.
- Parry Window.
- Dodge Cost.

---

# 14. Árboles de habilidades

Seis árboles principales, uno por atributo.

Cada uno con tres ramas.

## Strength
- Heavy Weapons.
- Melee.
- Physical Dominance.

## Agility
- Reflex.
- Blades.
- Stealth.

## Endurance
- Survival.
- Armor.
- Stamina.

## Technique
- Engineering.
- Drones.
- Weapon Modification.

## Intelligence
- Netrunning.
- Quickhacking.
- Information.

## Neural Integrity
- Stability.
- Overclock.
- Cyberware Synchronization.

Las habilidades importantes deben modificar gameplay, no ser únicamente +2%.

Cada rama debe tener Capstones.

---

# 15. Street Status

Separado del nivel.

Rangos:

- Nobody.
- Rookie.
- Runner.
- Operator.
- Known.
- Elite.
- Icon.
- Legend.

Street Status desbloquea:
- fixers;
- tiendas;
- contratos;
- acceso;
- contactos;
- cyberware;
- opciones sociales.

No debe ser un multiplicador directo de daño.

---

# 16. Legend Score

Representa impacto de esa vida.

Puede considerar:

- contratos importantes;
- influencia de facción;
- impacto corporativo;
- riqueza;
- descubrimientos;
- eventos mundiales;
- logros de combate;
- crisis resueltas.

**PROVISIONAL:** Legend Ending disponible alrededor de 10,000 Legend Score, Street Status Icon+ y un Major World Achievement.

---

# 17. Reputación, Trust y Heat

Cada facción puede tener:

## Reputation
Qué tanto te conocen/valoran.

## Trust
Cuánto confían en ti.

## Heat
Qué tan activamente desean localizarte o castigarte.

Ejemplo:

```text
FRSARE
Reputation: 72
Trust: 18
Heat: 84
```

Significa:
- eres muy conocido;
- poco confiable;
- te están buscando.

---

# 18. Sistema neural

Este es uno de los pilares distintivos.

## 18.1 Neural Integrity
Atributo.

## 18.2 Neural Capacity
Cantidad de cyberware tolerable de forma relativamente segura.

## 18.3 Neural Load
Carga total generada por cyberware instalado.

## 18.4 Neural Stress
Sobrecarga temporal causada por:
- combate;
- hacks;
- Overclock;
- cyberware;
- daño neural.

Disminuye con descanso.

## 18.5 Neural Degradation
Daño acumulado a largo plazo.

No desaparece simplemente al quitar un implante.

---

# 19. NIDS / Hollowing

Nombre médico:

**Neural Identity Degradation Syndrome (NIDS)**

Nombre callejero:

**Hollowing**

Debe afectar:
- percepción;
- memoria;
- identidad;
- sincronización;
- control motor;
- HUD;
- cyberware.

No representa “locura genérica”.

No todos los afectados son violentos.

---

## 19.1 Estados

### 0–19% — Stable
Sin efectos significativos.

### 20–39% — Strained
- microglitches;
- interferencia leve.

### 40–59% — Unstable
- sonidos falsos;
- HUD inestable;
- mayor vulnerabilidad.

### 60–79% — Fractured
- errores de identificación;
- señales falsas;
- motor desync;
- activaciones involuntarias.

### 80–94% — Dissociative
- percepción severamente alterada;
- Memory Fragmentation;
- False Threat Detection;
- Cyberware Feedback.

### 95–100% — Identity Collapse
Activa Critical Neural Event.

Puede generar:
- hospitalización;
- CERO;
- daños permanentes;
- storyline;
- final.

---

## 19.2 Zonas de Neural Load

**PROVISIONAL:**

- 0–80% Capacity: Green.
- 81–100%: Yellow.
- 101–120%: Orange.
- 121–150%: Red.
- 150%+: Black.

No existe un bloqueo absoluto que impida superar la capacidad.

---

## 19.3 Overclock

Permite forzar cyberware temporalmente.

Beneficios:
- mayor potencia;
- cooldown;
- RAM;
- velocidad.

Costes:
- Neural Stress;
- degradación;
- feedback;
- riesgo.

---

## 19.4 Cyberware seguro y Unrestricted

Algunos implantes pueden tener:

- Safe Mode.
- Unrestricted Mode.

Ejemplo:
más potencia a cambio de mayor Stress/Load.

---

## 19.5 Compatibilidad

Cyberware puede tener compatibilidad por:

- fabricante;
- tecnología;
- sistema neural;
- mods.

Combinar piezas incompatibles puede aumentar:
- Load;
- Stress;
- glitches.

---

## 19.6 Tratamientos

- Rest → Stress.
- Medicación.
- Neural Therapy.
- Deep Reset.
- Cyberware Removal.
- tratamientos FRSARE.
- Red Veil experimental.

La reducción de Degradation debe ser costosa o limitada.

---

## 19.7 Builds Hollow

Debe ser viable construir una build que use deliberadamente:
- alto Load;
- alto Stress;
- alta Degradation;
- Overclock extremo.

Debe ser poderosa, pero peligrosa.

---

# 20. Cyberware

Slots conceptuales:

- Neural.
- Optical.
- Arms.
- Hands.
- Torso.
- Circulatory.
- Skeleton.
- Skin.
- Legs.
- Internal.

El cyberware debe modificar gameplay.

Ejemplos:
- Reflex Accelerator.
- Optical Camo.
- Neural Firewall.
- Combat Spine.
- Synthetic Tendons.
- Target Predictor.
- Neural Interrupt.
- Dermal Shield.
- Combat Drone.

---

# 21. Combate

## 21.1 Identidad

**Active Tactical Combat**

Tiempo real.

Basado en:
- timing;
- lectura;
- reacción;
- build;
- interrupciones;
- recursos.

No por turnos.

No auto-battle.

---

## 21.2 Orientación

**CANÓNICO: vertical.**

La UI debe diseñarse desde portrait.

---

## 21.3 Flujo

```text
LOCAL MAP
↓
Enemy detection
↓
Combat Instance
↓
Real-time tactical combat
↓
Victory / defeat
↓
Return to local map
```

El estado del mapa local se conserva.

---

## 21.4 Startup / Active / Recovery

Cada acción tiene fases.

Ejemplo:

```text
Katana
Startup 0.18s
Active 0.12s
Recovery 0.32s
```

Ciertas acciones pueden cancelar Recovery.

---

## 21.5 Stamina

Se consume con:
- dodge;
- block;
- sprint;
- heavy attacks;
- melee;
- ciertas skills.

A 0:
- Exhausted.
- dodge peor;
- guardia peor;
- limitaciones temporales.

---

## 21.6 Dodge

### Normal Dodge
Evita ataque.

### Perfect Dodge
Ventana corta.

Puede:
- reducir coste;
- activar perks;
- crear Counter Window;
- ralentizar brevemente.

---

## 21.7 Block

Reduce daño.

Depende de:
- arma;
- fuerza;
- resistencia;
- cyberware;
- ataque.

No todos los ataques son bloqueables.

---

## 21.8 Perfect Parry

Alto riesgo/alta recompensa.

Puede:
- cancelar ataque;
- stagger;
- abrir counter.

---

## 21.9 Counter

Ventana posterior a:
- parry;
- interrupt;
- stagger.

Puede:
- crítico;
- Armor Break;
- interrupción.

---

## 21.10 Telegraphs

Ataques enemigos deben tener:

- animación;
- icono;
- timer.

Dificultades altas pueden reducir ayudas.

---

## 21.11 Tipos de ataque

- Standard.
- Heavy.
- Rapid.
- Grab.
- Area.
- Neural.
- Unblockable.
- Precision.

---

## 21.12 Interrupt

Ataques enemigos pueden cancelarse si el jugador supera Interrupt Resistance.

---

## 21.13 Armor

No una segunda barra gigantesca de HP.

Armor mitiga según:
- Armor Rating;
- Penetration;
- mods.

---

## 21.14 Weak Points

- Head.
- Arm.
- Leg.
- Cyberware/Core.

Se pueden usar para:
- críticos;
- desactivar armas;
- reducir movimiento;
- cancelar cyberware.

---

## 21.15 Aim Mode

Mantener ataque con armas precisas puede:
- ralentizar ligeramente;
- mostrar puntos débiles;
- permitir target específico.

---

## 21.16 Múltiples enemigos

**Active Threat Slots**

Puede haber varios enemigos, pero 2–3 atacan activamente al mismo tiempo.

Los demás:
- reposicionan;
- recargan;
- hackean;
- flanquean.

---

## 21.17 Roles enemigos

- Rifleman.
- Heavy.
- Medic.
- Netrunner.
- Drone Controller.
- Sniper.
- Elite.
- Boss.

---

## 21.18 Rangos

- Close.
- Mid.
- Far.

Cambiar rango consume:
- tiempo;
- stamina;
- skill.

---

# 22. Quickhacking

## RAM
Recurso independiente.

## Quickhacks
Ejemplos:
- Blind.
- Jam.
- Overheat.
- Lock.
- Ping.

## Upload
No necesariamente instantáneo.

## Trace
Aumenta con hackeo.

A 100:
- detección;
- counter-hack;
- penalización.

## Counter-hacking
Netrunners enemigos pueden atacar:
- cyberware;
- visión;
- movimiento;
- identidad;
- RAM.

---

# 23. Tipos de daño

Mantener pocos tipos:

- Kinetic.
- Thermal.
- Electric.
- Neural.
- Chemical.

---

# 24. Status Effects

Lista limitada:

- Burn.
- Bleed.
- Shock.
- Stagger.
- Armor Break.
- Blind.
- Jam.
- Neural Lock.
- Overheat.
- Marked.

---

# 25. Crew

## 25.1 Composición

**Protagonista + 2 miembros de Crew.**

El protagonista nunca puede eliminarse del equipo.

---

## 25.2 Filosofía

Protagonista:
- máximo nivel de personalización;
- atributos libres;
- árboles;
- cyberware;
- armas.

Crew:
- kits dirigidos;
- habilidades únicas;
- identidad fuerte;
- especialización.

---

## 25.3 Roles

- Assault.
- Vanguard.
- Infiltrator.
- Netrunner.
- Tech.
- Support.
- Controller.

Pueden existir híbridos.

---

## 25.4 Switching

Cambio casi instantáneo.

**PROVISIONAL:** cooldown corto alrededor de 2 segundos.

---

## 25.5 IA

Presets:

- Aggressive.
- Balanced.
- Defensive.
- Support.

Opciones:
- Ultimate Auto/Manual.
- Healing Auto/Manual.
- target priority.

---

## 25.6 Team Commands

- Focus.
- Defend.
- Regroup.
- Ultimate.

---

## 25.7 Progresión de Crew

- Character Level.
- Skills.
- Equipment.
- Neural Link.
- Affinity.

No usan seis atributos manuales completos.

---

## 25.8 Equipment de Crew

Versión simplificada:

- Weapon.
- Armor Module.
- Cyber Module.
- Utility Module.

---

## 25.9 Signature Weapons

Se obtienen mediante Character Episodes u objetivos jugables.

No mediante weapon gacha.

---

## 25.10 Story Crew vs Simulation Crew

Para evitar contradicción si un personaje muere narrativamente:

### Story Crew
Solo personajes narrativamente disponibles.

### Simulation Crew
Roster adquirido completo para contenido libre.

Una Storyline puede restringir temporalmente unidades incompatibles con su narrativa.

---

# 26. Afinidad y relaciones

Affinity: 0–100.

Sube principalmente:
- usando personaje;
- Character Episodes;
- decisiones;
- conversaciones.

No mediante spam de regalos.

Puede desbloquear:
- perfiles;
- mensajes;
- Episodes;
- diálogos;
- skins;
- variantes;
- relaciones.

Romance no es automático.

Algunos personajes:
- no romanceables;
- pueden rechazar;
- requieren condiciones;
- pueden desarrollar amistad/rivalidad.

---

# 27. Recruitment / Gacha

## 27.1 Filosofía

- banners permanentes;
- sin FOMO de personaje;
- roster ampliable;
- personajes obtenibles jugando;
- pagar acelera, no crea categoría exclusiva.

---

## 27.2 Moneda

### Cipher Fragments

**CANÓNICO:**

```text
100 Cipher = 1 pull
1000 Cipher = 10 pulls
```

No existe:
- Neon Tokens.
- Paid Cipher.
- Free Cipher.
- Premium-only currency.

Los Cipher obtenidos jugando y comprados son idénticos.

---

## 27.3 Black Credits

Moneda anti-mala-suerte.

Se obtiene principalmente de duplicados.

No se compra directamente.

---

## 27.4 Rarezas

- ★★★.
- ★★★★.
- ★★★★★.

Rareza no debe significar multiplicación absurda de poder.

5★ debe destacar por:
- complejidad;
- animaciones;
- flexibilidad;
- gameplay;
- historia.

---

## 27.5 Probabilidades

**PROVISIONAL:**

- 5★: 1.5%.
- 4★: 12%.
- 3★: 86.5%.

Debe validarse con simulador.

---

## 27.6 Pity

**CANÓNICO: hard pity 50.**

Soft pity empieza aproximadamente en 40.

Curva exacta provisional.

---

## 27.7 55/45

Cuando aparece 5★:

- 55% Target seleccionado.
- 45% Core Pool.

Si pierde:
- siguiente 5★ = Target garantizado.

---

## 27.8 Target Selection

Un banner puede contener varios personajes.

El jugador selecciona el Target.

El 55% se refiere específicamente al Target.

---

## 27.9 Pity global

Pity compartido entre banners de personaje.

Cambiar de banner/Target:
- conserva pity;
- conserva garantía.

---

## 27.10 Banners

Permanentes.

Se organizan por categorías:

- Corporate.
- Underground.
- Independent.
- Faction.

No deben desaparecer.

---

## 27.11 Core Pool

Limitado.

**PROVISIONAL:** 8–12 personajes.

No crecer infinitamente.

---

## 27.12 Core Wishlist

El jugador puede elegir varios personajes del Core con mayor probabilidad cuando pierde 55/45.

---

## 27.13 Beginner Recruitment

Disponible hasta completarlo.

No expira por tiempo.

**PROVISIONAL:**
- 10 → 4★ guaranteed.
- 30 → 5★ guaranteed.
- 50 → selectable 5★.

---

## 27.14 Roster inicial

**PROVISIONAL:** 12–16 personajes reclutables en lanzamiento.

Calidad sobre cantidad.

---

## 27.15 Neural Link

Duplicados:

- Link 0 = kit completo.
- Link 1–5 = mejoras/sidegrades.

No debe requerirse dupes para hacer funcional al personaje.

---

## 27.16 Black Credit Archive

Catálogo permanente.

Personajes pueden entrar tiempo después de su lanzamiento.

No usar rotación que cree FOMO.

---

## 27.17 Trials

Cada personaje gacha debe poder probarse antes de gastar Cipher.

---

# 28. Obtención de Cipher

Fuentes:

- nivel;
- Street Status;
- Storylines;
- Character Episodes;
- facciones;
- logros;
- exploración;
- contratos;
- Weekly Operations;
- actividades diarias;
- login;
- eventos;
- compensaciones.

Contratos repetibles deben tener límite semanal de Cipher para evitar farming infinito.

Ese límite debe mostrarse.

---

## 28.1 Objetivo mensual

**PROVISIONAL:** 35–50 pulls gratuitos mensuales para jugador activo.

No fijar hasta simular economía final.

---

## 28.2 Jugador nuevo

**PROVISIONAL:** 80–120 pulls iniciales mediante contenido permanente.

---

# 29. Monetización

Fuentes permitidas:

- compra directa de Cipher.
- cosmetics.
- backgrounds.
- Starting Situations.
- packs transparentes.
- futuras expansiones.

Reglas:

- mismo Cipher para todos.
- no paid-only banners.
- no paid-only characters.
- no paid pity.
- no energy.
- no paid revive.
- no weapon gacha.
- no cyberware gacha.
- no vehicle gacha obligatorio.
- no stats en skins.
- no VIP combat bonuses.
- no probabilidades ocultas.

---

# 30. Economía RPG

## Credits

Moneda del mundo.

No compra gacha.

Cipher no sustituye Credits.

---

## 30.1 Fuentes de Credits

- contratos.
- loot.
- información.
- bounty.
- negocios.
- comercio.
- hacking.
- actividades criminales.
- storylines.
- facciones.

---

## 30.2 Escala económica

**PROVISIONAL:**

- meal 20 CR.
- ammo 50.
- basic weapon 1,500.
- good weapon 6,000.
- military 18,000.
- basic cyberware 4,000.
- advanced 25,000.
- experimental 80,000+.
- cheap property 12,000.
- luxury 250,000+.

Evitar inflación absurda.

---

## 30.3 Contratos

**PROVISIONAL:**

- Low: 800–2,000.
- Medium: 2,000–6,000.
- High: 6,000–15,000.
- Extreme: 15,000–40,000.
- Black: 40,000–150,000+.

---

## 30.4 Preparación

Puede comprarse:

- maps.
- security roster.
- access codes.
- target schedule.
- network architecture.
- insider.
- transport.
- support.

---

## 30.5 Mercados

- Legal.
- Black Market.
- Faction Market.

Reputación afecta:
- acceso;
- stock;
- precio.

---

## 30.6 Información como objeto

Datos pueden:
- venderse;
- filtrarse;
- usarse;
- chantajear;
- entregarse a facción.

Información debe ser parte central de la economía cyberpunk.

---

## 30.7 Deudas

Backgrounds pueden iniciar con deuda.

La deuda genera:
- intereses;
- mensajes;
- amenazas;
- contratos.

---

## 30.8 Préstamos

Permitir deuda voluntaria.

Ejemplo:
comprar cyberware antes y pagar después.

---

## 30.9 Propiedades

- Cheap Room.
- Apartment.
- Workshop.
- Secure Condo.
- Penthouse.
- Safehouse.

Pueden aportar:
- storage;
- crafting;
- garage;
- security;
- social.
- rest.

---

## 30.10 Vehículos

Stats:
- Speed.
- Armor.
- Storage.
- Stealth.
- Handling.
- Security.

Vehículos robados pueden:
- aumentar Heat;
- necesitar scrub ID;
- venderse clandestinamente.

---

## 30.11 Negocios

Late game:
- clinic.
- workshop.
- club.
- security company.
- transport.
- black market front.

Ingresos pasivos limitados.

No deben superar fácilmente el valor de jugar.

---

# 31. Loot y equipo

## 31.1 Filosofía

Menos loot, mayor relevancia.

No listas gigantescas de basura.

---

## 31.2 Calidad

En vez de Common/Epic/Legendary:

- Civilian.
- Professional.
- Security.
- Military.
- Prototype.
- Experimental.

Condition:
- Pristine.
- Good.
- Used.
- Damaged.
- Unstable.

---

## 31.3 Armas

No deben subir Level 1→60 como objetos descartables.

Tienen:
- modelo;
- fabricante;
- condición;
- calidad;
- mods;
- slots;
- tecnología.

---

## 31.4 Mods

Ejemplos:
- Optic.
- Barrel.
- Magazine.
- Firmware.
- Internal.
- Ammo Type.

---

## 31.5 Familias

- Pistols.
- Revolvers.
- SMGs.
- Shotguns.
- Rifles.
- Snipers.
- Heavy.
- Blades.
- blunt/cyber melee.

Cada una debe tener comportamiento propio.

---

## 31.6 Crafting

No sandbox masivo.

Enfocado en:
- reparación;
- mods;
- munición;
- consumibles;
- componentes.

Materiales limitados:
- Mechanical.
- Electronic.
- Neural.
- Chemical.
- Military.

---

# 32. Mapas

## 32.1 Mapa global

Cyber City tendrá cuatro grandes sectores visuales.

Cada sector es una imagen altamente detallada.

Los nodos son lógica interna, no estética visible.

Las imágenes deben mostrar:
- carreteras;
- edificios;
- infraestructura;
- ríos/canales si corresponde;
- distritos;
- torres;
- puertos;
- industria;
- zonas pobres;
- zonas corporativas.

---

## 32.2 Localizaciones internas

Cada ubicación:

```text
location_id
x%
y%
district
type
state
```

Los iconos se superponen a la imagen.

---

## 32.3 Overlays

- Normal.
- Districts.
- Factions.
- Crime.
- Net.
- Transport.
- Jobs.
- Property.

---

## 32.4 Zoom

Vista:
- ciudad.
- sector.
- distrito.

Los iconos aparecen progresivamente.

---

## 32.5 Descubrimiento

No todo se muestra desde inicio.

Localizaciones se descubren mediante:
- visitar;
- información;
- hacking;
- NPC;
- storylines;
- compra de intel.

---

# 33. Mundo local 2.5D falso

**CANÓNICO.**

No escenarios 3D reales obligatorios.

Se usan capas:

```text
FOREGROUND
PLAYER / NPC
MIDGROUND
BACKGROUND
```

Con:
- parallax;
- luces;
- partículas;
- lluvia;
- hologramas;
- elementos animados.

---

## 33.1 Navegación

Tap-to-move.

Debajo de la imagen:

- Walkable Polygon.
- Collision.
- Interaction points.
- Enemy zones.
- Cover.
- triggers.

Codex no “interpreta” la imagen; trabaja con datos.

---

## 33.2 Interacción

Mantener pulsado o tocar objeto:

- Move.
- Sprint.
- Crouch.
- Scan.
- Interact.

---

## 33.3 Estados enemigos

- Unaware.
- Suspicious.
- Alert.
- Combat.

---

# 34. Misiones

## 34.1 Categorías

- Dynamic Contracts.
- Storylines.
- Faction Missions.
- Character Episodes.
- Urban Events.
- World Events.
- Secrets / Anomalies.

---

## 34.2 Contratos dinámicos

Estructura:

```text
Client
Target
Objective
Object
Location
Security
Optional
Complication
Reward
```

---

## 34.3 Objetivos

- Kill.
- Capture.
- Steal.
- Recover.
- Hack.
- Protect.
- Escort.
- Sabotage.
- Investigate.
- Plant.
- Deliver.
- Rescue.
- Spy.
- Destroy.

---

## 34.4 Complicaciones

- Police arrive.
- Rival mercenaries.
- Target escapes.
- Client lied.
- Target innocent.
- Alarm.
- Power failure.
- Faction war.
- Cyberware malfunction.
- Hostage.
- Unexpected security.
- Counteroffer.

---

## 34.5 Información imperfecta

La misión puede mostrar:
- Estimated Security.
- Reliability.

Información mejora con:
- Intelligence.
- contacts.
- paid intel.
- reputation.

---

## 34.6 Éxito parcial

No todo es SUCCESS/FAILED.

Ejemplo:
- científico muere;
- datos recuperados;
- pago parcial;
- nueva misión.

Fallos deben poder generar historias.

---

# 35. World Director

Sistema central de simulación.

No simula cada ciudadano.

Simula estados agregados.

---

## 35.1 Estado de distrito

Variables:

- Security.
- Crime.
- Wealth.
- Infrastructure.
- Corporate Influence.
- Underground Influence.
- Public Unrest.
- Neural Crisis.
- Supply.
- Population Pressure.

---

## 35.2 Estado de facción

- Wealth.
- Technology.
- Manpower.
- Influence.
- Security.
- Intel.
- Supplies.
- Aggression.
- Stability.

---

## 35.3 Acciones de facción

- Attack.
- Defend.
- Steal.
- Expand.
- Recruit.
- Trade.
- Sabotage.
- Negotiate.
- Spy.
- Retaliate.
- Fortify.
- Smuggle.
- Assassinate.
- Propaganda.

---

## 35.4 Territorio

Cada distrito puede tener porcentajes de influencia.

Dominant > ~60%.  
Controlled > ~80%.

Cifras provisionales.

---

## 35.5 Event Queue

Eventos tienen:
- priority.
- delay.
- expiration.
- dependencies.
- visibility.

---

## 35.6 World Tension

Variable global 0–100.

Estados:
- Calm.
- Tension.
- Crisis.

Debe oscilar, no subir para siempre.

---

## 35.7 Countermeasure System

Cada facción aprende independientemente del estilo del jugador.

Si jugador usa hacking:
- firewalls;
- jammers;
- enemy netrunners.

Si usa melee:
- shock armor;
- shields.

Si usa distancia:
- smoke;
- drones;
- flanking.

Conocimiento debe decaer lentamente si el jugador cambia de estilo.

---

## 35.8 World Threat

Tiers:

- Tier 0 Street.
- Tier 1 Organized Crime.
- Tier 2 Professional Security.
- Tier 3 Corporate Response.
- Tier 4 Black Ops.
- Tier 5 CERO / Experimental.

Cada facción tiene techo tecnológico propio.

---

## 35.9 Resolución sin jugador

Conflictos pueden resolverse automáticamente.

Resultado depende de:
- power;
- resources;
- allies;
- location;
- random moderado.

No RNG absurdo.

---

## 35.10 World Seed

Cada run tiene seed.

Cambia:
- relaciones iniciales menores;
- economía;
- fuerza de grupos;
- ciertos NPC;
- eventos.

No cambia canon.

---

## 35.11 Simulation LOD

### Offscreen
solo estados.

### Nearby
eventos generales.

### Current
NPC, encuentros, mapas.

---

## 35.12 NPC persistentes

Personajes principales:
estado individual.

NPC procedurales pueden volverse persistentes si el jugador interactúa de forma significativa.

**PROVISIONAL:** límite 50–100 NPC procedurales persistentes.

---

## 35.13 News

Interfaz principal del World Director.

Fuentes:
- Mirage.
- Underground.
- Independent.
- Faction channels.

Las noticias pueden estar sesgadas.

---

# 36. Viajes

Modos:

- Walk.
- Metro.
- Taxi.
- Vehicle.
- Underground Route.

Cada uno tiene:
- tiempo;
- coste;
- riesgo;
- posibilidad de evento.

No cada viaje genera evento.

---

# 37. Game Sense & Immersion

**CANÓNICO:** Game Sense es un sistema central, no polish de última hora.

Regla:

> Si algo importa, debe sentirse.

---

## 37.1 Game Sense Director

Arquitectura:

```text
GAME EVENT
↓
GAME SENSE DIRECTOR
↓
Haptics
Audio
VFX
UI
Camera
Animation
```

Ningún sistema debe llamar vibración directamente de forma dispersa si puede evitarse.

---

## 37.2 Haptics

Biblioteca:

- Light Tap.
- Confirmation.
- Heavy Impact.
- Critical Hit.
- Perfect Parry.
- Damage.
- Neural Interference.
- Neural Collapse.

---

## 37.3 Armas

Patrones distintos:

- pistol: sharp.
- SMG: micro-pulses.
- shotgun: strong impact.
- heavy: kick + secondary.
- blade: swipe + impact.

---

## 37.4 Cyberware

Ejemplos:

Reflex Accelerator:
- activation rise.
- subtle active pulses.
- end drop.

Overclock:
- accelerating pulses.
- irregular rhythm at high Stress.

---

## 37.5 Neural overload

Ejemplo:

```text
Load 126/82
Stress 91%
Degradation 68%
```

Puede producir:

- vibraciones fuertes.
- intervalos variables.
- duración variable.
- tinnitus.
- HUD displacement.
- phantom notifications.
- false hostile signal.
- motor desync.

**PROVISIONAL ejemplo de parámetros:**
- interval: 4–11 sec.
- duration: 80–260 ms.
- intensity: 0.55–1.0.

Debe ser contextual y con cooldown.

---

## 37.6 Falsos haptics

Con NIDS alto:
- feedback de daño sin daño.
- feedback de enemigo inexistente.
- vibración de notificación fantasma.

Debe existir límite y cooldown.

---

## 37.7 Audio hallucinations

- pasos.
- voz.
- mensajes.
- tinnitus.
- teléfono.

Sin jumpscares baratos.

---

## 37.8 Perfect Dodge / Parry

Debe usar:
- micro hit stop;
- haptic limpio;
- sonido distintivo;
- VFX.

Debe sentirse correcto sin texto.

---

## 37.9 World Sense

Distritos pueden tener firmas sensoriales diferentes.

Ejemplos:
- zona industrial: vibraciones/máquinas.
- zona corporativa: feedback limpio.
- Undercity: electricidad inestable.

---

## 37.10 Accessibility

Settings → Game Sense:

Haptics:
- Off.
- Low.
- Medium.
- High.

Neural Haptics:
- On/Off.

Screen Shake:
- Off.
- Low.
- Normal.

Glitch:
- Reduced.
- Normal.
- Strong.

Flash:
- Reduced.
- Normal.

Distortion:
- Reduced.
- Normal.

Audio Hallucinations:
- On.
- Reduced.
- Off.

Categorías de haptic:
- Combat.
- UI.
- World.
- Neural.

---

## 37.11 Sensory Budget

Eventos tienen prioridad.

Ejemplo:

- UI Tap 1.
- Loot 2.
- Gunshot 3.
- Damage 5.
- Parry 6.
- Neural Spike 7.
- Boss 8.

Feedback intenso suprime ruido menor.

---

# 38. Finales y Life System

La run puede continuar indefinidamente.

Finales:

- Legend.
- Retirement.
- Romance.
- Faction.
- Power.
- Wealth.
- Escape.
- Neural.
- Crime.
- Prison.
- Death.

---

## 38.1 Legend

No automático.

Cuando requisitos se cumplen aparece:

**Claim Legend Status**

El jugador puede ignorarlo.

---

## 38.2 Retirement

Retirarse voluntariamente si condiciones lo permiten.

---

## 38.3 Romance

Algunos romances pueden ofrecer abandonar Cyber City.

Nunca automático a Affinity 100.

---

## 38.4 Death

HP 0 → Downed.

Party defeat evalúa contexto:

- CCPD → Arrested.
- Gang → Captured.
- Robbery → Left for Dead.
- Corporate → Detention.
- Extreme → Death.

No toda derrota mata.

---

## 38.5 Death Rules

Modos:

### Standard
Safe Save / recuperación.

### Immersive
Muerte termina run.

### Hardcore
Run termina + logros/cosméticos especiales.

Hardcore no debe ser fuente obligatoria de Cipher.

---

## 38.6 Life Archive

Guarda:

- nombre.
- edad.
- tiempo.
- level.
- Street Status.
- Legend Score.
- career.
- allies.
- enemy.
- net worth.
- Neural State.
- contracts.
- ending.

No altera futuras runs.

---

# 39. New Game+

Metajuego.

No necesita explicación diegética.

---

## 39.1 Conserva

- Level.
- Attributes.
- Skills.
- Crew.
- Character levels.
- Neural Links.
- cosmetics.
- major equipment collection.
- mods.
- cyberware collection.
- crafting unlocks.
- account currencies.

---

## 39.2 Resetea

- faction reputation.
- trust.
- Heat.
- membership.
- territory.
- narrative relationships.
- storylines.
- Street Status.
- Legend Score.
- properties.
- businesses.
- world state.

---

## 39.3 Nivel vs fama

Puede empezar:

```text
Level 60
Street Status: Nobody
```

Poderoso, pero desconocido.

---

## 39.4 Loadout Carry

Al iniciar:
- 2 Weapons.
- 3 Cyberware.
- 1 Armor Set.

Resto en Secure Storage.

**PROVISIONAL.**

Puede existir Full Arsenal mode con mayor dificultad.

---

## 39.5 Dificultad NG+

Sube mediante:
- Enemy Budget.
- compositions.
- cyberware.
- netrunners.
- AI.
- countermeasures.
- World Threat.
- modifiers.

Escalado numérico debe ser secundario.

---

## 39.6 World Modifiers

Ejemplos:

- Corporate Arms Race.
- Street War.
- NIDS Outbreak.
- Economic Collapse.
- CERO Mandate.
- Blackout Echo.

---

# 40. Guardado

Tres capas.

## Account Save
Servidor:
- characters.
- Neural Links.
- Cipher.
- Black Credits.
- cosmetics.
- backgrounds.
- account achievements.
- pity.
- guarantee.
- purchases.

## Life Save
- protagonist.
- level.
- attributes.
- skills.
- Credits.
- inventory.
- cyberware.
- world.
- factions.
- missions.
- properties.
- time.

## Settings Save
Local:
- controls.
- graphics.
- audio.
- accessibility.
- developer settings.

---

# 41. Offline / Online

## RPG
Offline-first.

Debe funcionar offline:
- combat.
- maps.
- storylines.
- contracts.
- exploration.
- roster owned.
- loot.
- progression.
- World Director.

## Online
Requerido para:
- Recruitment.
- Cipher purchase.
- account sync.
- store.
- recovery.
- ownership validation.

---

# 42. Arquitectura data-driven

Regla:

> Añadir un arma, personaje, cyberware o enemigo no debe requerir modificar lógica central.

Ejemplo de weapon data:

```text
weapon_id
manufacturer
family
damage
startup
active
recovery
penetration
range
stamina
slots
tags
```

---

# 43. Arquitectura conceptual de carpetas

```text
CyberCity/
├── Core/
│   ├── Save/
│   ├── Time/
│   ├── Events/
│   ├── Data/
│   └── Localization/
├── Player/
├── Combat/
├── Neural/
├── Crew/
├── Recruitment/
├── Inventory/
├── Economy/
├── World/
│   ├── Map/
│   ├── Districts/
│   └── WorldDirector/
├── Missions/
├── Factions/
├── Characters/
├── UI/
├── Audio/
├── GameSense/
├── Online/
└── Developer/
```

Evitar un único GameManager gigantesco.

---

# 44. Generación procedural

No depender de IA en runtime.

Usar:
- templates.
- rules.
- seeds.
- tags.
- weighted selections.
- state machines.
- databases.

La IA se usa durante desarrollo para generar contenido y assets.

---

# 45. Developer Mode

Debe existir desde Fase 1.

En builds públicas:
- eliminado;
- bloqueado;
- developer account;
- hidden flag.

Usar DEV SAVE separado.

---

## 45.1 Player Debug

- Set Level.
- Add XP.
- Set Attributes.
- Unlock Skills.
- God Mode.
- No Cooldowns.
- Infinite Stamina.
- Infinite RAM.

---

## 45.2 Economy Debug

- Add Credits.
- Add Cipher.
- Add Black Credits.
- Shop prices.
- Restock.

---

## 45.3 Gacha Debug

- Set pity.
- Set guarantee.
- Set Target.
- Force 3/4/5★.
- Force win/loss 55/45.
- Reset pity.
- Simulate 100 / 1k / 10k / 100k pulls.

Reportar:
- average 5★.
- average Target.
- 55/45 rate.
- pity hits.
- duplicate rates.

---

## 45.4 Character Debug

- Unlock.
- Remove.
- Set Level.
- Set Neural Link.
- Set Affinity.
- Reset Episodes.

---

## 45.5 Combat Debug

- Spawn enemy.
- Spawn squad.
- Boss.
- AI On/Off.
- Damage multiplier.
- HP multiplier.
- Show hitboxes.
- attack windows.
- parry windows.
- AI state.
- cooldowns.

---

## 45.6 Neural Debug

- Set Load.
- Capacity.
- Stress.
- Degradation.
- Trigger Neural Event.
- Trigger Identity Collapse.
- Disable penalties.

---

## 45.7 World Debug

- Modify faction stats.
- Force attack.
- war.
- alliance.
- retaliation.
- crisis.
- advance 1h/1d/7d.
- event logs.
- state snapshots.

---

## 45.8 Mission Debug

- Generate Contract.
- Set Seed.
- Reroll.
- Force complication.
- Success.
- Failure.
- Teleport.
- Complete Objective.

---

## 45.9 Map Debug

- Teleport.
- Unlock locations.
- navigation.
- collision.
- triggers.
- interactions.
- coordinates.

---

## 45.10 Performance Debug

- FPS.
- frame time.
- memory.
- asset memory.
- CPU.
- save size.
- entity count.
- World tick time.

---

## 45.11 Game Sense Debug

- Test haptic.
- audio.
- shake.
- neural glitch.
- damage.
- parry.
- custom intensity.
- frequency.
- duration.
- Neural State simulator.

---

## 45.12 Snapshots

- Create Snapshot.
- Restore.
- Duplicate Save.
- Reset subsystem.

---

# 46. Fases de desarrollo

El proyecto se construye sobre un único código base. No se crean prototipos desechables.

---

## FASE 0 — Diseño maestro y arquitectura

- Master Design.
- lore.
- scope.
- arquitectura.
- carpetas.
- convenciones.
- schemas.
- saves.
- asset pipeline.
- motor.
- backend plan.
- data-driven rules.

**Resultado:** especificación cerrada para comenzar.

---

## FASE 1 — Foundation / Core

- main menu.
- navigation.
- settings.
- scene loading.
- global events.
- Save Manager.
- Data Manager.
- localization.
- Audio Manager.
- touch input.
- portrait scaling.
- safe areas.
- Action Time.
- seeds.
- logs.
- Developer Mode.
- Game Sense infrastructure.

---

## FASE 2 — Protagonista y RPG base

- character creation.
- background.
- Starting Situation.
- level.
- XP.
- attributes.
- skills.
- derived stats.
- inventory.
- equipment.
- consumables.
- build presets.
- respec.

---

## FASE 3 — Combate

- portrait UI.
- attack.
- startup/active/recovery.
- stamina.
- dodge.
- perfect dodge.
- block.
- parry.
- counter.
- interrupt.
- armor.
- weak points.
- range.
- targeting.
- multi-enemy.
- AI.
- status.
- damage types.
- downed/revive.
- boss framework.
- combat Game Sense.

---

## FASE 4 — Armas, loot y equipo

- weapon families.
- manufacturers.
- condition.
- penetration.
- mods.
- ammo.
- armor.
- loot tables.
- contextual loot.
- dismantle.
- repair.
- crafting.
- unique weapons.
- signature framework.

---

## FASE 5 — Cyberware y Neural

- slots.
- Capacity.
- Load.
- Stress.
- Degradation.
- NIDS.
- Overload.
- Overclock.
- compatibility.
- manufacturers.
- illegal cyberware.
- clinics.
- treatments.
- neural Game Sense.

---

## FASE 6 — Mundo 2.5D y exploración

- layered backgrounds.
- parallax.
- tap-to-move.
- polygons.
- collisions.
- interactions.
- doors.
- terminals.
- cameras.
- NPC.
- stealth.
- detection states.
- takedowns.
- combat transition.

---

## FASE 7 — Mapa global, viaje y tiempo

- artistic maps.
- coordinates.
- icons.
- zoom.
- overlays.
- districts.
- discovery.
- hidden locations.
- travel modes.
- time costs.
- WAIT.
- REST.
- schedules.
- travel events.

---

## FASE 8 — Crew y personajes

- protagonist +2.
- roles.
- AI.
- switching.
- skills.
- ultimates.
- synergies.
- equipment.
- level.
- catch-up.
- affinity.
- field traits.
- Character Database.
- Story/Simulation Crew.

---

## FASE 9 — Quickhacking y combate avanzado

- RAM.
- upload.
- Trace.
- counter-hacking.
- quickhacks.
- network security.
- enemy netrunners.
- firewalls.
- jammers.
- countermeasures.

---

## FASE 10 — Recruitment / Gacha

- Cipher.
- x1/x10.
- rarity.
- 55/45.
- Target.
- pity.
- soft pity.
- guarantee.
- global pity.
- permanent banners.
- Core Pool.
- Wishlist.
- Beginner.
- Neural Link.
- duplicates.
- Black Credits.
- Archive.
- history.
- trial.
- simulator.

---

## FASE 11 — Misiones y generación

- Dynamic Contracts.
- templates.
- objectives.
- complications.
- optional objectives.
- partial success.
- failure branches.
- seeds.
- Storylines.
- faction missions.
- Character Episodes.
- urban/world events.
- secrets.
- anomalies.
- rumors.
- Intel quality.
- contract board.

---

## FASE 12 — Facciones y relaciones

- corporations.
- underground.
- CCPD.
- CERO.
- social movements.
- minor groups.
- Reputation.
- Trust.
- Heat.
- Membership.
- ranks.
- betrayal.
- territory.
- shops.
- contacts.

---

## FASE 13 — World Director

- district state.
- faction state.
- conflict.
- crisis.
- queue.
- memory.
- player impact.
- countermeasures.
- threat.
- news.
- rumors.
- Simulation LOD.
- action-time ticks.
- protections.
- budgets.
- debug tools.

---

## FASE 14 — Economía completa

- Credits.
- payouts.
- intel.
- negotiation.
- advances.
- ammo.
- repair.
- clinics.
- insurance.
- housing.
- rent.
- safehouses.
- vehicles.
- legal/black markets.
- dynamic prices.
- information economy.
- bounties.
- debt.
- loans.
- businesses.
- investments.
- vendors.

---

## FASE 15 — Propiedades, vehículos y vida urbana

- apartments.
- safehouses.
- workshops.
- garages.
- businesses.
- decoration.
- storage.
- restaurants.
- clubs.
- side activities.
- races.
- social zones.
- vehicle theft.
- ID scrub.
- urban events.

---

## FASE 16 — Relaciones, romance y Character Episodes completos

- Affinity final.
- Trust.
- friendship.
- rivalry.
- romance.
- rejection.
- conditions.
- decisions.
- Episodes.
- messages.
- calls.
- scenes.
- narrative skins.
- Signature Weapons.
- relationship endings.

---

## FASE 17 — Street Status, Legend y endgame

- full Street ladder.
- Legend Score.
- Major World Achievements.
- Black Contracts.
- CERO Hunts.
- Corporate Raids.
- extreme bosses.
- Mastery.
- endgame cyberware.
- endgame loops.

---

## FASE 18 — Finales y Life System

- Legend.
- Retirement.
- Romance.
- Faction.
- Wealth.
- Power.
- Escape.
- Neural.
- Crime.
- Prison.
- Death.
- modular final generator.
- Run Summary.
- Life Archive.
- Death Rules.
- pre-ending saves.

---

## FASE 19 — New Game+

- retain build.
- reset world.
- Street reset.
- Legend reset.
- faction reset.
- relationship reset.
- Loadout Carry.
- Secure Storage.
- Threat baseline.
- Enemy Budget.
- adaptive AI.
- modifiers.
- Challenge Tiers.
- secrets.
- Mastery expansion.

---

## FASE 20 — Expansión de contenido

- four sectors.
- districts.
- global maps.
- local 2.5D maps.
- hundreds of locations.
- weapons.
- cyberware.
- enemies.
- bosses.
- Storylines.
- events.
- rumors.
- shops.
- vendors.
- characters.
- Episodes.
- backgrounds.
- Starting Situations.
- illustrations.
- sprites.
- icons.
- audio.
- music.

---

## FASE 21 — Game Sense completo

Infraestructura ya existe.

Ahora tuning integral de:
- weapons.
- cyberware.
- UI.
- parry.
- dodge.
- loot.
- vehicles.
- travel.
- districts.
- CERO.
- factions.
- bosses.
- Neural States.
- phantom haptics.
- hallucinations.
- accessibility.
- sensory budget.

---

## FASE 22 — Backend de cuenta

- account.
- login.
- cloud.
- device linking.
- recovery.
- account save.
- ownership.
- Cipher.
- Black Credits.
- pity.
- guarantee.
- transactions.
- validation.
- migrations.

---

## FASE 23 — Monetización real

- Cipher purchase.
- server validation.
- store.
- receipts.
- restore purchase.
- cosmetics.
- backgrounds.
- Starting Situations.
- packs.
- expansion groundwork.
- spending controls.
- probability transparency.

---

## FASE 24 — Optimización móvil

- RAM.
- CPU.
- GPU.
- battery.
- loading.
- streaming.
- texture compression.
- audio.
- save size.
- Simulation LOD.
- low-end mode.
- battery saver.
- frame cap.
- tablets.

---

## FASE 25 — Accesibilidad y UX

- text scaling.
- contrast.
- flashes.
- shake.
- haptics.
- hallucinations.
- neural intensity.
- simplified controls.
- telegraphs.
- auto-target.
- colorblind support.
- safe areas.
- onboarding.
- tooltips.

---

## FASE 26 — Balance y simulación masiva

- millions of gacha pulls.
- World Director runs.
- economy sims.
- progression.
- loot.
- builds.
- NG+.
- Cipher income.
- Black Credit.
- faction wars.
- NIDS.
- enemy balance.

---

## FASE 27 — QA completo

- crashes.
- corruption.
- exploits.
- gacha.
- duplication.
- purchases.
- mission blockers.
- World Director.
- softlocks.
- offline/online.
- save migration.
- 50–100+ hour runs.

---

## FASE 28 — Alpha interna

Validar:
- loops largos.
- rendimiento.
- balance.
- economía.
- combat fun.
- World Director.
- bugs severos.

---

## FASE 29 — Beta cerrada

Jugadores limitados.

Medir:
- builds.
- abandono.
- tutorial.
- dificultad.
- gacha.
- Cipher.
- economía.
- dispositivos.
- bugs.

---

## FASE 30 — Beta abierta / Release Candidate

- servidores.
- cuentas.
- cloud.
- store.
- purchases.
- scaling.
- crash reporting.
- localization.
- privacy.
- platform compliance.
- content freeze.

---

## FASE 31 — Gold / 1.0

- final build.
- databases.
- balance.
- backend.
- assets.
- save migrations.
- QA final.
- achievements.
- store assets.

---

## FASE 32 — Lanzamiento: Cyber City 2099 v1.0

Debe incluir los pilares completos:

### RPG
- protagonist.
- builds.
- skills.
- loot.
- cyberware.

### World
- maps.
- 2.5D exploration.
- factions.
- World Director.
- events.

### Combat
- real-time tactical.
- Crew.
- hacking.
- adaptive enemies.

### Metagame
- Recruitment.
- Cipher.
- permanent banners.
- Life System.
- endings.
- NG+.

### Immersion
- Game Sense.
- haptics.
- audio.
- reactive UI.
- Neural effects.

### Online
- account.
- cloud.
- secure gacha.
- purchases.

---

# 47. Reglas que Codex no debe romper

1. El juego principal es vertical.
2. El mundo local es 2.5D falso.
3. El tiempo avanza por acciones.
4. El protagonista siempre forma parte del Crew activo.
5. El Crew activo es protagonista + 2.
6. El combate es real-time tactical, no turn-based.
7. El mapa visual no se sustituye por una cuadrícula de nodos.
8. Los nodos son lógica interna.
9. La IA no genera misiones en runtime; se usan reglas/data.
10. Cyberware y armas se consiguen jugando, no por gacha separado.
11. Recruitment utiliza Cipher.
12. 100 Cipher = 1 pull.
13. Hard pity = 50.
14. 55/45 + garantía tras pérdida.
15. Banners permanentes.
16. Pity global.
17. Sin moneda premium separada.
18. Sin stamina/energy que limite cuánto puede jugar una persona.
19. Sin paid-only characters.
20. Sin paid revives.
21. Sin skins con stats.
22. Sin weapon/cyberware gacha.
23. Account data y Life data separados.
24. RPG offline-first.
25. Recruitment y compras validados online.
26. Developer Mode usa save separado.
27. Game Sense es arquitectura central desde Fase 1.
28. World Director usa simulación agregada.
29. NPC importantes sí pueden tener estado individual.
30. El mundo no escala completamente al nivel.
31. New Game+ aumenta complejidad enemiga antes que HP.
32. Street Status y Level son conceptos distintos.
33. Legend no termina automáticamente la partida.
34. Una run puede continuar indefinidamente.
35. Gacha/roster/account no se pierde por muerte o NG+.
36. Personajes muertos narrativamente pueden mantenerse en Simulation Crew.
37. No usar un GameManager monolítico.
38. Código y contenido deben estar separados.
39. Todo sistema grande necesita herramientas de debug.
40. Ningún valor provisional debe hardcodearse sin configuración/data.

---

# 48. Decisiones aún pendientes

Codex y diseño deberán resolver posteriormente:

- motor definitivo;
- pipeline exacto de sprites;
- resolución base;
- estilo artístico final;
- diseño físico de cuatro sectores;
- número y nombres de distritos;
- roster inicial definitivo;
- personajes iniciales;
- nombres finales de algunos personajes;
- skill trees completos;
- fórmulas matemáticas;
- XP curve;
- exact soft pity;
- precios reales;
- precio monetario de Cipher;
- balance de Cipher mensual;
- Black Credit prices;
- catalog size;
- cyberware list;
- weapon list;
- vehicle list;
- exact World Director weights;
- storylines iniciales;
- romances;
- final conditions;
- servidor/backend technology;
- localization list;
- minimum device specification.

La arquitectura debe permitir ajustar estas decisiones sin reescribir sistemas completos.

---

# 49. Criterio de éxito del diseño

Cyber City 2099 debe conseguir que el jugador pueda contar historias como:

> Empecé como Nobody, acepté contratos pequeños, acabé trabajando con Red Veil, instalé demasiado cyberware, FRSARE comenzó a perseguirme, perdí estabilidad neural, me convertí en un operador famoso, conseguí un Crew que complementaba mi build, sabotée una operación corporativa, una crisis cambió el distrito, decidí retirarme con una relación que construí durante esa vida y cerré la run sin haber tocado una “misión principal”.

Otra run debe poder terminar de forma completamente distinta.

El objetivo del proyecto no es producir una única historia excelente.

El objetivo es construir **un sistema capaz de producir muchas vidas memorables dentro del mismo universo**.

---


# 50. Estrategia de modelos IA para desarrollo con Codex

Esta sección define cómo repartir el trabajo entre modelos para evitar utilizar el modelo más costoso en tareas mecánicas y, al mismo tiempo, reservar la mayor capacidad de razonamiento para decisiones que puedan afectar a todo el proyecto.

> **Principio operativo:** usar el modelo menos costoso que pueda completar correctamente la tarea, pero escalar a un modelo superior cuando el problema tenga alto impacto arquitectónico, alto riesgo de regresión, múltiples sistemas interdependientes o incertidumbre importante.

La selección de modelos no forma parte del runtime del juego. Es una estrategia de desarrollo. Si OpenAI cambia nombres, precios, límites o disponibilidad, esta sección puede actualizarse sin afectar la arquitectura de Cyber City 2099.

## 50.1 Modelos de referencia

A fecha de la consolidación de este documento, la familia recomendada para el trabajo en Codex es:

### GPT-6 Astra
Rol principal:

**Arquitecto, integrador y revisor de máxima complejidad.**

Adecuado para:
- arquitectura global;
- decisiones multietapa;
- análisis de repositorio completo;
- diseño de subsistemas críticos;
- debugging difícil;
- refactors amplios;
- interacciones entre varios sistemas;
- revisiones de fase;
- seguridad;
- backend;
- migraciones;
- rendimiento sistémico;
- investigaciones técnicas complejas.

No debe utilizarse por defecto para:
- crear cientos de archivos repetitivos;
- rellenar tablas de datos;
- boilerplate simple;
- cambios locales triviales;
- generación mecánica de variantes.

### GPT-5.6 Sol
Rol principal:

**Desarrollador general del proyecto.**

Adecuado para:
- implementación normal de features;
- componentes individuales;
- UI;
- lógica de gameplay;
- refactors locales;
- tests;
- corrección de bugs normales;
- integración de sistemas ya especificados;
- documentación técnica;
- scripts de desarrollo;
- herramientas del Developer Mode.

Debe ser el modelo utilizado con mayor frecuencia durante la producción.

### GPT-5.6 Terra
Rol principal:

**Producción estructurada de volumen medio/alto.**

Adecuado para:
- archivos data-driven;
- catálogos de armas;
- cyberware;
- enemigos;
- loot tables;
- templates;
- fixtures;
- JSON;
- YAML;
- definiciones de contenido;
- variantes;
- tests repetitivos;
- migraciones sencillas;
- tareas bien especificadas con gran volumen.

### GPT-5.6 Luna
Rol principal:

**Automatización mecánica y tareas sensibles al coste.**

Adecuado para:
- transformaciones simples;
- validaciones masivas;
- renombrados;
- normalización de datos;
- generación repetitiva extremadamente guiada;
- revisión sintáctica;
- pequeñas tareas auxiliares.

No debe recibir decisiones de arquitectura o diseño sistémico importantes.

---

## 50.2 Jerarquía operativa

La distribución conceptual del trabajo será:

```text
ASTRA
Arquitectura / decisiones críticas / revisión global
            ↓
SOL
Implementación principal / integración diaria
            ↓
TERRA
Contenido estructurado / volumen / fixtures
            ↓
LUNA
Automatización mecánica / validaciones simples
```

Esto no significa que un modelo inferior no pueda tocar código complejo. Significa que la asignación debe corresponder al riesgo y al coste de equivocarse.

---

## 50.3 Distribución orientativa

No son cuotas rígidas.

Como guía general para el proyecto completo:

```text
GPT-6 Astra      20–30%
GPT-5.6 Sol      45–60%
GPT-5.6 Terra    15–25%
GPT-5.6 Luna      0–10%
```

Durante preproducción y arquitectura, Astra tendrá una proporción superior.

Durante producción de contenido, Terra tendrá una proporción superior.

Durante implementación normal, Sol debe dominar.

---

## 50.4 Regla de apertura y cierre de fases

Cada fase importante debe seguir este flujo:

```text
PHASE N
│
├── 1. Astra Planning / Architecture Review
│
├── 2. Implementation
│      ├── Sol
│      ├── Astra cuando exista complejidad alta
│      ├── Terra para contenido estructurado
│      └── Luna para automatización mecánica
│
├── 3. Automated Tests / Validation
│
└── 4. Astra Phase Review
       ├── arquitectura
       ├── regresiones
       ├── deuda técnica
       ├── contradicciones
       ├── rendimiento
       └── cumplimiento del Master Design
```

Astra debe **abrir y cerrar** especialmente las fases que modifican arquitectura, guardados, economía, simulación, monetización o seguridad.

---

## 50.5 Cuándo escalar una tarea a Astra

Una tarea debe escalarse a Astra si cumple una o más de estas condiciones:

- afecta a tres o más subsistemas;
- modifica arquitectura fundamental;
- altera formato de guardado;
- puede romper compatibilidad de saves;
- afecta dinero real;
- afecta gacha server-side;
- cambia seguridad;
- implica concurrencia o sincronización;
- requiere analizar una parte grande del repositorio;
- el bug no tiene causa local evidente;
- requiere refactor transversal;
- existe riesgo de deuda técnica importante;
- requiere decidir entre varias arquitecturas;
- afecta World Director, Economy y Missions simultáneamente;
- afecta Account Save y Life Save;
- cambia la estrategia de rendimiento;
- define interfaces utilizadas por muchas fases futuras.

---

## 50.6 Cuándo usar Sol

Sol debe ser el modelo por defecto para:

- implementar una feature ya definida;
- crear servicios y componentes;
- construir UI;
- lógica de combate;
- herramientas del Developer Mode;
- interfaces;
- integración moderada;
- tests funcionales;
- corregir bugs con causa localizada;
- refactorizar uno o dos módulos;
- documentar sistemas existentes;
- preparar PRs;
- revisar código normal.

---

## 50.7 Cuándo usar Terra

Terra debe preferirse cuando la especificación ya esté cerrada y el problema sea principalmente de volumen.

Ejemplos:

```text
Crear 80 definiciones de armas siguiendo weapon.schema
Crear 60 cyberware entries
Crear 100 Mission Seeds
Crear fixtures de facciones
Crear loot tables
Crear variantes de enemigos
Crear test cases estructurados
Normalizar catálogos
```

Astra o Sol deben definir primero el schema y las reglas.

Terra rellena el sistema.

---

## 50.8 Cuándo usar Luna

Luna puede usarse para tareas extremadamente guiadas como:

```text
Renombrar IDs siguiendo una convención
Convertir datos a nuevo formato
Buscar valores faltantes
Ordenar definiciones
Crear índices
Validar referencias
Generar archivos de mapping
Aplicar cambios repetitivos
```

Luna no debe tomar decisiones de gameplay o arquitectura por iniciativa propia.

---

# 50.9 Estrategia por fase

## 50.9.0 Reparto operativo entre IA principal y secundaria

Esta matriz fija quién lidera cada fase cuando el proyecto se desarrolla con dos IA de distinta capacidad.

### Leyenda

- **PRINCIPAL:** reservar la arquitectura, implementación crítica, integración y cierre para Astra. La IA secundaria puede producir datos, fixtures, UI aislada y tareas mecánicas bajo un contrato ya aprobado.
- **SECUNDARIA:** la otra IA puede implementar la fase completa a partir del Master Design y los contratos existentes. Astra revisa el resultado antes de aceptar la fase.
- **COMPLETADA / ACEPTADA / EN CURSO:** indica el estado actual del proyecto y no autoriza avanzar sobre dependencias abiertas.

| Fase | Liderazgo | Motivo de la asignación | Participación permitida de la otra IA |
| --- | --- | --- | --- |
| 0 — Diseño maestro y arquitectura | **PRINCIPAL — COMPLETADA** | Define todas las reglas y dependencias | Documentación auxiliar |
| 1 — Foundation / Core | **PRINCIPAL — ACEPTADA** | Guardados, eventos, perfiles, Game Sense y Developer Mode afectan todo el juego | Deuda futura registrada; no cambiar contratos de persistencia sin revisión |
| 2 — Protagonista y RPG base | **SECUNDARIA — TERMINADA, PENDIENTE DE REVISIÓN** | Sistemas acotados con reglas y datos explícitos | Astra revisa progresión, saves y desacoplamiento antes de aceptarla |
| 3 — Combate | **PRINCIPAL — IMPLEMENTADA, PENDIENTE DE ACEPTACIÓN** | Timing, máquinas de estado, prioridades, IA y rendimiento en tiempo real | Núcleo, integración y fixture técnico verificados; consultar `PHASE_3_STATUS.md` |
| 4 — Armas, loot y equipo | **SECUNDARIA** | Catálogos y runtime modular sobre contratos de combate | Implementación completa; Astra revisa exploits, persistencia e integración |
| 5 — Cyberware y Neural | **PRINCIPAL** | Cruza combate, progresión, estados persistentes y Game Sense | Definiciones y fixtures tras cerrar el modelo Neural |
| 6 — Mundo 2.5D y exploración | **SECUNDARIA** | Presentación, navegación e interacciones locales | Implementación completa; escalar a Astra si exige streaming o cambia saves |
| 7 — Mapa global, viaje y tiempo | **PRINCIPAL** | Action Time, scheduling y compatibilidad futura con World Director | UI, iconos, coordenadas y tablas de viaje |
| 8 — Crew y personajes | **SECUNDARIA** | Runtime modular con contratos ya definidos por combate | Implementación completa; Astra revisa switching, sinergias y referencias Account/Life |
| 9 — Quickhacking y combate avanzado | **PRINCIPAL** | Añade Trace, contraataques y dependencias Neural al combate | Quickhacks, firewalls y UI bajo interfaces aprobadas |
| 10 — Recruitment / Gacha | **PRINCIPAL** | Probabilidades, pity, garantías, idempotencia y frontera de Account | UI sandbox, pools y simulaciones; sin autoridad monetaria local |
| 11 — Misiones y generación | **PRINCIPAL** | Generación, dependencias, ramas, consecuencias y antirrepetición | Templates, objetivos y fixtures después de aprobar schemas |
| 12 — Facciones y relaciones | **SECUNDARIA** | Estados y tablas bien delimitados | Implementación completa; Astra revisa compatibilidad con World Director |
| 13 — World Director | **PRINCIPAL** | Es el sistema transversal de mayor complejidad y carga de simulación | Eventos, datos y UI de debug bajo arquitectura aprobada |
| 14 — Economía completa | **PRINCIPAL** | Fuentes, sumideros, exploits y efectos del mundo se retroalimentan | Vendors, catálogos y tablas de precios |
| 15 — Propiedades, vehículos y vida urbana | **SECUNDARIA** | Sistemas de contenido apoyados en economía y mundo ya cerrados | Implementación completa; Astra revisa persistencia y economía |
| 16 — Relaciones, romance y Character Episodes | **SECUNDARIA** | Framework narrativo y contenido estructurado | Implementación completa; Astra revisa contradicciones sistémicas |
| 17 — Street Status, Legend y endgame | **PRINCIPAL** | Progresión tardía, loops explotables y acceso a finales | Tablas, logros y UI bajo reglas aprobadas |
| 18 — Finales y Life System | **PRINCIPAL** | Muerte, archivo, snapshots y consecuencias permanentes | UI, resúmenes y plantillas de finales |
| 19 — New Game+ | **PRINCIPAL** | Transforma saves, reinicia mundo y conserva Account selectivamente | Datos de modificadores después de aprobar la matriz carry/reset |
| 20 — Expansión de contenido | **SECUNDARIA** | Trabajo de volumen con schemas ya estables | Liderazgo completo; Astra hace auditorías periódicas de consistencia |
| 21 — Game Sense completo | **PRINCIPAL** | Presupuesto sensorial y coherencia entre todos los sistemas | Perfiles y herramientas de tuning bajo límites aprobados |
| 22 — Backend de cuenta | **PRINCIPAL** | Seguridad, propiedad, cloud saves y recuperación distribuida | Fixtures y tests; implementación local solo con interfaces aprobadas |
| 23 — Monetización real | **PRINCIPAL** | Compras, receipts, fraude, rollback e idempotencia servidor | Store UI, catálogos y casos simulados; nunca decisiones de autoridad |
| 24 — Optimización móvil | **PRINCIPAL** | Requiere profiling global, estrategia de memoria y cambios transversales | Optimizaciones aisladas y transformación de assets tras medir |
| 25 — Accesibilidad y UX | **SECUNDARIA** | Reglas verificables y cambios principalmente de presentación | Implementación completa; Astra revisa cobertura sistémica |
| 26 — Balance y simulación masiva | **PRINCIPAL** | La interpretación de resultados afecta toda la economía y progresión | La otra IA genera datasets, ejecuta lotes y estructura resultados |
| 27 — QA completo | **SECUNDARIA** | Ejecución de matrices, regresiones y correcciones localizadas | Liderazgo completo; Astra recibe corrupciones, deadlocks y fallos transversales |
| 28 — Alpha interna | **PRINCIPAL** | Auditoría de sesiones largas, estabilidad, loops y deuda acumulada | Correcciones concretas después del diagnóstico |
| 29 — Beta cerrada | **PRINCIPAL** | Telemetría y feedback agregado pueden exigir cambios sistémicos | Clasificación de incidencias y correcciones locales |
| 30 — Beta abierta / Release Candidate | **PRINCIPAL** | Congela infraestructura, seguridad, saves y monetización | Correcciones delimitadas con regresión obligatoria |
| 31 — Gold / 1.0 | **PRINCIPAL** | Auditoría final integral y decisiones de bloqueo de lanzamiento | Solo fixes aprobados; evitar refactors no esenciales |
| 32 — Lanzamiento | **PRINCIPAL** | Incidentes graves, corrupción, backend y seguridad requieren máxima atención | Hotfixes normales, contenido y limpieza mecánica |

### Lista corta de propiedad

**Reservadas para la IA principal:** 3, 5, 7, 9, 10, 11, 13, 14, 17, 18, 19, 21, 22, 23, 24, 26, 28, 29, 30, 31 y 32. La Fase 0 está completada y la Fase 1 está aceptada.

**Lideradas por la IA secundaria:** 2, 4, 6, 8, 12, 15, 16, 20, 25 y 27.

### Reglas de entrega para la IA secundaria

1. Trabajar una fase por tarea y no modificar sistemas de fases futuras.
2. Leer el Master Design y las especificaciones relacionadas antes de editar.
3. Mantener Account, Life y Settings separados; cualquier cambio de schema o migración se devuelve a la IA principal.
4. No cambiar `SaveCoordinator`, arquitectura de eventos, seguridad, probabilidades, autoridad de cuenta o contratos transversales sin revisión previa de la IA principal.
5. Entregar código, pruebas, fixtures y un archivo `PHASE_<N>_STATUS.md` con requisitos, evidencia y pendientes.
6. Ejecutar importación limpia, pruebas de la fase y regresión de fases anteriores.
7. No marcar la fase como cerrada. Astra realiza la auditoría y actualiza el estado final.

La asignación se basa en riesgo técnico y dependencia, no en cantidad de archivos. Si una fase SECUNDARIA descubre que necesita cambiar persistencia, economía global, seguridad, simulación central o contratos entre tres o más sistemas, se detiene esa parte y se reasigna a la IA principal.

## FASE 0 — Diseño maestro y arquitectura

### Modelo dominante
**Astra**

Distribución orientativa:

```text
Astra  80%
Sol    15%
Terra   5%
```

Astra:
- revisa Master Design;
- selecciona arquitectura;
- define módulos;
- define dependencias;
- schemas;
- saves;
- event bus;
- reglas data-driven;
- estándares;
- plan de migraciones.

Sol:
- documentación técnica auxiliar;
- ejemplos;
- scaffolding mínimo.

Terra:
- plantillas iniciales.

---

## FASE 1 — Foundation / Core

### Dominantes
**Astra + Sol**

Astra:
- valida estructura;
- Save architecture;
- Event architecture;
- Game Sense Director;
- Developer Mode architecture.

Sol:
- implementación principal;
- Settings;
- Scene Manager;
- Data Manager;
- Input;
- Localization;
- logs.

Terra:
- configs iniciales.

Astra realiza revisión obligatoria al cierre.

---

## FASE 2 — Protagonista y RPG base

### Dominante
**Sol**

Astra:
- revisa progresión y desacoplamiento.

Sol:
- Character Creator;
- Attributes;
- Level;
- XP;
- skills;
- Inventory;
- presets;
- respec.

Terra:
- primeras tablas y definiciones.

---

## FASE 3 — Combate

### Dominantes
**Astra + Sol**

Astra:
- timing architecture;
- state machines;
- combat event flow;
- AI interfaces;
- performance.

Sol:
- Attack;
- Dodge;
- Parry;
- Block;
- Stamina;
- targeting;
- enemy AI;
- Combat UI.

Terra:
- test encounters;
- enemy data.

Astra debe revisar el sistema integrado.

---

## FASE 4 — Armas, loot y equipo

### Dominantes
**Sol + Terra**

Astra:
- solo revisión de arquitectura y balance sistémico.

Sol:
- weapon runtime;
- mods;
- loot;
- equipment.

Terra:
- catálogos;
- weapon definitions;
- ammo;
- loot tables;
- fixtures.

Luna:
- validación y normalización de IDs.

---

## FASE 5 — Cyberware y Neural

### Dominantes
**Astra + Sol**

Astra:
- Neural model;
- estados;
- interacción con combate;
- compatibilidad;
- riesgos;
- Game Sense neural.

Sol:
- implementación.

Terra:
- cyberware definitions;
- treatment data;
- test profiles.

Astra realiza revisión obligatoria.

---

## FASE 6 — Mundo 2.5D y exploración

### Dominante
**Sol**

Astra:
- arquitectura de navegación y streaming si es necesario.

Sol:
- layers;
- parallax;
- tap-to-move;
- collision;
- interactions;
- stealth.

Terra:
- location metadata;
- interaction definitions.

---

## FASE 7 — Mapa global, viaje y tiempo

### Dominantes
**Sol + Astra**

Astra:
- coherencia Action Time ↔ World Director futuro;
- sistema de scheduling.

Sol:
- map navigation;
- icons;
- zoom;
- travel;
- WAIT;
- REST.

Terra:
- travel tables;
- location coordinates;
- schedules.

---

## FASE 8 — Crew y personajes

### Dominante
**Sol**

Astra:
- arquitectura AI/Switching/Synergy.

Sol:
- Crew runtime;
- switching;
- AI;
- skills;
- affinity infrastructure.

Terra:
- character configs;
- role data.

---

## FASE 9 — Quickhacking y combate avanzado

### Dominantes
**Astra + Sol**

Astra:
- network combat architecture;
- Trace;
- counter-hacking;
- interaction with Neural System.

Sol:
- implementation.

Terra:
- quickhack definitions;
- firewall variants.

---

## FASE 10 — Recruitment / Gacha

### Dominantes
**Astra + Sol**

Astra:
- probability architecture;
- pity state;
- deterministic testing;
- account boundaries.

Sol:
- UI;
- local sandbox;
- simulator interface;
- history.

Terra:
- banner configs;
- pools;
- test distributions.

Luna:
- mass validation.

**Regla:** antes de dinero real, Astra debe revisar matemáticas y estados.

---

## FASE 11 — Misiones y generación

### Dominantes
**Astra + Sol + Terra**

Astra:
- generator architecture;
- dependency rules;
- anti-repetition;
- Mission Seed design.

Sol:
- mission runtime;
- Contract Board;
- branching;
- outcomes.

Terra:
- gran cantidad de templates;
- objectives;
- complications;
- mission fixtures.

---

## FASE 12 — Facciones y relaciones

### Dominantes
**Sol + Terra**

Astra:
- state architecture y relaciones con futuro World Director.

Sol:
- reputation;
- trust;
- heat;
- membership;
- ranks.

Terra:
- faction definitions;
- relationship tables;
- shops;
- rank data.

---

## FASE 13 — World Director

### Modelo dominante
**Astra**

Distribución orientativa:

```text
Astra  55%
Sol    35%
Terra  10%
```

Astra:
- FactionState;
- DistrictState;
- EventQueue;
- Crisis Manager;
- Conflict Manager;
- Threat;
- World Memory;
- Simulation LOD;
- anti-repetition;
- performance;
- save persistence.

Sol:
- implementación de módulos;
- debug UI;
- event processing;
- tests.

Terra:
- event templates;
- initial world data.

Esta es una de las fases donde se justifica mayor uso de Astra.

---

## FASE 14 — Economía completa

### Dominantes
**Astra + Sol**

Astra:
- economía sistémica;
- exploits;
- sinks/sources;
- relación con World Director.

Sol:
- vendors;
- prices;
- debt;
- insurance;
- businesses.

Terra:
- price tables;
- vendor catalogs;
- economy fixtures.

---

## FASE 15 — Propiedades, vehículos y vida urbana

### Dominantes
**Sol + Terra**

Sol:
- systems.

Terra:
- properties;
- vehicles;
- activities;
- definitions.

Astra:
- revisión puntual de economía y persistencia.

---

## FASE 16 — Relaciones, romance y Character Episodes

### Dominantes
**Sol + Terra**

Sol:
- relationship runtime;
- state machine;
- Episode framework.

Terra:
- structured dialogue/event data cuando esté bien especificado.

Astra:
- revisar contradicciones narrativas/sistémicas importantes.

---

## FASE 17 — Street Status, Legend y endgame

### Dominantes
**Astra + Sol**

Astra:
- progression/endgame architecture;
- evitar loops explotables.

Sol:
- implementación.

Terra:
- achievement tables;
- endgame definitions.

---

## FASE 18 — Finales y Life System

### Modelo dominante
**Astra**

Astra:
- Life state;
- death rules;
- ending generator;
- save implications;
- archived runs;
- pre-ending snapshots.

Sol:
- UI;
- implementation;
- run summary.

Terra:
- ending templates y data.

---

## FASE 19 — New Game+

### Modelo dominante
**Astra**

Astra:
- carry/reset matrix;
- save migration;
- Threat scaling;
- Mastery;
- world reset consistency.

Sol:
- implementation.

Terra:
- modifier data.

---

## FASE 20 — Expansión de contenido

### Modelo dominante
**Terra**, con Sol como integrador.

Distribución orientativa:

```text
Astra  10%
Sol    35%
Terra  45%
Luna   10%
```

Terra:
- catálogos;
- locations;
- weapons;
- enemies;
- mission content;
- fixtures.

Sol:
- integra contenido;
- corrige herramientas;
- resuelve bugs.

Luna:
- validaciones masivas.

Astra:
- auditorías periódicas de consistencia.

---

## FASE 21 — Game Sense completo

### Dominantes
**Astra + Sol**

Astra:
- sensory coherence;
- intensity budget;
- cross-system feedback.

Sol:
- implementación/tuning tools.

Terra:
- feedback profiles.

La validación debe hacerse en dispositivos reales.

---

## FASE 22 — Backend de cuenta

### Modelo dominante
**Astra**

Astra:
- arquitectura;
- seguridad;
- account ownership;
- transaction integrity;
- cloud saves;
- migrations;
- failure recovery.

Sol:
- implementation.

Terra:
- tests y fixtures.

Esta fase requiere revisión especialmente estricta.

---

## FASE 23 — Monetización real

### Modelo dominante
**Astra**

Astra:
- seguridad;
- server-side gacha;
- receipt validation;
- purchase state;
- idempotency;
- fraud resistance;
- rollback/failure scenarios.

Sol:
- store/UI;
- client integration.

Terra:
- catalogs;
- test receipts;
- simulated purchase fixtures.

---

## FASE 24 — Optimización móvil

### Dominantes
**Astra + Sol**

Astra:
- profiling global;
- architectural bottlenecks;
- memory strategy.

Sol:
- optimizaciones específicas;
- asset handling;
- frame/battery tuning.

Terra/Luna:
- reports y transformaciones de assets/data cuando corresponda.

---

## FASE 25 — Accesibilidad y UX

### Dominante
**Sol**

Astra:
- revisión sistémica.

Sol:
- implementación.

Terra:
- test matrices;
- device/resolution fixtures.

---

## FASE 26 — Balance y simulación masiva

### Dominantes
**Astra + Terra**

Astra:
- interpretar resultados;
- detectar anomalías;
- proponer cambios.

Terra:
- generar datasets;
- ejecutar lotes;
- preparar casos;
- estructurar resultados.

Sol:
- tooling y simuladores.

Luna:
- validación estadística simple/normalización.

---

## FASE 27 — QA completo

### Dominantes
**Sol + Terra**

Astra:
- bugs severos;
- corruptions;
- deadlocks;
- cross-system failures.

Sol:
- bug fixing.

Terra:
- regression cases.

Luna:
- mechanical checks.

---

## FASE 28 — Alpha interna

### Dominante
**Astra para auditoría; Sol para fixes.**

Astra analiza:
- sesiones largas;
- arquitectura;
- loops;
- estabilidad;
- deuda.

---

## FASE 29 — Beta cerrada

### Dominantes
**Astra + Sol**

Astra:
- análisis agregado de feedback y telemetría;
- problemas de diseño.

Sol:
- cambios.

Terra:
- clasificación estructurada de issues cuando corresponda.

---

## FASE 30 — Beta abierta / Release Candidate

### Modelo dominante
**Astra**

Especialmente:
- infraestructura;
- seguridad;
- saves;
- monetización;
- regresiones;
- compliance técnico.

Sol:
- correcciones finales.

---

## FASE 31 — Gold / 1.0

### Modelo dominante
**Astra para auditoría final.**

Debe realizar una revisión completa de:
- arquitectura;
- saves;
- backend;
- gacha;
- transacciones;
- rendimiento;
- critical bugs;
- Master Design compliance.

No realizar refactors cosméticos de último minuto sin razón.

---

## FASE 32 — Lanzamiento

Durante release:

### Astra
- incident analysis;
- backend issues;
- save corruption;
- security;
- severe regressions.

### Sol
- hotfixes;
- normal bugs.

### Terra
- content/data corrections.

### Luna
- mechanical data cleanup.

---

# 50.10 Estrategia para tareas de Codex

No se debe pedir:

> “Haz Cyber City.”

Las tareas deben escribirse con alcance delimitado.

Formato recomendado:

```text
CONTEXT
Qué módulos existen.

GOAL
Qué se quiere implementar.

SCOPE
Qué archivos/módulos puede modificar.

CONSTRAINTS
Reglas del Master Design.

DATA
Schemas relevantes.

ACCEPTANCE CRITERIA
Condiciones verificables.

TESTS
Qué pruebas deben pasar.

DO NOT
Qué no debe tocar.
```

Astra puede preparar esta especificación para tareas críticas.

Sol puede trabajar directamente con especificaciones bien definidas.

---

# 50.11 Revisión de fase obligatoria

Al terminar una fase, la revisión debe comprobar como mínimo:

### Arquitectura
- ¿se respetó modularidad?
- ¿aparecieron dependencias circulares?
- ¿se creó lógica duplicada?
- ¿algún módulo conoce demasiado de otros?

### Diseño
- ¿contradice el Master Design?
- ¿introduce mecánicas no aprobadas?
- ¿cambia una decisión canónica?

### Datos
- ¿contenido separado de código?
- ¿schemas extensibles?
- ¿IDs estables?

### Guardado
- ¿nuevos datos persisten correctamente?
- ¿se puede migrar un save viejo?

### Rendimiento
- ¿coste móvil aceptable?
- ¿hay loops innecesarios?
- ¿se respeta Simulation LOD?

### Developer Mode
- ¿el sistema nuevo puede probarse sin jugar horas?

### Tests
- ¿hay tests automatizados?
- ¿hay casos extremos?
- ¿hay regresiones?

### Game Sense
- ¿los eventos importantes emiten feedback apropiado?
- ¿pueden desactivarse/reducirse por accesibilidad?

---

# 50.12 Uso responsable de Astra

Astra no debe utilizarse por prestigio o comodidad.

Ejemplos donde **no** hace falta:

```text
Añadir weapon_id a 200 archivos
Crear variantes de munición según un schema
Actualizar nombres de propiedades
Generar fixtures
Añadir entradas de localización
Crear validadores simples
```

Ejemplos donde **sí**:

```text
Rediseñar Save System
Cambiar Event Architecture
Resolver corrupción de saves
Reestructurar World Director
Diseñar backend de gacha
Analizar race conditions
Revisar economía completa
Preparar migration strategy
```

El objetivo es maximizar calidad por unidad de capacidad disponible.

---

# 50.13 Fuentes de referencia de modelos

La estrategia anterior se basa en la documentación de OpenAI vigente al momento de actualizar este documento:

- OpenAI Models: GPT-6 Astra como modelo de máxima capacidad para trabajo end-to-end complejo.
- GPT-5.6 Sol como modelo de trabajo profesional complejo.
- GPT-5.6 Terra como equilibrio entre inteligencia y coste.
- GPT-5.6 Luna como opción para cargas sensibles al coste y de alto volumen.
- OpenAI Work/Codex: Astra puede consumir la asignación de uso más rápidamente que Sol, por lo que conviene reservarlo para tareas de mayor valor.

La disponibilidad, precios y límites pueden cambiar. Esta sección debe revisarse al comenzar Fase 0 y nuevamente antes de las fases 13, 22 y 23.

---


# 51. Estado del documento

Este documento consolida el diseño macro actual.

A partir de aquí, la siguiente capa de especificación deberá dividirse en documentos técnicos específicos, por ejemplo:

- `TECH_ARCHITECTURE.md`
- `COMBAT_SPEC.md`
- `NEURAL_SYSTEM_SPEC.md`
- `WORLD_DIRECTOR_SPEC.md`
- `GACHA_ECONOMY_SPEC.md`
- `SAVE_BACKEND_SPEC.md`
- `GAME_SENSE_SPEC.md`
- `CONTENT_PIPELINE.md`
- `PHASE_0_EXECUTION_PLAN.md`
- `AI_MODEL_STRATEGY.md`

El presente archivo sigue siendo la referencia maestra para comprobar que esos documentos no contradigan la visión global.
