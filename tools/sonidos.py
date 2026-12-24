#!/usr/bin/env python3
"""Las musicas y los sonidos, sacados ejecutando el motor del cartucho: se deja el numero en 0xE302 y se llama a 0x58F8 sesenta veces por
segundo. Lo que escribe en el PSG va a tools/psg_sintesis.py.

Uso: sonidos.py <carpeta_mp3>
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import formatos as F  # noqa: E402
from bios import Msx  # noqa: E402

PIEZAS = [("musica_antes_del_combate", 0x81), ("musica_victoria", 0x82), ("fx_uno_de_la_cuenta", 0x85), ("musica_derrota", 0x8B), ("fx_campana", 0x83),
          ("fx_segundo_y_menu", 0x84), ("fx_jab_1", 0x86), ("fx_upper_1", 0x8D), ("fx_straight_1", 0x8C), ("fx_jab_2", 0x87), ("fx_upper_2", 0x8F),
          ("fx_straight_2", 0x8E), ("fx_tocado_1", 0x89), ("fx_tocado_2", 0x88), ("fx_publico", 0x8A)]
MOTOR, PEDIDO, VOCES, FICHA = 0x58F8, 0xE302, 0xE310, 0x1C


class Motor(Msx):
    def __init__(self):
        super().__init__(F.ROM, 0x4000)
        self.escr = []
        self.llama(MOTOR)

    def _bios(self):
        if self.pc == 0x0093:
            self.escr.append((self.a & 15, self.e))
        super()._bios()

    def cuadro(self):
        self.escr = []
        self.llama(MOTOR)
        return self.escr


def captura(n):
    """(cuadros, cuadro al que vuelve o None)."""
    m = Motor()
    m.mem[PEDIDO] = n
    out, vistos = [], {}
    while True:
        out.append(m.cuadro())
        if not any(m.mem[VOCES + FICHA * v] & 0x80 for v in range(8)):
            return out, None
        e = bytes(m.mem[0xE300:0xE3F0])
        if e in vistos:
            return out, vistos[e]
        vistos[e] = len(out)
        assert len(out) < 20000


def mp3s(carpeta):
    import psg_sintesis as ps
    os.makedirs(carpeta, exist_ok=True)
    for n, d in PIEZAS:
        c, vuelta = captura(d)
        assert not ps.sonido_mudo(c), n
        print("%-26s 0x%02X %5d cuadros, %.1f s%s" % (n, d, len(c), len(c) / 60, "" if vuelta is None else ", vuelve al %d" % vuelta), flush=True)
        c, k = ps.desarrolla(c, vuelta)
        ps.a_mp3(ps.sintetiza(c + [[]] * (0 if k else 12), 60, {7: 0xB8}), os.path.join(carpeta, n + ".mp3"), k)


if __name__ == "__main__":
    mp3s(sys.argv[1] if len(sys.argv) > 1 else "work/web")
