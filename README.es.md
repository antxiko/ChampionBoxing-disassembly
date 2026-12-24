# Champion Boxing - desensamblado comentado

*(Also [in English](README.md).)*

El desensamblado comentado de **Champion Boxing** (Sega / Pony Canyon, 1985) para MSX, un cartucho de 32 KB.

- **100 %** del binario explicado: 9.589 bytes de código y 23.179 de datos con nombre; ni un byte sin asignar.
- **50,1 %** de las instrucciones comentadas, 494 rutinas y etiquetas.
- El listado reensambla en el volcado **byte a byte** (`make verify`).
- Lo que quita cada golpe y cómo se tumba al otro: [EL JUEGO](docs/es/EL-JUEGO.md). Cómo decide el ordenador, nivel a nivel: [EL RIVAL](docs/es/EL-RIVAL.md).
- El empate seguro, la instrucción que falta y el pingüino: [SECRETOS Y FALLOS](docs/es/SECRETOS-Y-FALLOS.md).
- Cada imagen y cada sonido sale de leer la ROM o de ejecutarla en un MSX emulado por nosotros.

La web: <https://antxiko.github.io/ChampionBoxing-disassembly/es/>
(en inglés: <https://antxiko.github.io/ChampionBoxing-disassembly/>).

## Rehacerlo

La imagen del original no se distribuye. Pon la tuya en la raíz como `championboxing.rom` (sha1 `39cb046a...`) y ejecuta `make`. Los detalles están en [POR DENTRO](docs/es/POR-DENTRO.md).

## Legal

El juego es de sus titulares. La licencia de `LICENSE` cubre solo las herramientas, los comentarios, el análisis y la documentación. Lee [AVISO-LEGAL.md](AVISO-LEGAL.md).
