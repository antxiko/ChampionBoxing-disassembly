"""Lo que se comprueba ejecutando el cartucho en tools/maquina.c con la BIOS de un MSX1 de verdad. Sin BIOS, falla."""
import os
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import escenas as S  # noqa: E402
import formatos as F  # noqa: E402
import maquina as M  # noqa: E402
from jugador import Jugador  # noqa: E402
from pinta import Pintor  # noqa: E402

VUELTA = 0x411F
QUIETO = {k: 0 for k in range(0xE282, 0xE287)}                         # los ajustes con los que el rival no pega ni acomete


def pelea(nivel=1, espera=30):
    """En pie, con el reloj en marcha."""
    g = S.Grabadora(False)
    g.empieza(nivel, espera)
    while g.m.mem[M.MODO] & 4:
        assert g.m.hasta(VUELTA) is not None
    return g.m


def pon(m, **v):
    for k, x in v.items():
        m.mem[getattr(M, k)] = x


def manso(m):
    for k, x in QUIETO.items():
        m.mem[k] = x
    for k in range(0xE296, 0xE29A):
        m.mem[k] = 0


def vueltas(m, n):
    for _ in range(n):
        assert m.hasta(VUELTA) is not None


def juntos(m):
    """A tiro, el jugador con la guardia alta y el rival con la baja."""
    pon(m, MANDO_1=0xFF, MANDO_2=0xFF, X1=0x20, X2=0x30, ESTADO_1=0x80, ESTADO_2=0, TOCADO_1=0, TOCADO_2=0, QUEDA_1=0, QUEDA_2=0)


