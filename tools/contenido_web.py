#!/usr/bin/env python3
"""EL CONTENIDO de la web de este juego: lo unico que es de este juego. Las cifras las comprueba tests/test_web.py."""

NOMBRE = 'Champion Boxing'
EDITOR = 'Sega'
ANIO = 1985
REPOSITORIO = 'https://github.com/antxiko/ChampionBoxing-disassembly'
SHA1 = '39cb046a9b6b6ef4e769cdc6fdf36b274cd44039'
TAM = 32768
CODIGO = 9589
DATOS = 23179
RUTINAS = 494
INSTRUCCIONES = 4235
COMENTARIOS = 2121


def densidad(idioma):
    """El porcentaje comentado, con la coma o el punto de cada idioma."""
    d = "%.1f" % (100.0 * COMENTARIOS / INSTRUCCIONES)
    return d.replace(".", ",") if idioma == "es" else d


PIE_LEGAL = {'es': '<em>Champion Boxing</em> es un juego de Sega de 1985 para MSX. Todos los derechos sobre el juego siguen siendo de sus '
       'titulares. Este trabajo es de preservaci&oacute;n, estudio y documentaci&oacute;n, y la imagen del original no se '
       'distribuye.',
 'en': '<em>Champion Boxing</em> is a 1985 Sega game for the MSX. All rights in the game remain with their holders. This is '
       'preservation, study and documentation work, and the image of the original is not distributed.'}

PORTADA = {'es': {'titulo': 'Champion Boxing - desensamblado comentado',
        'claim': 'Boxeo a ocho asaltos, contra el ordenador o contra otra persona. Aqu&iacute; est&aacute; <b>lo que quita cada '
                 'golpe</b> en cada nivel, y <b>c&oacute;mo decide el rival</b>, que aprende a cubrirse mientras pelea. Y sus '
                 'secretos: <b>cubrirse siempre acaba en empate</b>, a la rutina del jugador le falta una instrucci&oacute;n, y '
                 '<b>hay un ping&uuml;ino</b> para quien gane por K.O.',
        'ficha': ['Sega - <b>(c) 1984, 1985</b>',
                  'editado por <b>Pony Canyon</b>',
                  '<b>32 KB</b>',
                  '<b>MSX</b>',
                  'Volcado <b>39cb046a...</b>'],
        'aviso': '<b>Aqu&iacute; no hay capturas de otro emulador.</b> Cada imagen sale de <b>leer la ROM</b> o de '
                 '<b>ejecutarla</b> en un emulador nuestro, y las partidas est&aacute;n jugadas con las teclas.'},
 'en': {'titulo': 'Champion Boxing - commented disassembly',
        'claim': 'Boxing over eight rounds, against the computer or another person. Here is <b>what each punch takes away</b> at '
                 'each level, and <b>how the rival decides</b>, which learns to guard as it fights. And its secrets: <b>guarding '
                 "all the time ends in a draw</b>, the player's routine is missing an instruction, and <b>there is a penguin</b> "
                 'for whoever wins by K.O.',
        'ficha': ['Sega - <b>(c) 1984, 1985</b>',
                  'published by <b>Pony Canyon</b>',
                  '<b>32 KB</b>',
                  '<b>MSX</b>',
                  'Dump <b>39cb046a...</b>'],
        'aviso': '<b>There are no screenshots from another emulator here.</b> Every picture comes from <b>reading the ROM</b> or '
                 '<b>running it</b> on an emulator of ours, and the games are played with the keys.'}}

PAGINAS = [[('THE-GAME.html',
   'EL-JUEGO.html',
   'The game',
   'El juego',
   'the three punches, the count and the points',
   'los tres golpes, la cuenta y los puntos'),
  ('THE-RIVAL.html',
   'EL-RIVAL.html',
   'The rival',
   'El rival',
   'how it decides, learns and changes with the level',
   'c&oacute;mo decide, aprende y cambia con el nivel'),
  ('THE-PICTURES.html',
   'LOS-DIBUJOS.html',
   'The pictures',
   'Los dibujos',
   'both boxers in every pose, the referee and the crowd',
   'los dos boxeadores en todas las posturas, el &aacute;rbitro y el p&uacute;blico'),
  ('THE-SOUND.html',
   'EL-SONIDO.html',
   'The sound',
   'El sonido',
   'three tunes and twelve effects, in MP3',
   'tres m&uacute;sicas y doce efectos, en MP3'),
  ('THE-TEXTS.html',
   'LOS-TEXTOS.html',
   'The texts',
   'Los textos',
   'everything it says, translated, and who signs it',
   'todo lo que dice, traducido, y qui&eacute;n lo firma')],
 [('SECRETS-AND-BUGS.html',
   'SECRETOS-Y-FALLOS.html',
   'Secrets and bugs',
   'Secretos y fallos',
   'the sure draw, the missing instruction and a flash of rubbish',
   'el empate seguro, la instrucci&oacute;n que falta y un fogonazo de basura')],
 [('UNDER-THE-HOOD.html',
   'POR-DENTRO.html',
   'Under the hood',
   'Por dentro',
   'rebuilding the ROM, the marks and what it shares with Bank Panic',
   'rehacer la ROM, las marcas y lo que comparte con Bank Panic')]]

VIEJAS = {}

LOGOTIPO = 'titulo.png'
