#!/usr/bin/env python3
"""El cartucho ejecutado: un MSX1 (tools/maquina.c, compilado y manejado con ctypes) con la BIOS de un ordenador japones de verdad, 32 KB
que no se distribuyen (variable MSX_BIOS, o la de la carpeta de abajo).

    m = Maquina(); m.enciende()      hasta la presentacion
"""
import ctypes as ct
import os
import subprocess
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
sys.path.insert(0, AQUI)
import formatos as F  # noqa: E402

FUENTE, DLL = os.path.join(AQUI, "maquina.c"), os.path.join(RAIZ, "work", "maquina.dll")
GCC = r"C:\msys64\mingw64\bin\gcc.exe"
JAPONESA = "FERPECT/FERPECT MSX1/MSX MSX - Firmware/National Matsushita CF-3300 MSX BIOS + BASIC v1.0 (1984)(Matsushita Electric Industrial)(JP)[MSX1.rom].rom"
CICLOS_CUADRO = 228 * 262
TECLAS = {"1": (0, 1), "2": (0, 2), "izquierda": (8, 4), "derecha": (8, 7), "arriba": (8, 5), "abajo": (8, 6), "espacio": (8, 0), "graph": (6, 2),
          "e": (3, 2), "f": (3, 3), "s": (5, 0), "x": (5, 5), "tab": (7, 3), "ctrl": (6, 1), "stop": (7, 4)}
# lo mismo para el jugador 2
TECLAS_2 = {"arriba": "e", "abajo": "x", "izquierda": "s", "derecha": "f", "espacio": "tab", "graph": "ctrl"}

MODO, RELOJ, TIEMPO, MANDO_1, MANDO_2 = 0xE000, 0xE005, 0xE006, 0xE00B, 0xE00C
ENERGIA_1, ENERGIA_2, X1, X2, GOLPE_1, GOLPE_2, ESTADO_1, ESTADO_2 = 0xE00F, 0xE010, 0xE021, 0xE022, 0xE028, 0xE029, 0xE02A, 0xE02B
QUEDA_1, QUEDA_2, PUNTOS_1, PUNTOS_2, ASALTO, DESCANSO, AGUANTE_1, AGUANTE_2 = 0xE034, 0xE035, 0xE037, 0xE038, 0xE039, 0xE03D, 0xE03F, 0xE040
CUENTA, CAIDAS_1, CAIDAS_2, TOCADO_1, TOCADO_2, NIVEL, TROMBA = 0xE043, 0xE056, 0xE057, 0xE05F, 0xE060, 0xE061, 0xE062
AJUSTES, MARCAS = 0xE280, 0xE200                                       # los 26 bytes del nivel, y lo que se salta cada rutina


def bios():
    # bajo make, "~" puede ser otra carpeta: se busca tambien tres por encima del proyecto
    for r in (os.environ.get("MSX_BIOS"), os.path.join(os.path.expanduser("~/Documents"), JAPONESA), os.path.join(RAIZ, "..", "..", "..", JAPONESA)):
        if r and os.path.exists(r):
            with open(r, "rb") as f:
                return f.read()[:0x8000]
    return None


class Z(ct.Structure):
    _fields_ = [(n, ct.c_uint16) for n in ("pc", "sp", "ix", "iy")] + [(n, ct.c_uint8) for n in "a f b c d e h l a2 f2 b2 c2 d2 e2 h2 l2 iff im halt r".split()]


_dll = None


def biblioteca():
    """tools/maquina.c, compilada si hace falta; se carga una vez por proceso."""
    global _dll
    if _dll is None:
        if not os.path.exists(DLL) or os.path.getmtime(DLL) < os.path.getmtime(FUENTE):
            subprocess.check_call([GCC, "-O2", "-shared", "-o", DLL, FUENTE], env=dict(os.environ, PATH=os.path.dirname(GCC) + os.pathsep + os.environ["PATH"]))
        _dll = ct.CDLL(DLL)
    return _dll


