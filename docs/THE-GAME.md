# The game

A bout over eight rounds, against the computer or another person.

![a bout](imagenes/partida.gif)

*25 seconds of a bout at level 1. It is played by a program that only presses keys (`tools/jugador.py`).*

![before the bout](imagenes/antes_del_combate.gif) ![choosing a level](imagenes/elige_nivel.gif)

*Before the start, and the choice of level, from 1 to 5.*

## The controls

| | Player 1 | Player 2 | Joystick |
|---|---|---|---|
| raise or lower the guard | up and down | E and X | up and down |
| move | left and right | S and F | left and right |
| punch | space | TAB | button 1 |
| change punch | GRAPH | CTRL | button 2 |

STOP, when released, pauses the bout.

![the pause](imagenes/pausa.gif)

## The three punches

You have them one at a time: the one written above the bar. A button moves on to the next.

![the jab](imagenes/golpe_jab.gif) ![the upper](imagenes/golpe_upper.gif) ![the straight](imagenes/golpe_straight.gif)

*JAB, UPPER and STRAIGHT, low and high.*

**The punch goes out at the height of your guard, and it is stopped by having the guard at that same height** (`misma_altura`, 0x69D1). In other words, hit where the other is not covered.

![guarding](imagenes/se_cubre.gif)

*Guarding through a whole charge.*

## What each one takes away

Energy is the bar, from 0 to 127. This is what each punch takes in the first round (0x4F18):

| Level | JAB | UPPER and STRAIGHT | The rival's |
|---|---|---|---|
| 1 and 2 | 4 | 6 | 6 |
| 3 and 4 | 4 | 5 | 5 |
| 5 | 4 | 5 | 5, and **9 for the UPPER** |

- **Against the computer, from the second round on they hit harder.** The number of the round is added to both boxers' UPPERs and STRAIGHTs: in the eighth, a 6 takes 14. The JAB always takes 4.
- **The STRAIGHT reaches further** than the other two.
- **Missing is tiring**: 2 of energy for the JAB and 4 for the others.

## To knock the other down

Two things are needed at once: that the other has **less than 40 of energy** left and **no stamina**. Stamina is another count, from 0 to 12, which is not shown anywhere. Punches empty it and it refills at once, so you have to keep hitting.

## The count

![the rival gets up](imagenes/se_levanta_el_rival.gif) ![you get up](imagenes/se_levanta_el_jugador.gif)

On falling, lots are drawn for the number at which the boxer gets up. **With 32 or more of energy he always does.** With less, he stays down 11% of the time. Pressing keys is no use (0x4C81).

## How to win

| | |
|---|---|
| ![K.O.](imagenes/ko_y_pinguino.gif) | **By K.O.**: the other does not get up |
| ![three falls](imagenes/tres_caidas.gif) | **By three falls** in the same round |
| ![on points](imagenes/gana_a_los_puntos.gif) | **On points**, after eight rounds |

![a break](imagenes/descanso_y_puntos.gif)

*The points for the round appear among the crowd.*

Each round is 10 points for each boxer. 2 are taken away for each extra fall, and 1 for ending much more tired than the other (`apunta_el_asalto`, 0x4D01).

![a draw](imagenes/empate.gif) ![two players](imagenes/gana_dos_jugadores.gif)

*A draw, and a win with two players.*

![losing by K.O.](imagenes/pierde_por_ko.gif) ![losing by three falls](imagenes/pierde_por_tres_caidas.gif) ![losing on points](imagenes/pierde_a_los_puntos.gif)

*And the three ways of losing.*

**There is no ending**: whoever wins, you go back to the title. No championship, no next level, no high scores.
