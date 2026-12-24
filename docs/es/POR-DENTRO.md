# Por dentro

## Rehacer la ROM

La imagen no se distribuye. Con la tuya en la raíz como `championboxing.rom` (32.768 bytes, sha1 `39cb046a9b6b6ef4e769cdc6fdf36b274cd44039`):

    make comprueba    # el sha256 del volcado
    make              # trazado, listado, reensamblado byte a byte y comprobaciones
    make test         # las pruebas (las del juego necesitan gcc y una BIOS de MSX)
    make imagenes     # las imágenes de la web (necesita PIL)
    make gif          # los GIF
    make musica       # los MP3 (necesita lameenc)
    make web          # las páginas, con Jekyll

## Las cifras

| | |
|---|---|
| bytes del cartucho | 32.768 |
| de ellos, código | 9.589 |
| y datos, con nombre | 23.179 |
| bytes sin identificar | 0 |
| instrucciones | 4.235 |
| instrucciones comentadas | 2.121 (50,1 %) |
| rutinas y etiquetas | 494 |

Catorce combates jugados con las teclas, 231.751 cuadros, pintados desde la ROM y comparados con la memoria de vídeo del cartucho ejecutado: 0 bytes distintos. Todo está medido en nuestro emulador, no en un MSX.

## Un interruptor para cada rutina

Cada parte del juego tiene **una marca que la enciende o la apaga** (0xE200). Pasar de la pelea al descanso, o a la cuenta, es solo cambiar marcas (`reparte`, 0x4342).

## Los boxeadores no caben

Son grandes, y todos sus dibujos no caben a la vez en la memoria de vídeo. Así que **cada golpe carga los suyos en el momento de salir** (0x64C6). Mientras se cargan, el boxeador desaparece un cuadro: es el parpadeo que se ve al pegar.

El guante que sale despedido no es parte del dibujo, sino que va en sprites encima.

## Un segundo que no lo es

Los segundos del marcador son 48 cuadros, ocho décimas en un MSX de 60 Hz. Los 90 de un asalto se pasan en 72.

## Lo que comparte con Bank Panic

El motor de sonido es el mismo que el de [Bank Panic](https://antxiko.github.io/BankPanic-disassembly/es/), la otra versión de Sega para MSX del mismo año: 309 bytes idénticos en 11 trozos, con la tabla de notas entera (0x5E0A).

## La memoria

| Zona | Qué hay |
|---|---|
| 0x4010-0x58F7 | las reglas del combate, el rival y la pantalla |
| 0x58F8-0x6396 | el motor de sonido y las músicas |
| 0x6397-0x6CD6 | los golpes, los mandos, el título y el menú |
| 0x6CD7-0x6D93 | los textos |
| 0x6D94-0xB173 | los dibujos y los colores |
| 0xB174-0xB76A | cómo se monta cada figura |
| 0xB76B-0xBF2A | los sprites |
