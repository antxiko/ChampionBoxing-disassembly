#!/usr/bin/env python3
"""Las pantallas de Champion Boxing dibujadas desde la ROM: cada metodo hace lo que la rutina de esa direccion y pinta en una VRAM propia.

El cartucho no se ejecuta aqui. Quien llama da lo que en el juego son variables (donde esta cada boxeador, con que guardia, que golpe).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402

B, b, W = F.B, F.b, F.W
NOMBRES = 0x3800
BUSTOS = {(1, 1, 0): 0xB21C, (1, 1, 1): 0xB23C, (1, 0, 0): 0xB25C, (1, 0, 1): 0xB27C,          # (jugador, guardia baja, paso)
          (2, 1, 0): 0xB29C, (2, 1, 1): 0xB2BC, (2, 0, 0): 0xB2DC, (2, 0, 1): 0xB2FC}
ARBITRO = {"nada": 0xB4C6, "brazos_abajo": 0xB4EE, "brazos_arriba": 0xB516, "grita": 0xB53E, "arriba_derecho": 0xB566, "arriba_izquierdo": 0xB58E}


class Pintor:
    def __init__(self):
        self.v = bytearray(0x4000)
        self.r = bytearray(F.REGISTROS)
        self.r[1] |= 0x40
        self.sprites = bytearray(0x20)

    # ------------------------------------------------------------ lo basico
    def pon(self, d, datos):
        for i, x in enumerate(datos):
            self.v[d + i & 0x3FFF] = x

    def llena(self, d, n, x):
        self.pon(d, bytes([x]) * n)

    def bloque(self, dst, d, filas, cols):
        """0x520E"""
        for i in range(filas):
            self.pon(dst + 32 * i, B(d + cols * i, cols))

    def en(self, fila, col, d, filas, cols):
        self.bloque(NOMBRES + 32 * fila + col, d, filas, cols)

    # ------------------------------------------------------------ juegos de graficos
    def borra(self):
        """0x5221"""
        self.llena(0x3B00, 0x80, 0xF0)
        self.llena(0x3800, 0x300, 0x2F)

    def letras(self):
        """0x536A: los mismos 185 caracteres en los tres tercios"""
        for t in (0, 0x0800, 0x1000):
            self.pon(t, B(0x6D94, 0x05C8))
            self.llena(0x2000 + t, 0x180, 0xF0)
            self.llena(0x2180 + t, 0xF8, 0x6F)
            self.pon(0x2278 + t, B(0x91B4, 0x168))
        self.llena(0x23E0, 0xD0, 0x40)
        self.llena(0x24B0, 0x118, 0x90)

    def figuras(self):
        """0x5433"""
        self.pon(0x1800, B(0xB76B, 0x07C0))

    def ring(self):
        """0x53EB: el ring y los boxeadores de pie, en el tercio de en medio"""
        self.pon(0x0800, B(0x735C, 0x600))
        self.pon(0x2800, B(0x931C, 0x600))

    def caidos(self):
        """0x5403"""
        self.pon(0x0988, B(0x795C, 0x478))
        self.pon(0x2988, B(0x991C, 0x478))

    def ganadores(self):
        """0x541B"""
        self.pon(0x0988, B(0x7DD4, 0x200))
        self.pon(0x2988, B(0x9D94, 0x200))

    # ------------------------------------------------------------ el decorado
    def marcador(self):
        self.pon(0x3800, B(0xB64B, 0x20))
        self.llena(0x3820, 0xE0, 0x2F)

    def lona(self):
        """0x5463"""
        self.pon(0x3900, B(0xB66B, 0x100))

    def suelo(self):
        self.llena(0x3A00, 0x60, 0x57)
        self.llena(0x3A60, 0xA0, 0x58)

    def publico(self, cuales=(0,) * 16):
        """0x5689: dos filas de ocho grupos de tres filas por cuatro; cada uno tiene dos dibujos"""
        for i, c in enumerate(cuales):
            self.en(2 + 3 * (i // 8), 4 * (i % 8), 0xB4AE + 12 * c, 3, 4)

    def cartel(self, fila, col, n):
        """0x5562: un numero del 1 al 10, de dos por dos"""
        self.en(fila, col, 0xB174 + 4 * (n - 1), 2, 2)

    def cifras(self, d, n):
        """0x54E2"""
        t = [n // 100, n // 10 % 10, n % 10]
        for i in (0, 1):
            if t[i]:
                break
            t[i] = 0x2F
        self.pon(d, t)

    def reloj(self, segundos):
        """0x5485"""
        self.pon(0x3834, [segundos // 60, 0x2C, segundos % 60 // 10, segundos % 60 % 10])

    def golpe_elegido(self, jugador, g):
        """0x54A5"""
        self.pon((0x3A84, 0x3A94)[jugador - 1], B(0x6D35 + 8 * g, 8))

    def energia(self, jugador, e):
        """0x517E: la barra son hasta ocho casillas; la ultima se dibuja a medida. Azul por encima de 0x50, amarilla hasta 0x50 y roja hasta 0x20"""
        lleno = 0x0A + 2 * (jugador - 1)
        color = 0x80 if e <= 0x20 else 0xB0 if e <= 0x50 else 0x40
        self.llena(0x3000 + 8 * lleno, 16, color)
        n = e + 1 >> 1
        fila = [0x2F] * 8
        for i in range(n >> 3):
            fila[i] = lleno
        if n & 7 or not n >> 3:
            fila[n >> 3] = lleno + 1
            self.llena(0x1000 + 8 * (lleno + 1), 8, ~(0xFF >> (n & 7)) & 0xFF)
        self.pon((0x3AA4, 0x3AB4)[jugador - 1], fila)

    def campana(self, d=0xB1A0):
        self.en(20, 13, d, 2, 6)

    def decorado(self):
        """0x536A, 0x53EB y 0x543F"""
        self.letras()
        self.figuras()
        self.ring()
        self.marcador()
        self.lona()
        self.suelo()

    # ------------------------------------------------------------ los boxeadores
    def busto(self, jugador, x, baja=1, paso=0):
        """0x4944: x va de dos en dos puntos y el dibujo, de ocho en ocho"""
        self.en(8, x >> 2, BUSTOS[jugador, baja, paso], 8, 4)

    def golpe(self, jugador, x, g, arriba, fase):
        """0x64C6 y 0x6694: los dibujos del golpe van a los caracteres 0xC0 (0xE0 el segundo) y los guantes, en sprites (0x529D)"""
        d, n, nombres = F.GOLPES[jugador, g, arriba, fase]
        base = 0x0E00 if jugador == 1 else 0x0F00
        self.pon(base, B(d, n))
        self.pon(base + 0x2000, B(d + F.COLOR[jugador], n))
        self.en(8, x >> 2, nombres, 8, 4)
        if g == 0 or fase == "m":                                      # el JAB lleva el guante desde que sale; los otros, desde la mitad
            self.guante(jugador, x, g, arriba)

    def guante(self, jugador, x, g, arriba):
        s = self.sprites
        s[:] = B(0x534A, 0x20)
        o = 0x10 * (jugador - 1)
        for i in range(4):
            s[o + 4 * i + 1] = (2 * x & 0xF8) + (0x20 if jugador == 1 else 0xF0) & 255
            s[o + 4 * i + 2] = 0x60 * (jugador - 1) + 0x30 * arriba + 0x10 * g + 4 * i
        self.pon(0x3B00, s)

    def encaja(self, jugador, x):
        """0x69ED y 0x6A0E"""
        d, n, nombres, c = F.ENCAJA[jugador]
        base = 0x0E00 if jugador == 1 else 0x0F00
        self.pon(base, B(d, n))
        self.pon(base + 0x2000, B(c, n))
        self.en(8, x >> 2, nombres, 8, 4)

    def postura(self, jugador, etapa, col):
        """0x556D: 0, tumbado; 1, de rodillas; 2, de pie"""
        t = 0x4CC9 + 0x12 * (jugador - 1) + 6 * etapa
        self.bloque(W(t + 4) + col, W(t + 2), b(t + 1), b(t))

    def arbitro(self, cual, col=13):
        self.en(8, col, ARBITRO[cual], 8, 5)

    def pinguino(self, x, paso):
        """0x5094: paso 0 o 1, andando; 2, de frente con el cartel, al doble de tamano"""
        y, d = (0x64, 0xE0) if paso == 2 else (0x74, (0xC0, 0xD0)[paso])
        s = [v for i, c in enumerate(B(0x5171 + 4 * i, 1)[0] for i in range(4)) for v in (y, x, d + 4 * i, c)]
        if paso == 2:
            s += [0x44, x - 12, 0xF0, 0x0F, 0x44, x - 12, 0xF4, 0x08]
            self.r[1] |= 1
        self.pon(0x3B00, s + [0xD0])

    def titulo(self, color=(4, 9)):
        """0x6B07 y 0x47C8"""
        self.letras()
        self.borra()
        self.llena(0x23E0, 0xD0, color[0] << 4)
        self.llena(0x24B0, 0x118, color[1] << 4)
        self.en(2, 7, 0xB5F6, 5, 17)
        for d, t, n in ((0x3965, 0x6CD7, 20), (0x39A5, 0x6CEB, 20), (0x3A63, 0x6CFF, 25), (0x3A81, 0x6D18, 29)):
            self.pon(d, B(t, n))

    def imagen(self, sprites=True):
        import ctypes as ct
        from maquina import biblioteca
        o = (ct.c_uint8 * (256 * 192))()
        biblioteca().pantalla_de(o, bytes(self.v), bytes(self.r), int(sprites))
        return bytes(o)
