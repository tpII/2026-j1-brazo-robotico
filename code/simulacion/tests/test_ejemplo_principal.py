"""El ejemplo (5, -5, 7): Paso 1, soluciones exactas y las tres versiones.

Implementación J1.
"""
import unittest

import numpy as np

import experimentos.ejemplo_principal


class TestEjemploPrincipal(unittest.TestCase):
    """El ejemplo (5, -5, 7)."""
    @classmethod
    def setUpClass(cls):
        """Corre el experimento una sola vez para todos los tests."""
        cls.r = experimentos.ejemplo_principal.calcular()

    def test_paso_1_y_soluciones_exactas(self):
        """El Paso 1 y las dos soluciones exactas, codo arriba y codo abajo."""
        p = self.r["paso1"]
        for clave, valor in (("rho", 7.07), ("d", -0.5), ("r_c", 7.05), ("theta0", -40.95), ("phi", -45.0),
                             ("desvio", -4.05)):
            self.assertAlmostEqual(p[clave], valor, delta=0.005, msg=clave)
        np.testing.assert_allclose(p["T"], [7.05, 2.42], atol=0.005)
        np.testing.assert_allclose(self.r["exactas"]["arriba"], [132.87, -143.69], atol=0.005)
        np.testing.assert_allclose(self.r["exactas"]["abajo"], [-94.99, 143.69], atol=0.005)

    def test_objetivo_al_costado(self):
        """(6, 1, 6) llega con la muñeca en 40° y la pinza en 170°; la base queda en rango."""
        s = self.r["superior"]
        self.assertEqual((s["muneca"], s["pinza"]), (40.0, 170.0))
        for clave, valor in (("phi", 9.46), ("d", 2.24), ("r_c", 5.65), ("theta0", -12.16), ("error", 0.34)):
            self.assertAlmostEqual(s[clave], valor, delta=0.005, msg=clave)

    def test_versiones_en_el_ejemplo(self):
        """Lo que dan v3, v1, v1 con recorte al final y v2."""
        np.testing.assert_allclose(self.r["v3"]["angulos"][:3], [-40.95, 127.43, -140.62], atol=0.005)
        np.testing.assert_allclose(self.r["v3"]["p5"], [5.27, -5.23, 6.92], atol=0.005)
        np.testing.assert_allclose(self.r["v1"]["angulos"], [-89.56, 140.62], atol=0.005)
        np.testing.assert_allclose(self.r["v1_recortado"]["angulos"], [-11.0, -188.0], atol=0.005)
        self.assertAlmostEqual(self.r["v1_recortado"]["error"], 11.80, delta=0.005)
        v2 = self.r["v2"]   # se traba: el recorte lleva el hombro a -11° y el codo termina en -188°
        self.assertAlmostEqual(v2["hombro_sin_recortar"], -68.05, delta=0.005)
        self.assertAlmostEqual(v2["hombro_recortado"], -11.0, delta=0.005)
        np.testing.assert_allclose(v2["angulos"], [-11.0, -188.0], atol=0.005)
        self.assertAlmostEqual(v2["error"], 11.80, delta=0.005)
        self.assertEqual((v2["iteraciones"], v2["motivo"]), (2, "eta"))
        traba = self.r["v2_traba"]   # (5, -5, 8): también se traba, con el hombro en -11° y el codo en -188°
        self.assertAlmostEqual(traba["hombro_sin_recortar"], -60.41, delta=0.005)
        np.testing.assert_allclose(traba["angulos"], [-11.0, -188.0], atol=0.005)
        self.assertAlmostEqual(traba["error"], 11.83, delta=0.005)
        self.assertEqual((traba["iteraciones"], traba["motivo"]), (2, "eta"))


if __name__ == "__main__":
    unittest.main()
