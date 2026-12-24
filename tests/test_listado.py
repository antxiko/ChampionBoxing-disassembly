"""Lo que se comprueba leyendo la ROM y el listado, sin ejecutar el juego. Sin numpy ni PIL."""
import json
import os
import re
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import formatos as F  # noqa: E402


def lee(*r):
    with open(os.path.join(RAIZ, *r), encoding="utf-8") as f:
        return f.read()


class Listado(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.asm = lee("src", "championboxing.asm")
        cls.notas = lee("src", "championboxing.notes")
        cls.traza = json.loads(lee("work", "championboxing.trace.json"))
        cls.ins = {}
        for ln in cls.asm.splitlines():
            m = re.match(r"\t(?!def)([^;]*);([0-9a-f]{4})\b(.*)", ln)
            if m:
                cls.ins[int(m.group(2), 16)] = (m.group(1).strip(), m.group(3).strip())

    def test_cobertura(self):
        cod = sum(b - a for k, a, b in self.traza["blocks"] if k == "c")
        self.assertEqual((cod, 0x8000 - cod), (9589, 23179))
        self.assertEqual(len(self.ins), 4235)
        con = sum(1 for _, c in self.ins.values() if ";" in c)
        self.assertGreater(con / len(self.ins), 0.48)

    def test_datos_sin_huecos_ni_pisados(self):
        v = [0] * 0x8000
        for k, a, b in self.traza["blocks"]:
            if k == "c":
                for i in range(a, b):
                    v[i - 0x4000] += 1
        for a, b in re.findall(r"^D 0x(\w+) 0x(\w+)", self.notas, re.M):
            for i in range(int(a, 16), int(b, 16)):
                v[i - 0x4000] += 1
        self.assertEqual([hex(i + 0x4000) for i, n in enumerate(v) if n != 1], [])

    def test_quien_firma(self):
        self.assertEqual(F.texto(0x6CFF, 25), "ORIGINAL GAME:(C) SEGA 1984")
        self.assertEqual(F.texto(0x6D18, 29), "REPROGRAMMED GAME:(C) SEGA 1985")
        for x in ("PONY", "CANYON", "SUZUKI"):
            self.assertNotIn(bytes(0x11 + ord(c) - 65 for c in x), F.ROM)
            self.assertNotIn(x.encode(), F.ROM)

    def test_niveles(self):
        """El reparto de golpes suma 255 y su tercer numero no lo lee nadie; los del 1 y los del 2 pegan igual menos en el 5."""
        for n in range(1, 6):
            k = F.nivel(n)
            self.assertEqual(k["elige_jab"] + k["elige_upper"] + k["sin_uso"], 255, n)
        self.assertNotRegex(self.asm, r"e289h")
        self.assertEqual([F.nivel(n)["dura_1"] for n in range(1, 6)], [40] * 5)
        self.assertEqual([F.nivel(n)["dura_2"] for n in range(1, 6)], [56, 38, 34, 32, 28])

    def test_instruccion_que_falta(self):
        """0x43D7 y 0x4423: la rutina del 2 lee 0xE036 delante del cpl; la del 1, no."""
        self.assertEqual(self.ins[0x43D1][0], "ld a,(0e05fh)")
        self.assertEqual(self.ins[0x43D7][0], "cpl")
        self.assertEqual(self.ins[0x4423][0], "ld a,(0e036h)")
        self.assertEqual(self.ins[0x4426][0], "cpl")

    def test_lecturas_donde_iban_escrituras(self):
        self.assertEqual(F.B(0x4B0E, 15), bytes([0x3E, 0x14, 0x3A, 0x21, 0xE0, 0x3E, 0x34, 0x3A, 0x6C, 0xE0, 0x3E, 0x48, 0x32, 0x22, 0xE0]))

    def test_tabla_de_golpes(self):
        """Las veinte cargas de formatos.py son las que hay en 0x64C6-0x6861, con sus colores."""
        t = " ".join(self.ins[a][0] for a in sorted(self.ins) if 0x64C6 <= a < 0x6862)
        for (j, _, _, _), (d, n, nombres) in F.GOLPES.items():
            self.assertIn("ld de,%05xh ld bc,000%02xh" % (d, n) if n < 256 else "ld de,%05xh ld bc,00100h" % d, t)
            self.assertIn("ld de,%05xh" % (d + F.COLOR[j]), t)
            self.assertIn("ld hl,%05xh" % nombres, t)
        self.assertEqual(len(F.GOLPES), 20)

    def test_lo_que_no_pide_nadie(self):
        """El texto "ROUND " y las otras piernas: su direccion no esta en ninguna palabra del codigo."""
        self.assertEqual(F.texto(0x6D4D, 6), "ROUND ")
        for a, b in ((0x6D4D, 0x6D53), (0x8414, 0x8474), (0xA3D4, 0xA434)):
            for t, _ in self.ins.values():
                for x in re.findall(r"0([0-9a-f]{4})h", t):
                    self.assertFalse(a <= int(x, 16) < b, t)

    def test_relleno_final(self):
        self.assertEqual(set(F.B(0xBF2B, 0xD5)), {0xFF})

    def test_no_quedan_nombres_de_otros(self):
        for f in ("src/championboxing.notes", "Makefile", "work/INFORME-WEB.md", "tools/escenas.py", "tools/pinta.py", "tools/maquina.py",
                  "tools/formatos.py", "tools/sonidos.py", "tools/imagenes.py", "tools/jugador.py", "tools/espejo.py"):
            t = lee(*f.split("/")).lower()
            for x in ("hal lab", "butamaru", "delorean", "sheriff", "atracador", "conso" + "la", "conso" + "le"):
                self.assertNotIn(x, t, f)


if __name__ == "__main__":
    unittest.main()