class Cotejo(unittest.TestCase):
    def test_partidas_pintadas_desde_la_rom(self):
        """Cada cuadro, la VRAM del cartucho contra la que se pinta con los datos de la ROM."""
        for n, minimo in (("ko", 7000), ("golpes", 800), ("menu", 250), ("demostracion", 2400), ("pierde_ko", 3000)):
            g = S.juega(n, False)
            self.assertEqual(g.e.distintos, 0, n)
            self.assertGreater(g.e.mirados, minimo)
            if n == "ko":                                              # 0x5617: el puntero del arbitro aun vale cero
                self.assertEqual(g.e.de_la_bios, 8)

    def trozo(self, m, p, fila, col, h, w):
        for f in range(fila, fila + h):
            for c in range(col, col + w):
                t = 0x800 * (f // 8)
                a, b = m.vram[0x3800 + 32 * f + c], p.v[0x3800 + 32 * f + c]
                self.assertEqual(bytes(m.vram[t + 8 * a:t + 8 * a + 8]), bytes(p.v[t + 8 * b:t + 8 * b + 8]), (f, c))
                self.assertEqual(bytes(m.vram[0x2000 + t + 8 * a:0x2008 + t + 8 * a]), bytes(p.v[0x2000 + t + 8 * b:0x2008 + t + 8 * b]), (f, c))

    def test_laminas_de_los_golpes(self):
        """Las veinte figuras de golpe de tools/pinta.py contra la VRAM, cada una en su momento."""
        m, vistas = pelea(0), set()
        for (j, g, a, f) in F.GOLPES:
            pon(m, X1=0x18, X2=0x5C, GOLPE_1=g, GOLPE_2=g, ENERGIA_1=127, ENERGIA_2=127, TIEMPO=80, ESTADO_1=0x80 * a, ESTADO_2=0x80 * a)
            m.pulsa()
            vueltas(m, 40)
            t = {1: ("arriba" if a else "abajo", "espacio"), 2: ("e" if a else "x", "tab")}[j]
            m.pulsa(t[0])
            vueltas(m, 3)
            m.pulsa(*t)
            q = M.QUEDA_1 if j == 1 else M.QUEDA_2
            hasta = 24 if f == "f" else 8
            while not m.mem[q]:
                vueltas(m, 1)
            while m.mem[q] > hasta:
                vueltas(m, 1)
            p = Pintor()
            p.decorado()
            p.golpe(j, m.mem[M.X1 if j == 1 else M.X2], g, a, f)
            self.trozo(m, p, 8, (m.mem[M.X1 if j == 1 else M.X2]) >> 2, 8, 4)
            o = 0x10 * (j - 1)
            if f == "m" or g == 0:
                self.assertEqual(bytes(m.vram[0x3B00 + o:0x3B10 + o]), bytes(p.v[0x3B00 + o:0x3B10 + o]))
            else:
                self.assertEqual(m.vram[0x3B01 + o], 255)
            vistas.add((j, g, a, f))
        self.assertEqual(len(vistas), 20)

    def test_laminas_de_la_presentacion(self):
        m = M.Maquina()
        m.enciende()
        for _ in range(5):
            m.hasta(0x42B7)
        p = Pintor()
        p.titulo((m.vram[0x23E0] >> 4, m.vram[0x24B0] >> 4))
        self.trozo(m, p, 0, 0, 24, 32)

    def test_pinguino(self):
        g = S.Grabadora(False)
        g.empieza(1, 130)
        j = Jugador(g.m)
        while g.m.mem[M.TIEMPO] != 9 or not g.m.mem[S.FINAL] & 0x40:
            self.assertIsNotNone(g.m.hasta(VUELTA))
            g.m.pulsa(*j.teclas())
        vueltas(g.m, 5)
        p = Pintor()
        p.pinguino(g.m.mem[0xE070], 2)
        self.assertEqual(bytes(g.m.vram[0x3B00:0x3B18]), bytes(p.v[0x3B00:0x3B18]))
        self.assertEqual(g.m.vr[1] & 1, 1)


class Reglas(unittest.TestCase):
    def test_un_segundo_son_48_cuadros(self):
        m = pelea()
        while m.mem[M.TIEMPO] != 88:
            vueltas(m, 1)
        a = m.cuadro
        while m.mem[M.TIEMPO] != 78:
            vueltas(m, 1)
        self.assertEqual(m.cuadro - a, 480)

    def golpea(self, nivel, g, quien=1, asalto_mas=0):
        """Lo que quita un golpe que llega: (energia del que lo recibe, aguante, energia del que pega)."""
        m = pelea(nivel)
        manso(m)
        juntos(m)
        pon(m, ENERGIA_1=100, ENERGIA_2=100, AGUANTE_1=12, AGUANTE_2=12, RELOJ=0x30, GOLPE_1=g, GOLPE_2=g)
        d = m.mem[M.AJUSTES + quien - 1] >> 1
        m.mem[M.QUEDA_1 if quien == 1 else M.QUEDA_2] = d + 1
        vueltas(m, 3)
        a, b = (M.ENERGIA_1, M.ENERGIA_2), (M.AGUANTE_1, M.AGUANTE_2)
        o = 2 - quien
        return 100 - m.mem[a[o]], 12 - m.mem[b[o]], 100 - m.mem[a[1 - o]]

    def test_lo_que_quita_cada_golpe(self):
        for n in range(1, 6):
            k = F.nivel(n)
            for g, x in enumerate(("jab", "upper", "directo")):
                self.assertEqual(self.golpea(n, g, 1), (k["quita_%s_1" % x], k["tumba_%s_1" % x], 2), (n, x, 1))
                self.assertEqual(self.golpea(n, g, 2), (k["quita_%s_2" % x], k["tumba_%s_2" % x], 2), (n, x, 2))

    def test_misma_altura_lo_para(self):
        m = pelea()
        manso(m)
        juntos(m)
        pon(m, ESTADO_2=0x80, ENERGIA_1=100, ENERGIA_2=100, RELOJ=0x30, GOLPE_1=0, QUEDA_1=(m.mem[M.AJUSTES] >> 1) + 1)
        vueltas(m, 3)
        self.assertEqual((m.mem[M.ENERGIA_1], m.mem[M.ENERGIA_2]), (100, 100))

    def test_a_la_vez_gana_el_1(self):
        """Los dos golpes en el mismo cuadro: solo cuenta el del 1 (0x6A29 borra el del 2), asi que no pueden caer los dos."""
        m = pelea(0)
        for g in range(3):
            juntos(m)
            pon(m, ENERGIA_1=100, ENERGIA_2=100, RELOJ=0x30, GOLPE_1=g, GOLPE_2=g, QUEDA_1=17, QUEDA_2=17, AGUANTE_1=12, AGUANTE_2=12)
            vueltas(m, 3)
            self.assertEqual(m.mem[M.ENERGIA_1], 98)
            self.assertLess(m.mem[M.ENERGIA_2], 100)
            m.pulsa()
            vueltas(m, 40)

    def test_fallar_cansa(self):
        for g, n in ((0, 2), (1, 4), (2, 4)):
            m = pelea()
            manso(m)
            pon(m, X1=0x14, X2=0x62, ENERGIA_1=100, RELOJ=0x30, GOLPE_1=g, QUEDA_1=3)
            vueltas(m, 5)
            self.assertEqual(m.mem[M.ENERGIA_1], 100 - n)

    def segundo(self, energia, aguante):
        m = pelea()
        manso(m)
        pon(m, X1=0x14, X2=0x62, ENERGIA_1=energia, AGUANTE_1=aguante, RELOJ=1)
        vueltas(m, 2)
        return m.mem[M.AGUANTE_1]

    def test_fallo_del_aguante(self):
        """0x5815 mira la energia en vez del aguante. La energia ya ha subido 2 cuando se mira."""
        self.assertEqual(self.segundo(11, 0), 12)                      # 13: entero de golpe
        self.assertEqual(self.segundo(30, 1), 12)
        self.assertEqual(self.segundo(10, 0), 1)                       # 12: de uno en uno
        self.assertEqual(self.segundo(8, 40), 41)                      # y sin tope

    def test_fallo_del_bloqueo(self):
        """0x43CB no lee la distancia: el 1 queda clavado por un STRAIGHT lejano y no por un JAB cercano; el 2, al reves."""
        def mira(yo, golpe, cerca):
            m = pelea()
            manso(m)
            juntos(m)
            if not cerca:
                pon(m, X1=0x14, X2=0x62)
            pon(m, **{"GOLPE_%d" % (3 - yo): golpe, "QUEDA_%d" % (3 - yo): 9, "RELOJ": 0x30})
            vueltas(m, 1)
            assert m.hasta(0x4353) and m.hasta(0x4356)
            return bool(m.mem[M.MARCAS] & (2 if yo == 1 else 4))
        self.assertEqual([mira(1, g, c) for g in (0, 1, 2) for c in (True, False)], [False, False, False, False, True, True])
        self.assertEqual([mira(2, g, c) for g in (0, 1, 2) for c in (True, False)], [True, False, True, False, True, False])

    def test_el_rival_aprende_y_se_le_olvida(self):
        """0x4E1C sube el ajuste del golpe que ve, sin tope: de 255 pasa a 0."""
        m = pelea()
        manso(m)
        m.mem[0xE299], m.mem[0xE297] = 255, 250
        v = []
        for _ in range(9):
            pon(m, ENERGIA_1=127, ENERGIA_2=127, X1=0x14, X2=0x62, GOLPE_1=1, QUEDA_1=(m.mem[M.AJUSTES] >> 1) + 6, RELOJ=0x30, TIEMPO=80)
            vueltas(m, 4)
            v.append(m.mem[0xE297])
        self.assertIn(255, v)
        self.assertLess(v[-1], 10)
        self.assertEqual((m.mem[0xE296], m.mem[0xE298]), (0, 0))

    def test_los_golpes_ganan_fuerza(self):
        """0x578C: en el asalto n, los UPPER y los STRAIGHT quitan n mas (desde el segundo); el JAB, lo de siempre."""
        m = pelea()
        for n in range(2, 9):
            pon(m, TIEMPO=0, RELOJ=1)
            vueltas(m, 3)
            self.assertEqual(m.mem[M.ASALTO], n)
            self.assertEqual(list(m.mem[0xE28A:0xE296]), [4, 6 + n, 6 + n] * 4)
            while m.mem[M.MODO] & 4:
                vueltas(m, 1)

    def test_puntos_del_asalto(self):
        def nota(c1, c2, e1, e2):
            m = pelea()
            pon(m, CAIDAS_1=c1, CAIDAS_2=c2, ENERGIA_1=e1, ENERGIA_2=e2, TIEMPO=0, RELOJ=1)
            vueltas(m, 3)
            return m.mem[M.PUNTOS_1], m.mem[M.PUNTOS_2]
        self.assertEqual(nota(0, 0, 100, 100), (10, 10))
        self.assertEqual(nota(0, 0, 100, 60), (10, 9))
        self.assertEqual(nota(1, 0, 100, 100), (8, 10))
        self.assertEqual(nota(2, 0, 20, 100), (5, 10))
        self.assertEqual(nota(1, 0, 100, 20), (9, 10))
        self.assertEqual(nota(0, 2, 100, 20), (10, 5))

    def test_no_levantarse(self):
        """0x4C81: con menos de 32 de energia, 28 de cada 256 veces no se levanta; con 32 o mas, siempre."""
        import collections
        m = pelea()
        for desde, sale, malas in ((0x4C93, 0x4C84, 28 / 256), (0x4CBB, 0x4CAC, 0)):
            c, e = collections.Counter(), m.guarda()
            for i in range(3000):
                m.recupera(e)
                m.pw(0xE041, 1 + 21 * i)
                m.z.r = i * 7 & 127
                m.z.pc = desde
                sp = m.z.sp - 2
                m.pw(sp, sale)
                m.z.sp = sp
                m.hasta(sale)
                c[m.z.c] += 1
            self.assertAlmostEqual((c[3] + c[4]) / 3000, malas, delta=0.02)

    def test_freno_que_nadie_echa(self):
        m = pelea()
        m.mem[0xE002] = 1
        self.assertIsNone(m.hasta(VUELTA, tope=120) and m.hasta(VUELTA, tope=120))

    def test_la_energia_no_baja_de_8(self):
        m = pelea()
        manso(m)
        juntos(m)
        pon(m, ENERGIA_2=9, AGUANTE_2=12, RELOJ=0x30, GOLPE_1=2, QUEDA_1=(m.mem[M.AJUSTES] >> 1) + 1)
        vueltas(m, 3)
        self.assertEqual(m.mem[M.ENERGIA_2], 8)


class Partidas(unittest.TestCase):
    def acaba(self, nivel, espera, **como):
        g = S.Grabadora(False)
        g.empieza(nivel, espera)
        j, m = Jugador(g.m, **como), g.m
        while not m.mem[S.FINAL] & 0x1E:
            r = m.hasta(VUELTA, 0x4010, tope=300)
            self.assertEqual(r, VUELTA)
            m.pulsa(*j.teclas())
        return m

    def test_cubrirse_siempre_es_empate(self):
        """Con la guardia a la altura del otro no entra nada, en ningun nivel: 80 a 80."""
        for n in range(1, 6):
            m = self.acaba(n, 3, pega=False)
            self.assertEqual((m.mem[M.PUNTOS_1], m.mem[M.PUNTOS_2], m.mem[M.ENERGIA_1], m.mem[S.FINAL] & 0x1E), (80, 80, 127, 8), n)

    def test_finales(self):
        for nivel, espera, como, final, caidas in ((1, 0, {}, 2, (0, 3)), (1, 130, {}, 2, (0, 1)), (5, 0, dict(pega=False, cubre=False), 4, (1, 0)),
                                                   (1, 0, dict(por_asalto=14), 2, (0, 1)), (3, 0, dict(pega=False, cae=1), 4, (1, 0))):
            m = self.acaba(nivel, espera, **como)
            self.assertEqual((m.mem[S.FINAL] & 0x1E, (m.mem[M.CAIDAS_1], m.mem[M.CAIDAS_2])), (final, caidas), (nivel, espera, como))


class Mandos(unittest.TestCase):
    def test_teclas(self):
        m = pelea(0)
        q = {"arriba": 1, "abajo": 2, "izquierda": 4, "derecha": 8, "espacio": 16, "graph": 32}
        for t, b in q.items():
            for d, k in ((M.MANDO_1, t), (M.MANDO_2, M.TECLAS_2[t])):
                m.pulsa()
                pon(m, QUEDA_1=0, QUEDA_2=0, TOCADO_1=0, TOCADO_2=0, X1=0x14, X2=0x62)
                vueltas(m, 2)
                m.pulsa(k)
                self.assertIsNotNone(m.hasta(0x6A49))
                self.assertEqual(m.mem[d] ^ 0xFF, b, k)
        m.pulsa()

    def test_mando_del_puerto_1(self):
        m = pelea(0)
        for t, b in (("arriba", 1), ("abajo", 2), ("izquierda", 4), ("derecha", 8), ("boton1", 16), ("boton2", 32)):
            m.mando()
            vueltas(m, 1)
            pon(m, QUEDA_1=0, QUEDA_2=0)
            vueltas(m, 2)
            m.mando(t)
            self.assertIsNotNone(m.hasta(0x6A49))
            self.assertEqual((m.mem[M.MANDO_1] ^ 0xFF, m.mem[M.MANDO_2]), (b, 0xFF), t)
        m.mando()

    def test_stop(self):
        """En el combate, pausa al soltarla; en el menu de niveles, vuelta al principio."""
        m = pelea()
        m.pulsa("stop")
        vueltas(m, 3)
        self.assertEqual(m.mem[M.MODO] & 0x80, 0)
        m.pulsa()
        vueltas(m, 3)
        self.assertEqual(m.mem[M.MODO] & 0x80, 0x80)
        a = m.mem[M.TIEMPO], m.mem[M.RELOJ]
        vueltas(m, 100)
        self.assertEqual((m.mem[M.TIEMPO], m.mem[M.RELOJ]), a)
        m = M.Maquina()
        m.enciende()
        for _ in range(30):
            m.hasta(0x42B7)
        m.pulsa("1")
        self.assertIsNotNone(m.hasta(0x6BD3))
        m.pulsa("stop")
        for _ in range(3):
            m.hasta(0x6C03)
        m.pulsa()
        self.assertEqual(m.hasta(0x4010, tope=10), 0x4010)


class Sonidos(unittest.TestCase):
    def test_los_quince(self):
        import sonidos
        o = {d: sonidos.captura(d) for _, d in sonidos.PIEZAS}
        self.assertEqual(sorted(o), list(range(0x81, 0x90)))
        self.assertEqual([len(o[d][0]) for d in range(0x81, 0x90)], [187, 181, 25, 13, 21, 9, 9, 9, 7, 457, 187, 9, 11, 9, 11])
        self.assertTrue(all(v is None for _, v in o.values()))


if __name__ == "__main__":
    unittest.main()
