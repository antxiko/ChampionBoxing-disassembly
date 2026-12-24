#!/usr/bin/env python3
"""Las partidas de las que salen los GIF. Se juegan con las teclas (tools/jugador.py) y se pintan desde la ROM (tools/espejo.py), que compara
su VRAM con la del cartucho en cada cuadro; las escenas son trozos de esas partidas, a su velocidad.

    escenas.py <carpeta>
"""
import os
import pickle
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import maquina as M  # noqa: E402
from espejo import CUADROS, Espejo  # noqa: E402
from jugador import Jugador  # noqa: E402

CUADRO = 100 * M.CICLOS_CUADRO / 3579545.0                             # centesimas por cuadro
CADA = 3                                                               # de cada tres cuadros, uno al GIF
SONIDO, FINAL = 0xE302, 0xE219

# nombre: nivel (0, dos jugadores), cuadros de espera en el titulo, como juega
PARTIDAS = {"ko": (1, 130, {}), "tres_caidas": (1, 0, {}), "empate": (1, 3, {"pega": False}), "puntos": (1, 0, {"por_asalto": 14}),
            "pierde_ko": (5, 0, {"pega": False, "cubre": False}), "pierde": (1, 3, {"pega": False, "cubre": False}),
            "pierde_puntos": (3, 0, {"pega": False, "cae": 1}), "jab": (5, 30, {"golpes": (0,), "cada": 1}), "nivel5": (5, 30, {"golpes": (1,), "cada": 1}),
            "dos": (0, 40, {"golpes": (0, 1, 2), "cada": 1})}


class Grabadora:
    def __init__(self, guarda=True):
        self.m = m = M.Maquina()
        m.enciende()
        self.e, self.t, self.cuadros, self.sucesos, self.guarda, self.ant = Espejo(m), 0, [], [], guarda, None
        self.e.al_cuadro = self.al

    def al(self, e):
        m = self.m.mem
        if self.guarda and self.t % CADA == 0:
            self.cuadros.append((self.m.cuadro, zlib.compress(e.p.imagen(), 1)))
        k = {"asalto": m[M.ASALTO], "caidas": (m[M.CAIDAS_1], m[M.CAIDAS_2]), "suelo": (m[M.ESTADO_1] & 3, m[M.ESTADO_2] & 3), "final": m[FINAL] & 0x5E,
             "tocado": (m[M.TOCADO_1] > 28, m[M.TOCADO_2] > 28), "golpe": (m[M.QUEDA_1] > 0, m[M.QUEDA_2] > 0), "modo": m[M.MODO], "tromba": m[M.TROMBA] > 0,
             "puntos": (m[M.PUNTOS_1], m[M.PUNTOS_2]), "cuenta": m[M.CUENTA]}
        if self.ant:
            for n, v in k.items():
                if v != self.ant[n]:
                    self.sucesos.append((self.m.cuadro, n, v, m[M.GOLPE_1], m[M.GOLPE_2], m[M.ESTADO_1] >> 7, m[M.ESTADO_2] >> 7, m[M.ENERGIA_1], m[M.ENERGIA_2], m[M.TIEMPO]))
        self.ant = k
        self.t += 1

    def sigue(self, n):
        self.e.cuadros(n)

    def marca(self, n):
        self.sucesos.append((self.m.cuadro, n))

    def empieza(self, nivel, espera):
        m, e = self.m, self.e
        self.sigue(30 + espera)
        m.pulsa("1" if nivel else "2")
        if nivel:
            assert e.hasta(0x6BD3)
            m.pulsa()
            self.sigue(20)
            for _ in range(nivel - 1):
                m.pulsa("abajo")
                self.sigue(6)
                m.pulsa()
                self.sigue(12)
            m.pulsa("espacio")
        assert e.hasta(0x411F)
        m.pulsa()

    def pelea(self, *jugadores, tope=45000):
        """Hasta que el juego vuelve a la presentacion."""
        for _ in range(tope):
            r = self.e.hasta(0x411F, 0x4010, tope=300)
            assert r is not None
            if r == 0x4010:
                return True
            self.m.pulsa(*[t for j in jugadores for t in j.teclas()])
        return False


def demostracion(g):
    """Sin tocar nada: el titulo, el combate de muestra y otra vez el titulo."""
    g.sigue(20)
    while not (g.m.mem[M.TIEMPO] == 90 and g.t > 600):
        g.sigue(1)
    g.sigue(120)


