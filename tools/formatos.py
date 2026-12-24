"""Los formatos de Champion Boxing: donde esta cada cosa en la ROM y como se lee. No ejecuta nada."""
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
with open(os.path.join(RAIZ, "championboxing.rom"), "rb") as _f:
    ROM = _f.read()


def b(d):
    return ROM[d - 0x4000]


def B(d, n):
    return ROM[d - 0x4000:d - 0x4000 + n]


def W(d):
    return b(d) | b(d + 1) << 8


REGISTROS = list(B(0x4071, 8))

# los caracteres del juego: cifras, letras desde 0x11 y unos pocos signos
SIGNOS = {0x2A: "\"", 0x2B: "(C)", 0x2C: ":", 0x2E: ">", 0x2F: " "}


def letra(c):
    if c < 10:
        return chr(48 + c)
    if 0x11 <= c < 0x2B:
        return chr(65 + c - 0x11)
    return SIGNOS.get(c, "<%02X>" % c)


def texto(d, n):
    return "".join(letra(c) for c in B(d, n))


TEXTOS = [("titulo_un_jugador", 0x6CD7, 20), ("titulo_dos_jugadores", 0x6CEB, 20), ("titulo_original", 0x6CFF, 25), ("titulo_version", 0x6D18, 29),
          ("golpe_jab", 0x6D35, 8), ("golpe_upper", 0x6D3D, 8), ("golpe_directo", 0x6D45, 8), ("elige_nivel", 0x6D53, 12), ("nivel_1", 0x6D5F, 8),
          ("nivel_2", 0x6D67, 8), ("nivel_3", 0x6D6F, 8), ("nivel_4", 0x6D77, 8), ("nivel_5", 0x6D7F, 8), ("pausa", 0x6D87, 5), ("lv", 0x6D91, 3),
          ("marcador", 0xB64B, 32)]

# la tabla de los cinco niveles (0x6CBF): 26 bytes cada uno, a 0xE280
NIVELES, TAM_NIVEL = 0x4F18, 26
CAMPOS = ["dura_1", "dura_2", "busca_hueco", "pega_lejos", "acomete", "segundos_acometida", "pega_a_tiro", "elige_jab", "elige_upper", "sin_uso",
          "quita_jab_2", "quita_upper_2", "quita_directo_2", "tumba_jab_2", "tumba_upper_2", "tumba_directo_2",
          "quita_jab_1", "quita_upper_1", "quita_directo_1", "tumba_jab_1", "tumba_upper_1", "tumba_directo_1",
          "esquiva_jab", "esquiva_upper", "esquiva_directo", "aprende"]


def nivel(n):
    return dict(zip(CAMPOS, B(NIVELES + TAM_NIVEL * (n - 1), TAM_NIVEL)))


# bloques de nombres: (direccion, columnas, filas)
GOLPES = {}                                                            # (jugador, golpe, abajo, fase) -> (patrones, bytes, nombres)
_P1, _P2 = {"m": 0xB33C, "f": 0xB31C, "j": 0xB35C}, {"m": 0xB39C, "f": 0xB37C, "j": 0xB3BC}
for _j, _t, _n in ((1, {(0, 1, "f"): 0x83B4, (0, 0, "f"): 0x7FD4, (1, 1, "m"): 0x8574, (1, 1, "f"): 0x8474, (1, 0, "m"): 0x8134, (1, 0, "f"): 0x8034,
                        (2, 1, "m"): 0x8734, (2, 1, "f"): 0x8634, (2, 0, "m"): 0x82F4, (2, 0, "f"): 0x81F4}, _P1),
                   (2, {(0, 1, "f"): 0x8BD4, (0, 0, "f"): 0x87F4, (1, 1, "m"): 0x8D34, (1, 1, "f"): 0x8C34, (1, 0, "m"): 0x8954, (1, 0, "f"): 0x8854,
                        (2, 1, "m"): 0x8EF4, (2, 1, "f"): 0x8DF4, (2, 0, "m"): 0x8B14, (2, 0, "f"): 0x8A14}, _P2)):
    for (_g, _a, _f), _d in _t.items():
        _k = "j" if _g == 0 else _f
        GOLPES[_j, _g, _a, _f] = (_d, {"j": 0x60, "m": 0xC0, "f": 0x100}[_k], _n[_k])
ENCAJA = {1: (0x8FB4, 0x100, 0xB31C, 0xA7B4), 2: (0x90B4, 0x100, 0xB37C, 0xB074)}
COLOR = {1: 0x1FC0, 2: 0x20C0}                                         # los colores de cada golpe, tanto mas alla que sus patrones
