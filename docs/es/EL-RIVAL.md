# El rival

**El ordenador también pulsa teclas.** Rellena en cada cuadro el mismo dato que el mando del jugador 2, y a partir de ahí las reglas son las mismas para los dos (`rival`, 0x4D7A). El boxeador es siempre el mismo: lo que cambia con el nivel son 26 ajustes.

## Lo que cambia

Los números son sobre 256: 128 es la mitad de las veces.

| | Nivel 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| lo que dura su golpe, en cuadros | 56 | 38 | 34 | 32 | **28** |
| pega por donde no te tapas | 128 | 192 | 192 | 128 | 192 |
| se lanza a por ti, cada segundo | 32 | 32 | 48 | 28 | 29 |
| escoge JAB | 95 | 35 | 55 | 25 | 25 |
| escoge UPPER | 80 | 110 | 100 | 130 | 40 |
| escoge STRAIGHT | 80 | 110 | 100 | 100 | **190** |
| se cubre del JAB | 128 | 128 | 128 | 144 | 160 |
| se cubre del UPPER | 128 | 144 | 176 | 184 | 192 |
| se cubre del STRAIGHT | 128 | 144 | 160 | 192 | 192 |

Lo que más se nota es la primera fila: los golpes del jugador duran siempre 40 cuadros, así que **en el nivel 1 el rival es más lento que tú, y desde el 2, más rápido**.

## Aprende

Cada vez que ve venir un golpe sube un poco lo que se cubre **de ese golpe**. Al cambiar de asalto lo olvida todo.

No le da tiempo a mucho: usando solo el JAB en el nivel 5, subió entre 4 y 37 puntos por asalto.

## ¿Cuánto cuesta ganarle?

![solo JAB en el nivel 5](../imagenes/solo_jab_en_el_nivel_5.gif)

*El nivel 5, ganado usando solo el JAB.*

Nuestro programa jugó doce combates de cada clase en el nivel 5:

| Solo con | Ganados de 12 |
|---|---|
| JAB | 11 |
| UPPER | 10 |
| STRAIGHT | 11 |
| los tres por turno | 10 |

En el nivel 1 ganó los 48. Pero es un programa que ve la guardia del rival y no se equivoca: **mide al rival, no lo que le costaría a una persona**.