def menu(g):
    """La flecha por los cinco niveles, y da la vuelta por abajo y por arriba."""
    g.sigue(30)
    g.m.pulsa("1")
    assert g.e.hasta(0x6BD3)
    g.m.pulsa()
    g.marca("menu")
    g.sigue(40)
    for t in ["abajo"] * 5 + ["arriba", "arriba"]:
        g.m.pulsa(t)
        g.sigue(6)
        g.m.pulsa()
        g.sigue(24)
    g.marca("fin")


def golpes(g):
    """Dos jugadores, cada uno en su rincon: los tres golpes, por abajo y por arriba, a la vez."""
    g.empieza(0, 30)
    while g.m.mem[M.MODO] & 4:
        g.sigue(1)
    for i in range(3):
        g.sigue(10)
        g.marca("golpe_%d" % i)
        for a, b in (("abajo", "x"), ("arriba", "e")):
            g.m.pulsa(a, b)
            g.sigue(12)
            g.m.pulsa(a, b, "espacio", "tab")
            g.sigue(4)
            g.m.pulsa(a, b)
            g.sigue(44)
        g.marca("ya_%d" % i)
        g.m.pulsa("graph", "ctrl")
        g.sigue(4)
        g.m.pulsa()


def pausa(g):
    g.empieza(1, 60)
    while g.m.mem[M.MODO] & 4:
        g.sigue(1)
    g.sigue(60)
    g.marca("pausa")
    g.sigue(40)
    for n in (150, 60):
        g.m.pulsa("stop")
        g.sigue(5)
        g.m.pulsa()
        g.sigue(n)
    g.marca("fin")


GUIONES = {"demostracion": demostracion, "menu": menu, "golpes": golpes, "pausa": pausa}


def juega(nombre, guarda=True):
    if nombre in GUIONES:
        g = Grabadora(guarda)
        GUIONES[nombre](g)
        return g
    nivel, espera, como = PARTIDAS[nombre]
    g = Grabadora(guarda)
    g.empieza(nivel, espera)
    js = [Jugador(g.m, **como)] + ([Jugador(g.m, lado=2, **como)] if not nivel else [])
    assert g.pelea(*js)
    return g


def partida(nombre):
    f = os.path.join(M.RAIZ, "work", "partida_%s.pkl" % nombre)
    if not os.path.exists(f):
        g = juega(nombre)
        with open(f, "wb") as h:
            pickle.dump((g.cuadros, g.sucesos, g.e.mirados, g.e.distintos), h)
    with open(f, "rb") as h:
        return pickle.load(h)


# ---------------------------------------------------------------- las escenas
def cuando(n, que, valor=None, vez=0, desde=0):
    """El cuadro del suceso numero `vez` de esa clase (y de ese valor)."""
    return [x[0] for x in partida(n)[1] if x[1] == que and x[0] >= desde and (valor is None or x[2] == valor)][vez]


def tramo(n, a, b):
    return [(t, zlib.decompress(p)) for t, p in partida(n)[0] if a <= t <= b]


def gif(ruta, cuadros, final=80, escala=2, caja=None):
    """Cuadros seguidos iguales se juntan; el tiempo se redondea acumulado, no cuadro a cuadro."""
    if caja:                                                           # columnas y filas de 8 puntos: x, y, ancho, alto
        x, y, w, h = (8 * k for k in caja)
        cuadros = [(t, b"".join(p[256 * f + x:256 * f + x + w] for f in range(y, y + h))) for t, p in cuadros]
    else:
        w, h = 256, 192
    juntos = []
    for t, p in cuadros:
        if not juntos or juntos[-1][1] != p:
            juntos.append((t, p))
    t0 = juntos[0][0]
    marcas = [round((t - t0) * CUADRO) for t, _ in juntos] + [round((cuadros[-1][0] - t0) * CUADRO) + final]
    ims = [M.imagen(p, w).resize((w * escala, h * escala), 0) for _, p in juntos]
    ims[0].save(ruta, save_all=True, append_images=ims[1:], duration=[10 * (b - a) for a, b in zip(marcas, marcas[1:])], loop=0, disposal=1)
    return len(ims), marcas[-1] / 100