class Maquina:
    def __init__(self, rom=None):
        d = self.d = biblioteca()                                      # una maquina por proceso
        v = self._v = lambda n, t: t.in_dll(d, n)                      # noqa: E731
        self.mem, self.vram, self.vr = v("ram", ct.c_uint8 * 65536), v("vram", ct.c_uint8 * 16384), v("vr", ct.c_uint8 * 8)
        self.teclas, self.z, self.psg = v("teclas", ct.c_uint8 * 16), v("z", Z), v("psg", ct.c_uint8 * 16)
        self.visto, self.leido = v("visto", ct.c_uint8 * 65536), v("leido_de", ct.c_uint8 * 65536)
        self._son, self._sont, self._ns = v("sonido", ct.c_uint32 * (1 << 20)), v("sonido_t", ct.c_uint32 * (1 << 20)), v("n_sonido", ct.c_int)
        self._cuadro, self._reloj = v("cuadro", ct.c_int64), v("reloj", ct.c_int64)
        self._para, self._parado = v("para", ct.c_uint8 * 65536), v("parado", ct.c_int)
        self.palanca = v("palanca", ct.c_uint8)
        b = bios()
        assert b, "hace falta la ROM de una BIOS japonesa de MSX1 (variable MSX_BIOS)"
        self.bios = b
        ct.memmove(v("bios", ct.c_uint8 * 0x8000), b, 0x8000)
        ct.memmove(v("cartucho", ct.c_uint8 * 0x8000), rom or F.ROM, 0x8000)
        d.prepara()
        self.palanca.value = 0x3F

    cuadro = property(lambda s: s._cuadro.value)
    reloj = property(lambda s: s._reloj.value)

    def w(self, a):
        return self.mem[a] | self.mem[a + 1] << 8

    def pw(self, a, v):
        self.mem[a], self.mem[a + 1] = v & 255, v >> 8 & 255

    def cuadros(self, n):
        self.d.corre(n)

    def hasta(self, *dirs, tope=20000):
        """Corre hasta que toque ejecutar una de esas direcciones (si ya esta en ella, hasta la proxima vez) y devuelve cual, o None."""
        for n in dirs:
            self._para[n] = 1
        self.d.corre(tope)
        for n in dirs:
            self._para[n] = 0
        return self._parado.value if self._parado.value >= 0 else None

    # ------------------------------------------------------------ el teclado
    def pulsa(self, *que):
        """Esas teclas apretadas, y ninguna mas."""
        for i in range(16):
            self.teclas[i] = 0xFF
        for q in que:
            f, b = TECLAS[q]
            self.teclas[f] &= ~(1 << b) & 0xFF

    def mando(self, *que):
        """El mando del puerto 1."""
        self.palanca.value = 0x3F & ~sum(1 << ("arriba", "abajo", "izquierda", "derecha", "boton1", "boton2").index(q) for q in que)

    # ------------------------------------------------------------ arrancar
    def enciende(self):
        """Hasta la primera vuelta del bucle de la presentacion."""
        assert self.hasta(F.W(0x4002)) is not None
        ct.memset(self.leido, 0, 65536)                                # el arranque del MSX lee toda la memoria: no cuenta
        ct.memset(self.visto, 0, 65536)
        assert self.hasta(0x42B7) is not None
        self._ns.value = 0

    def guarda(self):
        """Todo lo que cambia, para volver a este punto."""
        b = (ct.c_uint8 * self.d.estado(None, 1))()
        self.d.estado(b, 1)
        return b

    def recupera(self, e):
        self.d.estado(e, 0)

    # ------------------------------------------------------------ lo que se ve y lo que se oye
    def indices(self, sprites=True):
        b = (ct.c_uint8 * (256 * 192))()
        self.d.pantalla(b, int(sprites))
        return bytes(b)

    def sonidos(self):
        """[(ciclo, registro, valor)] escritos en el PSG desde la ultima vez."""
        n = self._ns.value
        o = [(self._sont[i], self._son[i] >> 8, self._son[i] & 255) for i in range(n)]
        self._ns.value = 0
        return o


def imagen(indices, ancho=256):
    import vdp
    from PIL import Image
    im = Image.frombytes("P", (ancho, len(indices) // ancho), bytes(indices))
    im.putpalette([v for c in vdp.PALETA for v in c] + [0] * (768 - 48))
    return im
