# Grafite

[Italiano](README.md) · [English](README.en.md) · **Español**

Mapa y minimapa al estilo Carbonite para **World of Warcraft 1.12.1 en el
servidor Keldurn**. El minimapa se amplía y se convierte en mapa, una flecha te
lleva al objetivo de la misión aunque esté en otra zona, y un panel reúne las
misiones, una guía de nivelación y las rutas de las mazmorras.

Versión **0.9.18** · licencia GPL-2.0-or-later · **ningún otro addon**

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
- **Medidas de los PNJ**: cuando hablas con un PNJ, Grafite compara tu
  posición con la de la base de datos y te avisa si en Keldurn está en
  otro sitio (a más de 10 yardas). `/gf misure` muestra el resumen de la
  zona. Es la base para corregir los puntos equivocados de Keldurn.
- **Misiones de Keldurn**: las misiones añadidas por Keldurn no están en
  ninguna base de datos. Grafite las aprende mientras las haces: quién te las
  da, quién las recoge y dónde están los objetivos (cada vez que sube un
  contador). Mientras no sabe nada, el panel dice "da imparare" (por
  aprender). `/gf impara` las lista.
- **La flecha avanza sola**: cuando llegas al punto de aparición de un monstruo
  que matar (o lo matas), ese punto se salta durante 5 minutos, lo que tarda en
  reaparecer, y la flecha apunta al más cercano que aún no has visto.
- **Mapas de Keldurn corregidos**: en Keldurn algunas zonas usan un mapa
  distinto del de la base de datos (en Stonetalon los puntos estaban a 40-170
  yardas). Stonetalon ya está corregido; para las demás zonas Grafite aprende
  la corrección solo, con los PNJ con los que hablas, y descarta los que
  caminan.
- **PNJ que se mueven**: para patrullas, caravanas y raros con varios puntos de
  aparición, el tooltip y la flecha dicen "(si sposta)": el punto del mapa es
  solo uno de los sitios donde pueden estar.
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
- **Nada más.** Desde la 0.9.0 Grafite lleva dentro todo lo que necesita.
- **Desactiva pfQuest**: su base de datos ahora está dentro de Grafite, y
  tener los dos activos supone el doble de memoria y dos series de marcadores
  superpuestos. Grafite te lo recuerda al entrar si lo encuentra activo.
- **Atlas, AtlasQuest y AtlasLoot** no hacen falta desde la 0.4.0: los mapas
  de las mazmorras, las guías de nivelación, las misiones de mazmorra y el
  botín de los jefes están dentro de Grafite.
- Opcionales, y sin ellos la función simplemente no aparece: **Filoni** (vetas
  registradas), **Keldurn Sell Price** (precios de venta).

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

Desde la 0.9.0 Grafite **funciona solo**: la base de datos del mundo está
dentro del addon y pfQuest ya no hace falta. La serie 0.9 se está probando en
el juego; pasará a ser la **1.0.0** cuando se confirme que funciona.

Lo que queda es la razón por la que nació el proyecto: las **correcciones que
Keldurn necesita**, donde algunas misiones tienen coordenadas equivocadas y los
PNJ que recorren una ruta a menudo no están marcados, porque la base de datos
solo tiene su punto de aparición. Grafite aprenderá dónde están de verdad
mientras juegas. El plan por fases está en [CLAUDE.md](CLAUDE.md), en italiano.

Fallos e ideas: abre una issue. Si es un error dentro del juego, adjunta la
captura con el número de línea.

## Licencia y créditos

GPL-2.0-or-later, texto completo en [COPYING](COPYING).

La base de datos del mundo y los marcadores vienen de **pfQuest** de Shagu
(MIT). Las posiciones y tamaños de las zonas en los continentes vienen de
**Astrolabe** de James Carrothers (LGPL 2.1, `src/lgpl.txt`). Los mapas de
mazmorras, las misiones de instancia con sus recompensas y el botín de los
jefes vienen de **Atlas**, **AtlasQuest** y **AtlasLoot Enhanced** (GPL v2+).
La lista completa está en [CREDITS.txt](CREDITS.txt).
