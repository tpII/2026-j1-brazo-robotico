"""Los números de los informes que salen de miles de poses u objetivos, y los objetivos mismos.

Los lentos se saltean con: RAPIDO=1 python -m unittest discover -s tests
Implementación J1.
"""
import os
import unittest

import numpy as np

import cinematica
import experimentos
import experimentos.medicion_busqueda
import experimentos.medicion_versiones
import experimentos.reglas_esferas

LENTO = unittest.skipIf(os.environ.get("RAPIDO") == "1", "test lento (RAPIDO=1)")


class TestObjetivos(unittest.TestCase):
    """Los 2000 objetivos de las mediciones (semilla 12345)."""
    def test_mismos_casos_con_la_pinza_al_azar(self):
        """Los ángulos y las poses de inicio de siempre; la pinza se sortea al final y p5 sale de los cinco ángulos."""
        objetivos = experimentos.objetivos_medicion()
        self.assertEqual(len(objetivos), 2000)
        primero = objetivos[0]
        np.testing.assert_allclose(primero["angulos"][:4], [-151.07951595590947, 46.01650114775552,
                                                            -44.474217680107856, 49.725840735175424], atol=1e-12)
        np.testing.assert_allclose(primero["inicio_azar"], [59.39971910834362, -128.09349298405078], atol=1e-12)
        pinzas = np.array([o["angulos"][4] for o in objetivos])
        self.assertTrue(np.all((pinzas >= 4) & (pinzas <= 184)))
        self.assertGreater(pinzas.std(), 45)   # uniforme en [4°, 184°]: unos 52°
        for o in objetivos[:50]:
            np.testing.assert_allclose(cinematica.cinematica_directa(o["angulos"]).puntos[5], o["objetivo"], atol=1e-12)


@LENTO
class TestMedicion(unittest.TestCase):
    """Los números que salen de miles de poses u objetivos; tardan alrededor de un minuto."""
    def test_reglas_esferas(self):
        """Las reglas de las esferas con 100000 poses al azar."""
        r = experimentos.reglas_esferas.calcular()
        self.assertEqual(r["n"], 100000)
        self.assertEqual(r["revisados"], {"(0, 2)": 11944, "(0, 3)": 20209, "(0, 4)": 22145, "(1, 3)": 21168,
                                          "(1, 4)": 18302})

    def test_versiones(self):
        """Cuántos objetivos resuelve cada versión y cuántas iteraciones usa la v3."""
        r = experimentos.medicion_versiones.calcular()
        esperado = {"v1": (920, 1429), "v1+espejo": (1947, 1895), "v2": (980, 1508), "v3": (1975, 1972)}
        for version, (cero, azar) in esperado.items():
            self.assertEqual((r[version]["cero"]["resueltos"], r[version]["azar"]["resueltos"]), (cero, azar), version)
        self.assertAlmostEqual(r["v3"]["cero"]["iteraciones"], 3.25, delta=0.005)   # «3.2 iteraciones»

    def test_busqueda_y_k_max(self):
        """La búsqueda sobre los 2000 objetivos y los cortes por k_max."""
        r = experimentos.medicion_busqueda.calcular()
        self.assertEqual((r["neutra"], r["resueltos"], r["con_muneca"]), (1631, 1991, 141))   # 81.55 % y 99.55 %
        self.assertAlmostEqual(r["posiciones_promedio"], 7.926, delta=0.0005)  # «7.9 posiciones»
        self.assertEqual((r["posiciones_mediana"], r["posiciones_maximo"]), (1.0, 307))
        self.assertAlmostEqual(r["iteraciones_promedio"], 26.6905, delta=0.0005)  # «26.7 iteraciones»
        self.assertEqual(r["iteraciones_mediana"], 2.0)
        self.assertEqual((r["no_llegan"], r["por_kmax"], r["por_eta"]), (11907, 1054, 10853))
        self.assertEqual((r["kmax_con_recortes"], r["kmax_tope_codo"]), (540, 132))
        # Nueve del lado +y, cerca de la base, que no llegan inclinándose hacia atrás.
        self.assertEqual([f["indice"] for f in r["fallas"]], [226, 696, 846, 853, 947, 1228, 1238, 1356, 1363])
        self.assertEqual({f["estado"] for f in r["fallas"]}, {"bloqueado_por_limites"})
        e = r["ejemplo"]
        self.assertFalse(e["valida_neutra"])
        self.assertAlmostEqual(e["error_neutra"], 0.80, delta=0.005)
        self.assertEqual((e["estado"], e["muneca"], e["pinza"], e["posiciones"]), ("ok", 0.0, 140.0, 10))
        self.assertAlmostEqual(e["error"], 0.41, delta=0.005)


if __name__ == "__main__":
    unittest.main()
