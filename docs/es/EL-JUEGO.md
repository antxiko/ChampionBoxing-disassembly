# El juego

Un combate a ocho asaltos, contra el ordenador o contra otra persona.

![un combate](../imagenes/partida.gif)

*25 segundos de combate en el nivel 1. Lo juega un programa que solo pulsa teclas (`tools/jugador.py`).*

![antes del combate](../imagenes/antes_del_combate.gif) ![elegir nivel](../imagenes/elige_nivel.gif)

*Antes de empezar, y la elección de nivel, del 1 al 5.*

## Los controles

| | Jugador 1 | Jugador 2 | Mando |
|---|---|---|---|
| subir o bajar la guardia | arriba y abajo | E y X | arriba y abajo |
| moverse | izquierda y derecha | S y F | izquierda y derecha |
| pegar | espacio | TAB | botón 1 |
| cambiar de golpe | GRAPH | CTRL | botón 2 |

STOP, al soltarla, para el combate.

![la pausa](../imagenes/pausa.gif)

## Los tres golpes

Se tienen de uno en uno: el que está escrito encima de la barra. Un botón pasa al siguiente.

![el jab](../imagenes/golpe_jab.gif) ![el upper](../imagenes/golpe_upper.gif) ![el straight](../imagenes/golpe_straight.gif)

*JAB, UPPER y STRAIGHT, por abajo y por arriba.*

**El golpe sale a la altura de la guardia, y se para teniendo la guardia a esa misma altura** (`misma_altura`, 0x69D1). O sea, hay que pegar por donde el otro no se tapa.

![cubrirse](../imagenes/se_cubre.gif)

*Cubriéndose de una acometida entera.*

## Lo que quita cada uno

La energía es la barra, de 0 a 127. Esto quita cada golpe en el primer asalto (0x4F18):

| Nivel | JAB | UPPER y STRAIGHT | Los del rival |
|---|---|---|---|
| 1 y 2 | 4 | 6 | 6 |
| 3 y 4 | 4 | 5 | 5 |
| 5 | 4 | 5 | 5, y **9 el UPPER** |

- **Contra el ordenador, desde el segundo asalto pegan más fuerte.** A los UPPER y los STRAIGHT de los dos se les suma el número del asalto: en el octavo, uno de 6 quita 14. El JAB quita siempre 4.
- **El STRAIGHT llega más lejos** que los otros dos.
- **Fallar cansa**: 2 de energía el JAB y 4 los otros.

## Para tumbar al otro

Hacen falta dos cosas a la vez: que le queden **menos de 40 de energía** y que se quede **sin aguante**. El aguante es otra cuenta, de 0 a 12, que no se ve en ningún sitio. Se vacía con los golpes y se rellena enseguida, así que hay que pegar seguido.

## La cuenta

![se levanta el rival](../imagenes/se_levanta_el_rival.gif) ![te levantas tú](../imagenes/se_levanta_el_jugador.gif)

Al caer se decide a suertes en qué número se levanta. **Con 32 o más de energía se levanta siempre.** Con menos, se queda en el suelo un 11 % de las veces. Apretar teclas no sirve de nada (0x4C81).

## Cómo se gana

| | |
|---|---|
| ![K.O.](../imagenes/ko_y_pinguino.gif) | **Por K.O.**: el otro no se levanta |
| ![tres caídas](../imagenes/tres_caidas.gif) | **Por tres caídas** en el mismo asalto |
| ![a los puntos](../imagenes/gana_a_los_puntos.gif) | **A los puntos**, tras ocho asaltos |

![un descanso](../imagenes/descanso_y_puntos.gif)

*Los puntos del asalto salen entre el público.*

Cada asalto son 10 puntos para cada uno. Se restan 2 por cada caída de más, y 1 por acabar mucho más cansado que el otro (`apunta_el_asalto`, 0x4D01).

![empate](../imagenes/empate.gif) ![dos jugadores](../imagenes/gana_dos_jugadores.gif)

*Un empate, y una victoria con dos jugadores.*

![pierde por K.O.](../imagenes/pierde_por_ko.gif) ![pierde por tres caídas](../imagenes/pierde_por_tres_caidas.gif) ![pierde a los puntos](../imagenes/pierde_a_los_puntos.gif)

*Y las tres maneras de perder.*

**No hay final**: gane quien gane, se vuelve al título. Ni campeonato, ni nivel siguiente, ni récords.
