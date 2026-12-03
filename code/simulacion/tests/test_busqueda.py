"""busqueda.py: muñeca y pinza, planos, silueta y resultado.

Implementación J1.
"""
import unittest

import numpy as np

import busqueda
import colisiones
import experimentos
import servos
import trayectoria

HOME = servos.home_modelo()
ESTADOS = {"ok", "fuera_de_alcance", "bloqueado_por_limites", "colision"}
OBJETIVOS = experimentos.objetivos_medicion()
# Índices de OBJETIVOS hallados recorriéndolos en orden con la búsqueda.
INDICE_RESCATADO = 3   # el primero cuya primera solución choca, pero otra pose válida no
INDICE_COLISION = 1    # el primero en que todas sus poses válidas chocan
# Extremos libres y camino que choca (tests/test_trayectoria.py).
PAR_QUE_CHOCA = ((-90.0, 40.0, -100.0, -90.0, 0.0), (-90.0, 40.0, -100.0, -90.0, 180.0))


def _choca(pose):
    """Si una pose choca.

    Args:
        pose: los cinco ángulos del modelo, en grados.

    Returns:
        True si choca entre eslabones o contra la mesa.
    """
    return colisiones.detectar_colisiones(pose).hay_choque


class TestBusquedaSinChoques(unittest.TestCase):
    """La búsqueda sin revisar choques, el modo con el que se midieron los informes."""
    def test_posiciones(self):
        """Las 324 posiciones en orden: la neutra, la pinza de a 10° y después cada muñeca con cada pinza."""
        p = busqueda.posiciones_busqueda()
        self.assertEqual(len(p), 324)
        self.assertEqual(p[:3], [(0.0, 90.0), (0.0, 100.0), (0.0, 80.0)])
        self.assertEqual(p[16:21], [(0.0, 10.0), (0.0, 180.0), (10.0, 90.0), (10.0, 100.0), (10.0, 80.0)])
        self.assertEqual(p[35:37], [(10.0, 180.0), (-10.0, 90.0)])
        self.assertEqual(p[-1], (100.0, 180.0))

    def test_muneca_con_la_pinza(self):
        """Del lado +y la base no apunta al objetivo: llega con la muñeca girada y la pinza inclinada."""
        r = busqueda.buscar(np.array([6.0, 1.0, 6.0]), HOME, revisar_colisiones=False)
        self.assertEqual(r.estado, "ok")
        self.assertEqual(r.angulos[3:], (40.0, 170.0))
        self.assertLessEqual(r.error, 0.5)

    def test_ejemplo_3_3_0(self):
        """(3, -3, 0) está sobre el piso, cerca de la base; se resuelve con la pinza en 140°, a 0.41 cm."""
        r = busqueda.buscar(np.array([3.0, -3.0, 0.0]), HOME, revisar_colisiones=False)
        self.assertEqual((r.estado, r.posiciones, r.iteraciones), ("ok", 10, 18))
        np.testing.assert_allclose(r.angulos, [-38.23, 74.58, -169.47, 0.0, 140.0], atol=0.005)
        self.assertAlmostEqual(r.error, 0.41, delta=0.005)

    def test_bloqueado_5_5_7(self):
        """La silueta es la iteración de menor error de todas."""
        r = busqueda.buscar(np.array([5.0, 5.0, 7.0]), HOME, revisar_colisiones=False)
        self.assertEqual(r.estado, "bloqueado_por_limites")
        self.assertAlmostEqual(r.silueta.error, 2.1395, delta=0.0005)
        np.testing.assert_allclose(r.silueta.angulos, [-145.20, -11.0, -184.42, 90.0, 80.0], atol=0.005)

    def test_fuera_de_alcance(self):
        """La silueta es la cadena estirada con la muñeca y la pinza neutras."""
        r = busqueda.buscar(np.array([20.0, 0.0, 3.0]), HOME, revisar_colisiones=False)
        self.assertEqual(r.estado, "fuera_de_alcance")
        self.assertEqual(r.silueta.angulos[3:], (0.0, 90.0))

    def test_objetivos_sobre_el_eje(self):
        """Un objetivo sobre el eje de la base termina en uno de los estados conocidos."""
        for o in ((0, 0, 9), (0, 0, 12), (0, 0, 20), (0, -2, 5)):
            self.assertIn(busqueda.buscar(np.array(o, float), HOME, revisar_colisiones=False).estado, ESTADOS)


class TestBusquedaConChoques(unittest.TestCase):
    """La búsqueda con choques."""

    def test_rescate(self):
        """Si la primera solución choca, la búsqueda sigue hasta otra pose que no choca."""
        o = OBJETIVOS[INDICE_RESCATADO]["objetivo"]
        sin = busqueda.buscar(o, HOME, revisar_colisiones=False)
        con = busqueda.buscar(o, HOME)
        self.assertTrue(_choca(sin.angulos))
        self.assertEqual(con.estado, "ok")
        self.assertFalse(_choca(con.angulos))

    def test_estado_colision(self):
        """Si todas las poses que llegan chocan, el estado es «colision» y la silueta marca las esferas."""
        r = busqueda.buscar(OBJETIVOS[INDICE_COLISION]["objetivo"], HOME)
        self.assertEqual(r.estado, "colision")
        self.assertTrue(r.silueta.colision.esferas)
        self.assertTrue(_choca(r.silueta.angulos))

    def test_revisar_pose(self):
        """Una pose libre se descarta si el camino desde la pose actual choca."""
        a, b = PAR_QUE_CHOCA   # b está libre, pero el camino desde a choca
        pasos = trayectoria.planificar(a, b).pasos
        s = busqueda.revisar_pose(b, a)
        self.assertEqual(s.angulos, pasos[trayectoria.primer_choque(pasos)])
        self.assertTrue(s.colision.esferas)
        self.assertIsNone(busqueda.revisar_pose(HOME[:4] + (90.0,), HOME))
        pose_que_choca = busqueda.buscar(OBJETIVOS[INDICE_RESCATADO]["objetivo"], HOME, revisar_colisiones=False).angulos
        self.assertEqual(busqueda.revisar_pose(pose_que_choca, HOME).angulos, pose_que_choca)

    def test_ok_siempre_libre(self):
        """Cuando el estado es «ok», ningún paso de la trayectoria choca."""
        for item in OBJETIVOS[:50]:
            r = busqueda.buscar(item["objetivo"], HOME)
            if r.estado == "ok":
                self.assertIsNone(trayectoria.primer_choque(r.pasos))
                self.assertEqual(r.pasos[-1], r.angulos)

    def test_objetivos_sobre_el_eje_con_choques(self):
        """Lo mismo, revisando los choques."""
        for o in ((0, 0, 9), (0, 0, 12), (0, 0, 20), (0, -2, 5)):
            self.assertIn(busqueda.buscar(np.array(o, float), HOME).estado, ESTADOS)


if __name__ == "__main__":
    unittest.main()
