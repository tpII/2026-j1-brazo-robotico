/**
 * @file
 * @brief Los tipos de vectores y matrices y las funciones de NumPy que usa la cinemática.
 *
 * Archivo de 2025 (grupo J5, code/C/main/numpy.h). En la simulación se usa NumPy.
 */
#ifndef NUMPY_H
#define NUMPY_H

#include <math.h>

#ifdef __cplusplus
extern "C" {
#endif

// Definiciones de tipos (basadas en los arrays que simulan NumPy)
typedef double Matrix4x4[4][4];  ///< matriz 4x4, como las homogéneas de la cinemática
typedef double Vector3D[3];      ///< punto o vector (x, y, z)
typedef double Vector4D[4];      ///< punto (x, y, z, w) en coordenadas homogéneas

/**
 * @brief El coseno, como np.cos.
 *
 * @param angulo_rad Ángulo en radianes.
 * @return El coseno del ángulo.
 */
double np_cos(double angulo_rad);

/**
 * @brief El seno, como np.sin.
 *
 * @param angulo_rad Ángulo en radianes.
 * @return El seno del ángulo.
 */
double np_sin(double angulo_rad);

/**
 * @brief La matriz identidad, como np.eye(size).
 *
 * @param[out] M Donde se escribe la matriz.
 * @param size Cuántas filas y columnas se llenan; 4 para una Matrix4x4.
 */
void np_eye(Matrix4x4 M, int size);

/**
 * @brief La matriz identidad, como np.identity(size); es lo mismo que np_eye.
 *
 * @param[out] T Donde se escribe la matriz.
 * @param size Cuántas filas y columnas se llenan; 4 para una Matrix4x4.
 */
void np_identity(Matrix4x4 T, int size);

/**
 * @brief Un punto 3D con una cuarta coordenada, como np.append(coordenada_local, value).
 *
 * @param[out] p_local_homogeneo Donde se escribe el vector (x, y, z, value).
 * @param coordenada_local El punto (x, y, z).
 * @param value La cuarta coordenada; 1 para un punto en coordenadas homogéneas.
 */
void np_append(Vector4D p_local_homogeneo, const Vector3D coordenada_local, double value);

/**
 * @brief Una matriz 4x4 por un vector de cuatro coordenadas, como matriz_transformada @ p_local_homogeneo.
 *
 * @param[out] p_global_homogeneo Donde se escribe el resultado.
 * @param matriz_transformada La matriz 4x4.
 * @param p_local_homogeneo El vector de cuatro coordenadas.
 */
void np_matmul(Vector4D p_global_homogeneo, const Matrix4x4 matriz_transformada, const Vector4D p_local_homogeneo);

/**
 * @brief El producto de dos matrices 4x4, como A @ B.
 *
 * @param[out] result Donde se escribe A @ B.
 * @param A La matriz de la izquierda.
 * @param B La matriz de la derecha.
 */
void np_matmul_4x4_4x4(Matrix4x4 result, const Matrix4x4 A, const Matrix4x4 B);

#ifdef __cplusplus
}
#endif

#endif // NUMPY_H
