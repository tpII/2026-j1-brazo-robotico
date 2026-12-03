"""centralizador.py: el módulo central de lógica.

Implementación J1.
"""
import json
import math
import unittest
from unittest import mock

import numpy as np

import centralizador
import colisiones
import servos
import trayectoria

OBJ_OK = (5.0, -5.0, 7.0)   # llega con los choques activados
# Extremos libres y camino que choca (tests/test_trayectoria.py).
PAR_QUE_CHOCA = ((-90.0, 40.0, -100.0, -90.0, 0.0), (-90.0, 40.0, -100.0, -90.0, 180.0))


def _nuevo():
    """Un centralizador recién iniciado.

    Returns:
        El Centralizador, con el brazo en el home.
    """
    c = centralizador.Centralizador()
    c.iniciar()
    return c


def _hasta_quieto(c):
    """Avanza el movimiento hasta que el brazo deja de moverse.

    Args:
        c: el Centralizador.
    """
    while c.telemetria()["estado"] == "moviendo":
        c.avanzar()


class TestCentralizador(unittest.TestCase):
    """El centralizador: pedidos, pasos, Detener y telemetría."""
    def test_iniciar(self):
        """Arranca quieto, con los pulsos del home y sin resultado."""
        t = _nuevo().telemetria()
        self.assertEqual((t["estado"], t["pulsos_us"], t["resultado"]), ("quieto", [1647, 2006, 1199, 1655, 450], None))

    def test_pedir_y_llegar(self):
        """Un objetivo alcanzable mueve el brazo paso a paso hasta que queda quieto."""
        c = _nuevo()
        r = c.pedir_objetivo(*OBJ_OK)
        self.assertEqual((r["resultado"], c.telemetria()["estado"]), ("ok", "moviendo"))
        n = 0
        while c.telemetria()["estado"] == "moviendo":
            c.avanzar()
            n += 1
        self.assertEqual(c.telemetria()["estado"], "quieto")
        self.assertEqual(n, len(c._pasos))

    def test_ocupado(self):
        """Mientras el brazo se mueve, un objetivo nuevo se responde como ocupado."""
        c = _nuevo()
        c.pedir_objetivo(*OBJ_OK)
        c.avanzar()
        self.assertEqual(c.pedir_objetivo(5.0, 5.0, 7.0)["resultado"], "ocupado")
        self.assertEqual(c.telemetria()["objetivo"], list(OBJ_OK))
        self.assertEqual(c.telemetria()["resultado"], "ok")   # la telemetría sigue mostrando el movimiento en curso

    def test_detener_y_seguir(self):
        """Detener frena el brazo donde está, y el próximo objetivo se busca desde ahí."""
        c = _nuevo()
        c.detener()
        self.assertEqual(c.telemetria()["estado"], "quieto")
        c.pedir_objetivo(*OBJ_OK)
        for _ in range(10):
            c.avanzar()
        c.detener()
        quieta = c.telemetria()["angles"]
        c.avanzar()
        self.assertEqual((c.telemetria()["estado"], c.telemetria()["angles"]), ("detenido", quieta))
        self.assertEqual(c.pedir_objetivo(*OBJ_OK)["resultado"], "ok")   # busca desde donde quedó

    def test_mismo_punto(self):
        """Pedir el punto donde ya está el brazo responde ok y el brazo queda quieto."""
        c = _nuevo()
        c.pedir_objetivo(*OBJ_OK)
        _hasta_quieto(c)
        self.assertEqual(c.pedir_objetivo(*OBJ_OK)["resultado"], "ok")
        _hasta_quieto(c)
        self.assertEqual(c.telemetria()["estado"], "quieto")

    def test_entrada_rechazada(self):
        """Un objetivo bajo el piso, NaN o infinito se rechaza sin cambiar nada."""
        c = _nuevo()
        antes = c.telemetria()
        for x, y, z in ((6.0, -3.0, -1.0), (float("nan"), 0.0, 5.0), (0.0, float("inf"), 5.0)):
            with self.assertRaises(ValueError):
                c.pedir_objetivo(x, y, z)
        self.assertEqual(c.telemetria(), antes)

    def test_no_alcanza_no_se_mueve(self):
        """Si no llega, el brazo no se mueve y la telemetría trae la silueta del mejor intento."""
        c = _nuevo()
        antes = c.telemetria()["angles"]
        self.assertEqual(c.pedir_objetivo(5.0, 5.0, 7.0)["resultado"], "bloqueado_por_limites")
        t = c.telemetria()
        self.assertEqual((t["estado"], t["angles"]), ("quieto", antes))
        self.assertIsNotNone(t["silueta"])
        self.assertAlmostEqual(t["silueta"]["error_cm"], 2.1395, delta=0.0005)   # «mejor intento a 2.140 cm»
        self.assertEqual(np.shape(t["silueta"]["marcos"]), (5, 3, 4))

    def test_bloqueado_marca_el_servo_en_el_tope(self):
        """En el mejor intento hacia (5, 5, 7) el hombro quedó en su tope de -11°: es el servo que no deja llegar."""
        c = _nuevo()
        c.pedir_objetivo(5.0, 5.0, 7.0)
        self.assertEqual(c.telemetria()["silueta"]["servos_fuera_de_rango"], [False, True, False, False, False])

    def test_fuera_de_alcance_marca_los_angulos_fuera_de_rango(self):
        """La cadena estirada hacia (19, 6, 1) no respeta los límites: la base apunta a 19° y el codo queda recto, en 0°."""
        c = _nuevo()
        self.assertEqual(c.pedir_objetivo(19.0, 6.0, 1.0)["resultado"], "fuera_de_alcance")
        self.assertEqual(c.telemetria()["silueta"]["servos_fuera_de_rango"], [True, False, True, False, False])

    def test_fuera_de_alcance_en_el_tope_no_se_marca(self):
        """La cadena estirada con la base y el hombro justo en sus topes (-12° y -11°) no los marca; el codo recto, sí."""
        base, hombro = math.radians(-12.0), math.radians(-11.0)
        r_c, d = 18.0, -0.5   # el objetivo, a 18 cm en el plano y con p5 0.5 cm al costado
        x, y = r_c * math.cos(base) - d * math.sin(base), r_c * math.sin(base) + d * math.cos(base)
        c = _nuevo()
        self.assertEqual(c.pedir_objetivo(x, y, 4.58 + r_c * math.tan(hombro))["resultado"], "fuera_de_alcance")
        self.assertEqual(c.telemetria()["silueta"]["servos_fuera_de_rango"], [False, False, True, False, False])

    def test_colision_no_marca_servos(self):
        """Una pose que choca respeta los rangos, aunque el hombro esté en un tope."""
        self.assertEqual(centralizador._servos_fuera_de_rango("colision", (-90.0, 180.0, -90.0, 0.0, 90.0)),
                         [False] * 5)

    def test_telemetria(self):
        """La telemetría tiene las claves de J5 y las nuevas, y se puede pasar a JSON."""
        c = _nuevo()
        c.pedir_objetivo(*OBJ_OK)
        t = c.telemetria()
        json.dumps(t)
        for clave in ("angles", "collision_detected", "colliding_centers", "sphere_radius", "spheres"):   # las de J5
            self.assertIn(clave, t)
        self.assertEqual([len(e) for e in t["spheres"]], [4, 5, 4, 1, 3])
        self.assertEqual(t["sphere_radius"], 1.5)
        self.assertEqual(len(t["puntos"]), 6)
        self.assertEqual(np.shape(t["marcos"]), (5, 3, 4))   # para dibujar el brazo 3D
        self.assertIsNotNone(t["pose_final"])
        self.assertEqual(np.shape(t["pose_final"]["marcos"]), (5, 3, 4))
        self.assertIsNone(t["silueta"])
        self.assertEqual(set(t["metricas"]), {"posiciones", "ejecuciones", "iteraciones", "iteraciones_totales", "tiempo_ms"})

    def test_velocidad_en_el_movimiento(self):
        """En cada paso ninguna articulación gira más de 2.4° (120 °/s en 20 ms)."""
        c = _nuevo()
        c.pedir_objetivo(*OBJ_OK)
        antes = c.telemetria()["angles"]
        while c.telemetria()["estado"] == "moviendo":
            c.avanzar()
            ahora = c.telemetria()["angles"]
            self.assertLessEqual(max(abs(a - b) for a, b in zip(ahora, antes)), 2.4 + 1e-9)
            antes = ahora

    def test_home_vuelve(self):
        """Desde una pose libre, Home lleva el brazo hasta la pose del home."""
        c = _nuevo()
        c.pedir_objetivo(*OBJ_OK)
        _hasta_quieto(c)
        self.assertEqual(c.pedir_home(), {"resultado": "ok", "estado": "moviendo"})
        _hasta_quieto(c)
        self.assertEqual(c.angulos, servos.home_modelo())

    def test_home_con_un_camino_que_choca_no_se_mueve(self):
        """Si un paso del camino a home choca, el brazo no se mueve y la silueta es ese paso.

        Con las medidas de hoy ningún camino a home choca, así que el home se cambia por una pose
        libre a la que se llega por un camino que choca.
        """
        a, b = PAR_QUE_CHOCA
        pasos = trayectoria.planificar(a, b).pasos
        paso = pasos[trayectoria.primer_choque(pasos)]
        c = _nuevo()
        c.angulos = a
        with mock.patch.object(servos, "home_modelo", return_value=b):
            self.assertEqual(c.pedir_home(), {"resultado": "colision", "estado": "quieto"})
        t = c.telemetria()
        self.assertEqual((t["estado"], t["resultado"], t["angles"]), ("quieto", "colision", list(a)))
        self.assertEqual(t["silueta"]["angles"], list(paso))
        self.assertEqual(t["silueta"]["esferas_en_choque"], [list(i) for i in colisiones.detectar_colisiones(paso).esferas])


if __name__ == "__main__":
    unittest.main()
