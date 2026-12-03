/**
 * @file
 * @brief Pulsos, grados del servo y grados del modelo, con las tablas de configuracion.c.
 *
 * En la simulación es servos.py. Implementación J1.
 */
#ifndef SERVOS_H
#define SERVOS_H

#ifdef __cplusplus
extern "C" {
#endif

/**
 * @brief Grados del servo i para un pulso.
 *
 * Interpola en la tabla de calibración del servo y recorta en los extremos de la tabla.
 *
 * @param i Índice del servo (0 a 4).
 * @param us Ancho de pulso en us.
 * @return Los grados del servo, de 0 a 180.
 */
double pulso_a_servo(int i, int us);

/**
 * @brief Pulso que da s grados en el servo i.
 *
 * Usa la misma tabla que pulso_a_servo, al revés.
 *
 * @param i Índice del servo (0 a 4).
 * @param s Grados del servo; se recorta al rango de la tabla.
 * @return El pulso en us, sin redondear.
 */
double servo_a_pulso(int i, double s);

/**
 * @brief Grados del modelo a partir de grados del servo: theta = signo * s + desvío.
 *
 * @param i Índice del servo (0 a 4).
 * @param s Grados del servo.
 * @return Los grados del modelo.
 */
double servo_a_modelo(int i, double s);

/**
 * @brief Grados del servo a partir de grados del modelo, la inversa de servo_a_modelo.
 *
 * @param i Índice del servo (0 a 4).
 * @param theta Grados del modelo.
 * @return Los grados del servo.
 */
double modelo_a_servo(int i, double theta);

/**
 * @brief Rango del servo i en grados del servo, con los pulsos que permite configuracion.c.
 *
 * @param i Índice del servo (0 a 4).
 * @param[out] rango Donde se escriben el mínimo y el máximo.
 */
void rango_servo(int i, double rango[2]);

/**
 * @brief Rango del servo i en grados del modelo.
 *
 * @param i Índice del servo (0 a 4).
 * @param[out] rango Donde se escriben el mínimo y el máximo.
 */
void rango_modelo(int i, double rango[2]);

/**
 * @brief La pose del home del firmware (SERVO_HOME_US) en grados del modelo.
 *
 * @param[out] pose Donde se escriben los cinco ángulos.
 */
void home_modelo(double pose[5]);

/**
 * @brief Los cinco pulsos enteros para una pose del modelo.
 *
 * Redondea con los medios hacia arriba y recorta a los pulsos de configuracion.c.
 *
 * @param pose Los cinco ángulos del modelo, en grados.
 * @param[out] pulsos Donde se escriben los cinco pulsos en us.
 */
void pulsos_de(const double pose[5], int pulsos[5]);

#ifdef __cplusplus
}
#endif

#endif // SERVOS_H
