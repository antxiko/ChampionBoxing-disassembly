#!/usr/bin/env python3
"""Un combate pintado desde la ROM: el cartucho corre en nuestra maquina y, cada vez que va a escribir en la pantalla, se para; aqui se
repite con los datos de la ROM en otra VRAM. Las dos se comparan en cada cuadro: `distintos` cuenta los bytes que no coinciden.

    e = Espejo(m); e.hasta(dir); e.cuadros(n); im = e.p.imagen()
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402
import maquina as M  # noqa: E402
from pinta import Pintor  # noqa: E402

CUADROS = (0x411F, 0x42B7, 0x6C03)                                     # la vuelta de cada uno de los tres bucles


class Espejo:
    def __init__(self, m):
        self.m, self.p, self.distintos, self.mirados, self.al_cuadro = m, Pintor(), 0, 0, None
        self.de_la_bios = 0
        self.p.v[:], self.p.r[:] = bytes(m.vram), bytes(m.vr)          # como la deja la BIOS
        self.q = {0x5203: self.copia, 0x0056: self.llena, 0x0047: self.registro, 0x0041: self.apaga, 0x0044: self.enciende}

    def hasta(self, *dirs, tope=20000):
        """Corre pintando hasta una de esas direcciones."""
        m, para = self.m, tuple(self.q) + CUADROS + tuple(d for d in dirs if d not in self.q)
        fin = m.cuadro + tope
        while m.cuadro < fin:
            d = m.hasta(*para, tope=fin - m.cuadro)
            if d is None:
                return None
            if d in self.q:
                self.q[d]()
            if d in CUADROS:
                self.compara()
                if self.al_cuadro:
                    self.al_cuadro(self)
            if d in dirs:
                return d
        return None

    def cuadros(self, n):
        for _ in range(n):
            assert self.hasta(*CUADROS)

    def compara(self):
        self.mirados += 1
        a, b = bytes(self.m.vram), bytes(self.p.v)
        if a != b:
            self.distintos += sum(x != y for x, y in zip(a, b))
        self.distintos += sum((x ^ y) & 0xDF for x, y in zip(bytes(self.m.vr), bytes(self.p.r))) and 1

    def copia(self):
        z = self.m.z
        d, n, dst = z.d << 8 | z.e, z.b << 8 | z.c, z.h << 8 | z.l
        if d < 0x4000:                                                 # 0x5617: un puntero a cero lee la BIOS
            self.de_la_bios += 1
        self.p.pon(dst, F.B(d, n) if 0x4000 <= d < 0xC000 else self.m.bios[d:d + n] if d < 0x4000 else bytes(self.m.mem[d:d + n]))

    def llena(self):
        z = self.m.z
        self.p.llena(z.h << 8 | z.l, z.b << 8 | z.c, z.a)

    def registro(self):
        self.p.r[self.m.z.c & 7] = self.m.z.b

    def apaga(self):
        self.p.r[1] &= ~0x40

    def enciende(self):
        self.p.r[1] |= 0x40


def arranca(rom=None):
    m = M.Maquina(rom)
    m.enciende()
    return Espejo(m)