def escenas():
    """nombre: (partida, primer cuadro, ultimo)"""
    c, fin = cuando, 10 ** 9
    demo, pelea = c("demostracion", "suelo", (1, 0)), c("demostracion", "golpe")
    abajo = {n: c(n, "suelo", v) for n, v in (("ko", (0, 1)), ("tres_caidas", (0, 1)), ("pierde_ko", (1, 0)), ("pierde", (1, 0)))}
    otra = c("ko", "suelo", (0, 0))
    o = {"presentacion": ("demostracion", 0, pelea - 60), "demostracion": ("demostracion", demo - 700, fin), "elige_nivel": ("menu", c("menu", "menu"), fin),
         "antes_del_combate": ("ko", c("ko", "modo", 0x26) - 30, c("ko", "modo", 0x22) + 60), "partida": ("tres_caidas", c("tres_caidas", "modo", 0x22), c("tres_caidas", "modo", 0x22) + 1500),
         "descanso_y_puntos": ("nivel5", c("nivel5", "asalto", 2) - 60, c("nivel5", "modo", 2) + 60), "pausa": ("pausa", c("pausa", "pausa"), fin),
         "se_levanta_el_rival": ("ko", abajo["ko"] - 90, otra + 40), "se_levanta_el_jugador": ("pierde", abajo["pierde"] - 90, c("pierde", "suelo", (0, 0)) + 40),
         "ko_y_pinguino": ("ko", c("ko", "suelo", (0, 1), 2) - 60, fin), "pierde_por_ko": ("pierde_ko", abajo["pierde_ko"] - 60, fin),
         "tres_caidas": ("tres_caidas", c("tres_caidas", "suelo", (0, 1), 2) - 90, fin), "pierde_por_tres_caidas": ("pierde", c("pierde", "final") - 180, c("pierde", "final") + 400),
         "empate": ("empate", c("empate", "final") - 120, fin), "gana_a_los_puntos": ("puntos", c("puntos", "final") - 120, c("puntos", "final") + 420),
         "pierde_a_los_puntos": ("pierde_puntos", c("pierde_puntos", "final") - 120, c("pierde_puntos", "final") + 420),
         "se_cubre": ("empate", 860, 1200), "gana_dos_jugadores": ("dos", c("dos", "final") - 300, c("dos", "final") + 420),
         "solo_jab_en_el_nivel_5": ("jab", c("jab", "final") - 1000, c("jab", "final") + 60)}
    o["publico"] = ("ko", abajo["ko"] - 200, abajo["ko"] + 200, (0, 2, 32, 6), 2)
    o["campana"] = ("ko", c("ko", "modo", 0x22) - 90, c("ko", "modo", 0x22) + 10, (12, 19, 8, 4), 5)
    for i, n in enumerate(("jab", "upper", "straight")):
        o["golpe_" + n] = ("golpes", c("golpes", "golpe_%d" % i), c("golpes", "ya_%d" % i))
    return o


def main(c, *cuales):
    os.makedirs(c, exist_ok=True)
    for n, x in escenas().items():
        if cuales and n not in cuales:
            continue
        k = gif(os.path.join(c, n + ".gif"), tramo(*x[:3]), escala=x[4] if x[3:] else 2, caja=x[3] if x[3:] else None)
        print("%-26s %-14s %6d-%-6d %4d imagenes %6.1f s %8d bytes" % (n, *x[:2], min(x[2], 10 ** 6), *k, os.path.getsize(os.path.join(c, n + ".gif"))), flush=True)
    for n, (g, t) in {"pantalla_menu": ("menu", cuando("menu", "menu") + 100), "pantalla_combate": ("tres_caidas", cuando("tres_caidas", "tocado", (False, True)) + 3)}.items():
        if not cuales or n in cuales:
            M.imagen([p for _, p in tramo(g, t, t + 200)][0]).resize((512, 384), 0).save(os.path.join(c, n + ".png"), optimize=True)
    if not cuales or "pantalla_basura" in cuales:
        basura().resize((512, 384), 0).save(os.path.join(c, "pantalla_basura.png"), optimize=True)


def basura():
    """El arbitro pintado con el puntero a cero (0x5617): el cuadro en que la VRAM recibe un trozo de la BIOS."""
    nivel, espera, como = PARTIDAS["ko"]
    g = Grabadora(False)
    g.empieza(nivel, espera)
    j = Jugador(g.m, **como)
    while not g.e.de_la_bios:
        assert g.e.hasta(0x411F, tope=300)
        g.m.pulsa(*j.teclas())
    return M.imagen(g.e.p.imagen())


if __name__ == "__main__":
    main(*sys.argv[1:])
