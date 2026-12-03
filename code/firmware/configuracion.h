/**
 * @file
 * @brief Datos del brazo y parámetros del firmware.
 *
 * Archivo de 2025 (grupo J5, code/C/main/configuracion.h). En la simulación es configuracion.py.
 */
#ifndef CONFIGURACION_H
#define CONFIGURACION_H

#include "algebra_lineal.h" // Incluye tipos como Matrix4x4, Vector3D, Vector4D y numpy.h
#include <stdbool.h>       // Para usar bool (Traduciendo el True/False)

#ifdef __cplusplus
extern "C" {
#endif

// --- 1. CONFIGURACIÓN GENERAL --- //
extern const Vector3D T_BASE_GLOBAL; ///< posición de la base en el marco global


// Para abajo es implementado por el grupo J1.

// --- 2. PISO Y TOLERANCIA --- //
extern const double PLANO_PISO_Z;  ///< altura de la mesa (cm)
extern const double TOL_COLISION;  ///< tolerancia numérica de los choques (cm)

// --- 3. SERVOS MG90S --- //
extern const int SERVO_MIN_US[5];   ///< pulso mínimo de cada servo (us)
extern const int SERVO_MAX_US[5];   ///< pulso máximo de cada servo (us)
extern const int SERVO_HOME_US[5];  ///< pulsos del home, la pose en la que arranca el brazo (us)

/** @brief Un punto de una tabla de calibración: el pulso y los grados del servo. */
typedef struct {
    int us;         ///< el pulso (us)
    double grados;  ///< los grados del servo con ese pulso
} PuntoCalibracion;

extern const PuntoCalibracion LUT_POR_SERVO[5][5];  ///< la tabla de calibración de cada servo, medida en el brazo

extern const int SIGNO_MODELO[5];      ///< el signo de cada servo en theta = signo * s + desvío
extern const double DESVIO_MODELO[5];  ///< el desvío de cada servo en theta = signo * s + desvío (grados)

// --- 4. FABRIK Y BÚSQUEDA --- //
extern const double EPSILON;        ///< el error que se acepta (cm)
extern const double ETA;            ///< si p5 se mueve menos que esto entre dos iteraciones, dejó de moverse (cm)
extern const int K_MAX;             ///< iteraciones como máximo
extern const double PASO_BUSQUEDA;  ///< grados entre posiciones de la muñeca y de la pinza
extern const double MUNECA_NEUTRA;  ///< la posición neutra de la muñeca (grados del modelo)
extern const double PINZA_NEUTRA;   ///< la posición neutra de la pinza, alineada con el antebrazo (grados del modelo)

// --- 5. MOVIMIENTO --- //
extern const double DT;                    ///< tiempo entre pasos del movimiento (s)
extern const double VEL_MAX_ARTICULACION;  ///< velocidad máxima de cada articulación (°/s)
extern const double VEL_MAX_PUNTO;         ///< velocidad máxima de p1 a p5 y de los centros de las esferas (cm/s)
extern const double T_RAMPA;               ///< duración de las rampas para arrancar y para frenar (s)

// --- 6 y 7. MEDIDAS DEL BRAZO REAL --- //
// Posición del final de cada eslabón en su marco local (cm).
extern const Vector3D SALTO_0;  ///< de la base al hombro (p0 a p1)
extern const Vector3D SALTO_1;  ///< del hombro al codo (p1 a p2)
extern const Vector3D SALTO_2;  ///< del codo a la muñeca (p2 a p3)
extern const Vector3D SALTO_3;  ///< de la muñeca al eje del servo 4 (p3 a p4)
extern const Vector3D SALTO_4;  ///< del eje del servo 4 a la punta de la pinza (p4 a p5)

extern const Vector3D *SALTO_ESLABONES[5];  ///< los cinco saltos, en orden

// --- 8. ESFERAS DE COLISIÓN --- //
extern const double RADIO_ESFERA;               ///< el radio de todas las esferas de colisión (cm)
extern const int CANTIDAD_ESFERAS[5];           ///< cuántas esferas tiene cada eslabón
extern const Vector3D esferas_local[5][5];      ///< los centros locales, CANTIDAD_ESFERAS[i] en el eslabón i
extern const int MATRIZ_COLISIONES[5][5];       ///< 1 si se revisa el choque entre los eslabones i y j
extern const double TOPE_CODO;                  ///< con el codo más cerrado que esto (grados), el antebrazo toca el brazo
extern const double CAJA_PALA[3][2];            ///< caja de la pala (cm): sus 8 esquinas se revisan contra la mesa

#ifdef __cplusplus
}
#endif

#endif // CONFIGURACION_H
