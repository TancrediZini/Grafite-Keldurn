# Grafite

[Italiano](README.md) · [English](README.en.md) · **Español**

Mapa y minimapa al estilo Carbonite para **World of Warcraft 1.12.1 en el
servidor Keldurn**. El minimapa se amplía y se convierte en mapa, una flecha te
lleva al objetivo de la misión aunque esté en otra zona, y un panel reúne las
misiones, una guía de nivelación y las rutas de las mazmorras.

Versión **0.9.7** · licencia GPL-2.0-or-later · necesita pfQuest

> **Nota:** la interfaz y los mensajes del addon están en italiano. Esta página
> explica qué hace; el texto dentro del juego aún no está traducido.

## Qué hace

- **Minimapa** con las marcas de las misiones dentro del círculo, zoom y
  anclaje a los bordes de la pantalla.
- **Mapa grande** con `/gf`: marcas de misiones, puntos guardados, tu cadáver.
- **Flecha** hacia el objetivo, incluso si está en otra zona: calcula la ruta y
  la distancia. Sigue las misiones o el paso actual de la guía, como prefieras.
- **Panel de misiones** ampliable, con la misión más cercana a un clic.
- **Guía de nivelación** paso a paso (`/gf guida`, luego `avanti` e
  `indietro`).
- **Base de datos del mundo incluida**: misiones, PNJ, objetos, botín,
  servicios de ciudad y vetas. Desde la 0.9.0 Grafite ya no necesita pfQuest:
  lee tu registro de misiones, deduce los objetivos y los pone en el mapa.
- **Tooltip de los monstruos** con las misiones que lo piden y tu progreso
  (`Plainstrider Menace (Plainstrider Beak) 3/7`).
- **Beneficios y perjuicios** movidos debajo de la ventana, que si no los tapa:
  `/gf buff`; `/gf buff off` los devuelve a su sitio.
- **Panel de mazmorras** con los jefes en orden de ruta, el mapa de la mazmorra,
  las misiones que se hacen dentro y el botín de cada jefe con su probabilidad:
  todo incluido, sin otros addons.
- **Atlas propio**: una ventana aparte con la lista de instancias, el mapa, los
  jefes con el número de objetos de su botín, el botín de cada uno y las misiones
  que se hacen dentro, con sus recompensas (clic en la misión). Cada objeto, de
  botín o de recompensa, tiene el **tooltip real con sus estadísticas**: si el
  juego nunca lo ha visto, Grafite se lo pide al servidor y el tooltip se
  completa solo en cuanto llega la respuesta. **Mayús+clic** pone el enlace en
  la casilla del chat, listo para enviar. Se abre con los botones **Dungeon**, **Raid** y **PvP**
  del minimapa o con `/gf atlante [nombre]`, y no toca ni el minimapa ni el
  panel. Sustituye las ventanas de Atlas y AtlasLoot.
- **Bandas y campos de batalla**: Molten Core, Blackwing Lair, Naxxramas, los
  dos Ahn'Qiraj, Zul'Gurub, Onyxia y los jefes del mundo; Warsong Gulch, Arathi
  Basin, Alterac Valley. En la ventana del atlas, o en el panel con clic derecho
  en esos botones (`/gf raid molten`, `/gf pvp arathi`).
- **Consejos** para tu nivel: dónde subir experiencia y qué mazmorras están a
  tu alcance (`/gf consigli`).
- **Servicios de ciudad**: el más cercano entre maestro de vuelo, posada,
  reparación, vendedor, buzón, casa de subastas, banco, sanador de espíritu o
  establo.
- **Vetas y hierbas** que hayas registrado, si usas el addon Filoni
  (`/gf filone` busca la más cercana).
- **Puntos propios**: `/gf salva <nombre>` donde estás, o
  `/gf punto 45.2 61.0`.
- **Vuelos** que ya has tomado, con la duración registrada (`/gf voli`).
- **Línea de información**: experiencia por hora, botín por hora, tiempo
  estimado para subir de nivel.
- **Transparencia ajustable**: el botón con el número en el minimapa hace los
  paneles más transparentes (clic derecho: más opacos), para ver el juego a
  través. También `/gf trasparenza 70`.
- **Sin el aro dorado**: el minimapa acoplado pierde el borde redondo y los
  botones de zoom de Blizzard, así cabe dentro del panel de Grafite (el zoom lo
  pone Grafite). `/gf cerchio bordo` los devuelve.

`/gf aiuto` muestra todos los comandos en el juego.

## Qué necesitas

- El cliente de **Keldurn** (WoW 1.12.1, interfaz 11200).
- **pfQuest para Keldurn**: obligatorio. Grafite lee su base de datos para
  saber dónde están las misiones, los PNJ, los objetos y los botines.
- Opcionales, y sin ellos la función simplemente no aparece: **Filoni** (vetas
  registradas), **Keldurn Sell Price** (precios de venta).
- **Atlas, AtlasQuest y AtlasLoot ya no hacen falta**: los mapas de las
  mazmorras, las guías de nivelación, las misiones de mazmorra y el botín de
  los jefes están dentro de Grafite. Tenerlos instalados no molesta, pero
  Grafite lee los suyos.

## Instalación

1. Consigue `Grafite.zip`: en la página **Releases** si hay una versión
   publicada, o compílalo con `python tools/build.py` (ver
   [CONTRIBUTING.md](CONTRIBUTING.md), en italiano).
2. En la web de Keldurn: **AddOns → Install ZIP** y elige el archivo. Pesa
   16 MB, casi todo imágenes de los mapas de mazmorra.
   También puedes descomprimir la carpeta `Grafite` en
   `%LOCALAPPDATA%\Keldurn\settings\AddOns`.
3. En el cliente, pulsa Ctrl+Shift+R para recargar.
4. `/gf` abre el mapa, `/gf aiuto` muestra los comandos.

## Estado

Esta es la primera versión pública. Las anteriores eran de uso personal, y por
eso la numeración empieza de nuevo en 0.1.0.

Hoy Grafite **no funciona sin pfQuest**. El plan es hacerlo autosuficiente: base
de datos propia, mapas de mazmorras incorporados y, sobre todo, las correcciones
que Keldurn necesita, donde algunas misiones tienen coordenadas equivocadas y
los PNJ que recorren una ruta a menudo no están marcados. La **1.0.0** será esa
versión. El plan por fases está en [CLAUDE.md](CLAUDE.md), en italiano.

Fallos e ideas: abre una issue. Si es un error dentro del juego, adjunta la
captura con el número de línea.

## Licencia y créditos

GPL-2.0-or-later, texto completo en [COPYING](COPYING).

Las posiciones y tamaños de las zonas en los continentes vienen de **Astrolabe**
de James Carrothers (LGPL 2.1, `src/lgpl.txt`). La base de datos de misiones se
lee de **pfQuest** de Shagu (MIT). La lista completa está en
[CREDITS.txt](CREDITS.txt).
