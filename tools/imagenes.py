#!/usr/bin/env python3
"""Las laminas: lo que se dibuja solo con la ROM, sin ejecutar nada.     imagenes.py <carpeta>"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image  # noqa: E402

import formatos as F  # noqa: E402
from pinta import ARBITRO, Pintor  # noqa: E402
from vdp import PALETA  # noqa: E402

PAPEL = (236, 232, 220)


def pantalla(p, sprites=True):
    from maquina import imagen
    return imagen(p.imagen(sprites)).convert("RGB")


def base():
    p = Pintor()
    p.decorado()
    p.pon(0x3B00, [0xD0])
    return p


def recorte(p, col, fila, w, h):
    return pantalla(p).crop((col * 8, fila * 8, (col + w) * 8, (fila + h) * 8))


def junta(ims, sep=6, cols=0):
    cols = cols or len(ims)
    w, h = max(i.width for i in ims) + sep, max(i.height for i in ims) + sep
    o = Image.new("RGB", (cols * w + sep, (len(ims) + cols - 1) // cols * h + sep), PAPEL)
    for k, i in enumerate(ims):
        o.paste(i, (sep + k % cols * w, sep + k // cols * h))
    return o


def tiles(p, tercio, desde, n, cols=16):
    im = Image.new("RGB", (cols * 9 + 1, (n + cols - 1) // cols * 9 + 1), PAPEL)
    for t in range(n):
        for y in range(8):
            d = 0x800 * tercio + 8 * (desde + t) + y
            for x in range(8):
                k = p.v[0x2000 + d]
                im.putpixel((1 + t % cols * 9 + x, 1 + t // cols * 9 + y), PALETA[(k >> 4 if p.v[d] >> (7 - x) & 1 else k & 15) or 1])
    return im


def sprites16(datos, colores, cols=8):
    """Cada cuatro dibujos forman un guante: dos de alto y dos colores."""
    n = len(datos) // 32
    im = Image.new("RGB", (cols * 18 + 2, (n + cols - 1) // cols * 18 + 2), PAPEL)
    for s in range(n):
        for y in range(16):
            f = datos[32 * s + y] << 8 | datos[32 * s + 16 + y]
            for x in range(16):
                im.putpixel((2 + s % cols * 18 + x, 2 + s // cols * 18 + y), PALETA[colores(s) if f >> (15 - x) & 1 else 5])
    return im


def boxeador(j):
    x, c, ims = 0x28, 9, []
    for baja in (1, 0):
        for paso in (0, 1):
            p = base()
            p.busto(j, x, baja, paso)
            ims.append(recorte(p, c, 8, 6, 8))
    p = base()
    p.encaja(j, x)
    ims.append(recorte(p, c, 8, 6, 8))
    return ims


def golpes(j):
    x, ims = 0x28, []
    for g, fases in ((0, "f"), (1, "fm"), (2, "fm")):
        for arriba in (0, 1):
            for f in fases:
                p = base()
                p.golpe(j, x, g, arriba, f)
                ims.append(recorte(p, 9 if j == 1 else 7, 8, 8, 8))
    return ims


def caidos(j):
    ims = []
    for e in (0, 1, 2):
        p = base()
        p.caidos()
        p.postura(j, e, 10)
        ims.append(recorte(p, 9, 8, 10, 8))
    p = base()
    p.ganadores()
    p.en(8, 12, 0xB5B6 if j == 1 else 0xB5D6, 8, 4)
    return ims + [recorte(p, 9, 8, 10, 8)]


def guarda(carpeta, nombre, im, escala=3):
    im.resize((im.width * escala, im.height * escala), Image.NEAREST).convert("P", palette=Image.ADAPTIVE, colors=64).save(os.path.join(carpeta, nombre + ".png"), optimize=True)


def main(c):
    os.makedirs(c, exist_ok=True)
    for j in (1, 2):
        guarda(c, "boxeador_%d" % j, junta(boxeador(j)))
        guarda(c, "golpes_%d" % j, junta(golpes(j), cols=5))
        guarda(c, "caido_y_ganador_%d" % j, junta(caidos(j)))
    ims = []
    for a in ARBITRO:
        if a != "nada":
            p = base()
            p.arbitro(a)
            ims.append(recorte(p, 12, 8, 7, 8))
    guarda(c, "arbitro", junta(ims))
    ims = []
    for k in (0, 1):
        p = base()
        p.publico((k,) * 16)
        ims.append(recorte(p, 0, 2, 16, 6))
    guarda(c, "publico", junta(ims))
    ims = []
    for d in (0xB1A0, 0xB1AC, 0xB1B8):
        p = base()
        p.campana(d)
        ims.append(recorte(p, 12, 19, 8, 4))
    guarda(c, "campana", junta(ims))
    ims = []
    for n in range(1, 11):
        p = base()
        p.cartel(17, 15, n)
        ims.append(recorte(p, 14, 16, 4, 4))
    guarda(c, "numeros_de_la_cuenta", junta(ims))
    ims = []
    for e in (0x7F, 0x51, 0x50, 0x33, 0x21, 0x20, 0x13, 0x08):
        p = base()
        p.energia(1, e)
        p.golpe_elegido(1, len(ims) % 3)
        ims.append(recorte(p, 3, 20, 10, 2))
    guarda(c, "barras_de_energia", junta(ims, cols=4))
    ims = []
    for k in (0, 1, 2):
        p = base()
        p.pinguino(0x40, k)
        ims.append(recorte(p, 5, 7, 9, 10))
    guarda(c, "pinguino", junta(ims))
    # doce caracteres que no carga nadie, en el sitio de las piernas del JAB del 1
    a, b = base(), base()
    for p in (a, b):
        p.golpe(1, 0x28, 0, 0, "f")
    b.pon(0x0800 + 8 * 0x3D, F.B(0x8414, 0x60))
    b.pon(0x2800 + 8 * 0x3D, F.B(0xA3D4, 0x60))
    guarda(c, "piernas_sin_usar", junta([recorte(p, 9, 8, 8, 8) for p in (a, b)]))
    p = base()
    guarda(c, "ring_vacio", pantalla(p), 2)
    guarda(c, "letras", tiles(p, 0, 0, 0x30), 3)
    guarda(c, "guantes", sprites16(F.B(0xB76B, 48 * 32), lambda s: ((8, 8, 10, 10) if s < 24 else (1, 1, 6, 6))[s % 4], 12), 3)
    p = Pintor()
    p.titulo()
    guarda(c, "titulo", pantalla(p), 2)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "work/web")
