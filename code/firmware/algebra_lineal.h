/**
 * @file
 * @brief Rotaciones y traslaciones 4x4 en coordenadas homogéneas.
 *
 * Archivo de 2025 (grupo J5, code/C/main/algebra_lineal.h). En la simulación es algebra_lineal.py.
 */
#ifndef ALGEBRA_LINEAL_H
#define ALGEBRA_LINEAL_H

#include "numpy.h" // Incluye tipos como Matrix4x4, Vector3D, Vector4D y placeholders de NumPy

#ifdef __cplusplus
extern "C" {
#endif

// --- Definición de macro math.radians ---
#define math_radians(grados) ((grados) * (M_PI / 180.0))

// --- Funciones de Álgebra Lineal traducidas ---

/**
 * @brief Rotación 4x4 alrededor del eje X.
 *
 * @param[out] R Donde se escribe la matriz homogénea 4x4 de la rotación.
 * @param angulo_grados Ángulo en grados, positivo según la regla de la mano derecha.
 */
void matriz_rotacion_x(Matrix4x4 R, double angulo_grados);

/**
 * @brief Rotación 4x4 alrededor del eje Y.
 *
 * @param[out] R Donde se escribe la matriz homogénea 4x4 de la rotación.
 * @param angulo_grados Ángulo en grados, positivo según la regla de la mano derecha.
 */
void matriz_rotacion_y(Matrix4x4 R, double angulo_grados);

/**
 * @brief Rotación 4x4 alrededor del eje Z.
 *
 * @param[out] R Donde se escribe la matriz homogénea 4x4 de la rotación.
 * @param angulo_grados Ángulo en grados, positivo según la regla de la mano derecha.
 */
void matriz_rotacion_z(Matrix4x4 R, double angulo_grados);

/**
 * @brief Genera la matriz de traslación 4x4.
 *
 * @param[out] T Donde se escribe la matriz homogénea 4x4 que le suma (tx, ty, tz) a un punto.
 * @param tx Traslación en x (cm).
 * @param ty Traslación en y (cm).
 * @param tz Traslación en z (cm).
 */
void matriz_traslacion(Matrix4x4 T, double tx, double ty, double tz);

/**
 * @brief Aplica la matriz de transformación a una coordenada 3D local.
 *
 * @param[out] resultado Donde se escribe el punto (x, y, z) en el marco global.
 * @param matriz_transformada Matriz homogénea 4x4 que lleva del marco local al global.
 * @param coordenada_local El punto (x, y, z) en el marco local.
 */
void aplicar_transformada(Vector3D resultado, const Matrix4x4 matriz_transformada, const Vector3D coordenada_local);

#ifdef __cplusplus
}
#endif

#endif // ALGEBRA_LINEAL_H
