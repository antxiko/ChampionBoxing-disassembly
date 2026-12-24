#!/usr/bin/env python3
"""Juega un combate con las teclas y nada mas. Las reglas salen del listado:

  - el rival para un golpe si tiene la guardia a la misma altura (0x69D1): se le pega por la otra;
  - un golpe suyo llega a la mitad de lo que dura (0x6933): hasta entonces se le espera con la guardia a su altura;
  - aprende a pararse el golpe que se repite (0x4DDF): se cambia de golpe cada pocos;
  - llegan todos los golpes a menos de cinco casillas (0x5886): se anda hasta ahi.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import maquina as M  # noqa: E402


class Jugador:
    def __init__(self, m, golpes=(1, 2), cada=2, cubre=True, pega=True, lado=1, por_asalto=0, cae=0):
        """`golpes`: los que usa por turno, `cada` cuantos cambia; `cubre` y `pega`: si lo hace. `lado`: que boxeador lleva.
        `por_asalto`: cuantos golpes da en cada asalto, y luego solo se cubre (0, sin limite).
        `cae`: no se cubre hasta haberse caido tantas veces en el asalto."""
        self.m, self.golpes, self.cada, self.cubre, self.pega, self.lado = m, golpes, cada, cubre, pega, lado
        self.por_asalto, self.cae, self.asalto, self.en_este = por_asalto, cae, 0, 0
        self.dados, self.antes = 0, ()

    def teclas(self):
        """Lo que se pulsa en este cuadro."""
        t = self.piensa()
        self.antes = t
        return [M.TECLAS_2[x] for x in t] if self.lado == 2 else list(t)

    def piensa(self):
        m, a = self.m.mem, self.lado == 1
        yo, otro = (M.ESTADO_1, M.ESTADO_2) if a else (M.ESTADO_2, M.ESTADO_1)
        mio, suyo = (M.QUEDA_1, M.QUEDA_2) if a else (M.QUEDA_2, M.QUEDA_1)
        dura = M.AJUSTES + (1 if a else 0)
        alante, atras = ("derecha", "izquierda") if a else ("izquierda", "derecha")
        if m[M.MODO] & 4 or m[mio] or (m[yo] | m[otro]) & 3 or m[M.TOCADO_1 if a else M.TOCADO_2]:
            return ()
        if m[suyo] and m[suyo] > m[dura] >> 1 and self.cubre and m[M.CAIDAS_1 if a else M.CAIDAS_2] >= self.cae:
            return ("arriba",) if m[otro] & 0x80 else ("abajo",)
        if m[M.ASALTO] != self.asalto:
            self.asalto, self.en_este = m[M.ASALTO], 0
        pega = self.pega and not (self.por_asalto and self.en_este >= self.por_asalto)
        quiero = self.golpes[self.dados // self.cada % len(self.golpes)]
        if m[M.GOLPE_1 if a else M.GOLPE_2] != quiero and pega:
            return () if "graph" in self.antes else ("graph",)
        if m[0xE036] & 0x40:
            return (alante,)
        if not pega or "espacio" in self.antes:
            return ()
        self.dados, self.en_este = self.dados + 1, self.en_este + 1
        return ("espacio", "abajo" if m[otro] & 0x80 else "arriba")
