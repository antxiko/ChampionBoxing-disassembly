# Secretos y fallos

## El pingüino

![el pingüino](../imagenes/ko_y_pinguino.gif)

Quien gana al ordenador **por la cuenta de diez** ve cruzar la pantalla a un pingüino rojo, que saca un cartel de K.O. (`pinguino`, 0x5094). Por tres caídas o a los puntos no sale.

Se parece al de *Pengo*, otro juego de Sega. Es suposición nuestra.

## El empate seguro

Con la guardia siempre a la altura de la del rival **no entra ningún golpe**, en ningún nivel. Son ocho asaltos, 80 puntos a 80 y la energía entera. Lo hemos jugado en los cinco.

## Una instrucción que falta

Quien ve venir un golpe ya no puede moverse ni cubrirse: queda clavado, si está a tiro. La rutina está escrita dos veces, una para cada boxeador, y **en la del jugador 1 falta leer la distancia** (0x43CB).

Por eso al jugador 1 lo clava un STRAIGHT **aunque se lo tiren desde la otra punta del ring**, y un JAB o un UPPER no lo clavan nunca, ni de cerca.

## El aguante que se rellena de golpe

El aguante debería recuperarse poco a poco. Pero el programa **mira la energía donde iba el aguante** (0x5815), y con 13 o más de energía lo rellena entero cada segundo.

De ahí que tumbar a alguien cueste tanto: hay que quitárselo todo entre un segundo y el siguiente.

## Un fogonazo de basura

![la basura](../imagenes/pantalla_basura.png)

En la primera caída de un combate, a veces salen **dos cuadros con un trozo de basura en el sitio del árbitro**. El programa lo pinta un cuadro antes de saber qué postura toca, y coge 40 bytes del principio de la BIOS (0x5617).

## Si pegan los dos a la vez, gana el 1

Los golpes se miran por orden: primero el del boxeador 1, que borra el del 2 (0x6A29). Con dos jugadores, **el primero tiene esa ventaja**.

Por eso no puede haber una doble caída. El programa la tiene prevista (0x4B02), pero nunca llega a ella, y además está mal escrita.

## Lo que sobra

![las piernas sin usar](../imagenes/piernas_sin_usar.png)

*El JAB como sale, y con otras piernas que están en la ROM y no usa nadie (0x8414).*

Tampoco se usan el texto «ROUND» ni un apunte de qué golpes da el jugador y en qué orden, que nadie lee (0x4EDD).

## Un volcado dañado

![el volcado malo](../imagenes/volcado_bettermsx.png)

*El JAB y el UPPER, cada uno primero como es y luego como sale en ese volcado.*

El marcado **[BetterMSX]** tiene 27 bytes cambiados, todos en dibujos: el boxeador pierde un ojo y se le rompe el cinturón.

## Cosas menores

- **El título desaparece**: los colores salen a suertes, y uno de los dieciséis es negro sobre negro (0x48A1).
- **En la demostración pegan el doble**, para que haya caídas pronto (0x4742).
- **El rival puede olvidar de golpe**: si aprende demasiado, la cuenta pasa de 255 a 0 y deja de cubrirse de ese golpe (0x4E1C). Solo lo hemos visto poniendo el número a mano.
