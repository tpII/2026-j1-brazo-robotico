"""fabrik.py (v3): límites en cada paso y regla del codo.

Implementación J1.
"""
import unittest

import numpy as np

import cinematica
import experimentos.regla_del_codo
import fabrik
import plano
import servos

OBJ = np.array([5.0, -5.0, 7.0])
HOME = servos.home_modelo()


def _objetivos(n, semilla):
    """Objetivos alcanzables: ángulos al azar y p5 con la cinemática directa, con la muñeca y la pinza.

    Args:
        n: cuántos objetivos se generan.
        semilla: la semilla del generador de números al azar.

    Returns:
        Un generador de tuplas (objetivo, theta3, theta4).
    """
    rng = np.random.default_rng(semilla)
    for _ in range(n):
        th = [rng.uniform(-180, 0), rng.uniform(0, 180), rng.uniform(-180, 0), rng.uniform(-90, 90),
              rng.uniform(0, 180)]
        yield cinematica.cinematica_directa(th).puntos[5], th[3], th[4]


class TestFabrik(unittest.TestCase):
    """FABRIK v3, la versión adoptada."""
    def _ejecucion_ejemplo(self):
        """La iteración del ejemplo (5, -5, 7) desde el hombro y el codo en 0°, con la traza.

        Returns:
            La plano.Ejecucion.
        """
        c = plano.cadena_virtual(0, 90)
        (t0, rc), = plano.planos_candidatos(OBJ, c.d)
        return fabrik.iterar(plano.objetivo_en_plano(OBJ, rc, c), c, 0.0, 0.0, traza=True)

    def test_traza(self):
        """La traza de las iteraciones del ejemplo."""
        r = self._ejecucion_ejemplo()
        filas = [   # codo después del forward, codo espejado, codo y punta después del backward, error
            (None, None, [6.25, 0.00], [17.76, 0.00], 10.98),
            ([3.43, -8.50], [-2.52, 8.82], [-1.71, 6.01], [8.94, 1.65], 2.04),
            ([-3.60, 6.78], None, [-2.93, 5.52], [8.06, 2.11], 1.06),
            ([-3.94, 5.83], None, [-3.50, 5.18], [7.64, 2.27], 0.60),
            ([-4.08, 5.33], None, [-3.80, 4.96], [7.41, 2.34], 0.36),
        ]
        self.assertEqual(len(r.traza), len(filas))
        for paso, (forward, espejado, codo, punta, error) in zip(r.traza, filas):
            for valor, esperado in ((paso.codo_forward, forward), (paso.codo_espejado, espejado)):
                if esperado is None:
                    self.assertIsNone(valor)
                else:
                    np.testing.assert_allclose(valor, esperado, atol=0.005)
            np.testing.assert_allclose(paso.codo, codo, atol=0.005)
            np.testing.assert_allclose(paso.punta, punta, atol=0.005)
            self.assertAlmostEqual(paso.error, error, delta=0.005)
        self.assertEqual((r.iteraciones, r.motivo), (4, "eps"))

    def test_ejemplo(self):
        """Los ángulos y la punta del ejemplo."""
        s = fabrik.resolver(OBJ, 0.0, 90.0, 0.0, 0.0)
        self.assertTrue(s.valida)
        np.testing.assert_allclose(s.angulos[:3], [-40.95, 127.43, -140.62], atol=0.005)
        np.testing.assert_allclose(cinematica.cinematica_directa(s.angulos).puntos[5], [5.27, -5.23, 6.92], atol=0.005)
        self.assertAlmostEqual(s.error, 0.36, delta=0.005)

    def test_fk_de_ik_y_rangos(self):
        """Con objetivos al azar, la cinemática directa de la solución llega al objetivo y respeta los rangos."""
        validas = 0
        for o, t3, t4 in _objetivos(50, 2026):
            s = fabrik.resolver(o, t3, t4, 0.0, 0.0)
            for p in s.planos:
                if p.ejecucion:   # v3 recorta en cada paso: el hombro y el codo nunca salen de rango
                    self.assertTrue(plano.en_rango(p.ejecucion.theta1, *servos.rango_modelo(1)))
                    self.assertTrue(plano.en_rango(p.ejecucion.theta2, *servos.rango_modelo(2)))
            if s.valida:
                validas += 1
                self.assertLessEqual(np.linalg.norm(cinematica.cinematica_directa(s.angulos).puntos[5] - o), 0.5 + 1e-9)
        self.assertGreaterEqual(validas, 47)

    def test_fuera_de_alcance(self):
        """El plano existe, pero ||T|| = 19.80 > l1 + l2."""
        s = fabrik.resolver(np.array([14.0, -14.0, 4.0]), 0.0, 90.0, 0.0, 0.0)
        self.assertFalse(s.valida)
        self.assertTrue(s.planos)
        self.assertTrue(all(not p.alcanzable for p in s.planos))

    def test_mejor_intento_5_5_7(self):
        """El plano de -139.05° no llega por los límites y guarda la iteración de menor error."""
        s = fabrik.resolver(np.array([5.0, 5.0, 7.0]), 0.0, 90.0, HOME[1], HOME[2])
        c = s.planos[0].ejecucion
        self.assertFalse(s.valida)
        self.assertAlmostEqual(s.planos[0].theta0, -139.05, delta=0.005)
        self.assertAlmostEqual(c.mejor_error, 2.1644, delta=0.0005)
        self.assertAlmostEqual(c.mejor_theta1, -11.0, delta=0.005)
        self.assertAlmostEqual(c.mejor_theta2, -184.32, delta=0.005)
        self.assertEqual((c.motivo, c.iteraciones), ("eta", 3))

    def test_regla_del_codo(self):
        """Las fronteras de la regla del codo y el espejo módulo 360°."""
        r = experimentos.regla_del_codo.calcular()
        self.assertAlmostEqual(r["frontera_pinza"], 111.34, delta=0.005)   # donde alpha llega a 8°, el tope del codo
        self.assertLess(r["max_dif_s"], 1e-9)
        self.assertEqual([caso["theta4"] for caso in r["espejos"]], [140.0, 60.0])
        for caso in r["espejos"]:   # theta4 = 140 con theta2 = -12 y theta4 = 60 con theta2 = -176
            self.assertLess(caso["s_antes"], 0)
            self.assertAlmostEqual(caso["theta2_espejo"], caso["formula"], places=6)
            self.assertTrue(caso["valido"])
            self.assertLess(caso["dif_punta"], 1e-9)


if __name__ == "__main__":
    unittest.main()
