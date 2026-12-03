/**
 * @file
 * @brief Este archivo es común para todas las versiones del algoritmo de FABRIK.
 *
 * Implementación de la cadena virtual, el Paso 0, el Paso 1 (planos candidatos), el recorte
 * angular, la cadena estirada, el control final y la resolución de los planos en orden. Cada
 * versión pone su propio paso de iteración.
 *
 * En la simulación es plano.py. Implementación J1.
 */
#include "plano.h"
#include "cinematica.h"
#include "configuracion.h"
#include "servos.h"
#include <math.h>
#include <string.h> // Para memcpy

static const double D2R = M_PI / 180;

Vector2D sumar(Vector2D a, Vector2D b) {
    Vector2D v = {a.r + b.r, a.h + b.h};
    return v;
}

Vector2D restar(Vector2D a, Vector2D b) {
    Vector2D v = {a.r - b.r, a.h - b.h};
    return v;
}

Vector2D por(double k, Vector2D v) {
    Vector2D w = {k * v.r, k * v.h};
    return w;
}

Vector2D dividir(Vector2D v, double k) {
    Vector2D w = {v.r / k, v.h / k};
    return w;
}

double norma(Vector2D v) {
    return sqrt(v.r * v.r + v.h * v.h);
}

double producto_escalar(Vector2D a, Vector2D b) {
    return a.r * b.r + a.h * b.h;
}

Vector2D u2(double g) {
    Vector2D v = {cos(g * D2R), sin(g * D2R)};
    return v;
}

double ang(Vector2D v) {
    return atan2(v.h, v.r) / D2R;
}

/**
 * @brief a módulo b, entre 0 y b, para b > 0.
 *
 * @param a El dividendo.
 * @param b El divisor, mayor que 0.
 * @return El resto, de 0 a b.
 */
static double modulo(double a, double b) {
    double m = fmod(a, b);
    return m < 0 ? m + b : m;
}

/**
 * @brief Lleva un ángulo en grados a [-180, 180).
 *
 * @param a Ángulo en grados.
 * @return El mismo ángulo, entre -180 (incluido) y 180.
 */
static double norm180(double a) {
    return modulo(a + 180, 360) - 180;
}

CadenaVirtual cadena_virtual(double theta3, double theta4) {
    double pose_cero[5] = {0.0, 0.0, 0.0, theta3, theta4};
    Geometria g;
    cinematica_directa(pose_cero, false, &g);
    Vector3D *p = g.puntos;
    Vector2D v = {p[5][0] - p[2][0], p[5][2] - p[2][2]};
    CadenaVirtual cadena = {.l1 = np_linalg_norm(p[2], p[1]), .l2 = hypot(v.r, v.h), .alfa = ang(v),
                            .d = p[5][1], .z_hombro = p[1][2]};
    return cadena;
}

int planos_candidatos(const Vector3D objetivo, double d, double planos[2][2]) {
    double x = objetivo[0], y = objetivo[1];
    double rho = hypot(x, y);
    if (rho < fabs(d)) {
        return 0;
    }
    double rango[2];
    rango_modelo(0, rango);
    int signos[2] = {1, -1};
    int n = 0;
    for (int i = 0; i < 2; i++) {
        double r_c = signos[i] * sqrt(rho * rho - d * d);
        double theta0 = norm180(atan2(y, x) / D2R - atan2(d, r_c) / D2R);
        if (en_rango(theta0, rango[0], rango[1])) {
            // Escrito dentro del rango de la base, que puede pasar de -180 grados.
            bool recorte;
            planos[n][0] = ajustar_angulo(theta0, rango[0], rango[1], &recorte);
            planos[n][1] = r_c;
            n++;
        }
    }
    return n;
}

Vector2D objetivo_en_plano(const Vector3D objetivo, double r_c, CadenaVirtual cadena) {
    Vector2D T = {r_c, objetivo[2] - cadena.z_hombro};
    return T;
}

bool alcanzable(Vector2D T, CadenaVirtual cadena) {
    return norma(T) <= cadena.l1 + cadena.l2;
}

void cadena_estirada(const Vector3D objetivo, CadenaVirtual cadena, double angulos[3]) {
    double x = objetivo[0], y = objetivo[1], z = objetivo[2];
    double rho = hypot(x, y);
    double r_c = sqrt(fmax(rho * rho - cadena.d * cadena.d, 0.0));
    Vector2D v = {r_c, z - cadena.z_hombro};
    angulos[0] = norm180(atan2(y, x) / D2R - atan2(cadena.d, r_c) / D2R);
    angulos[1] = ang(v);
    angulos[2] = -cadena.alfa;
}

double ajustar_angulo(double a, double lo, double hi, bool *recorte) {
    a = lo + modulo(a - lo, 360.0);
    if (a <= hi + 1e-9) {
        *recorte = false;
        return a;
    }
    *recorte = true;
    return (a - hi) <= (lo + 360.0 - a) ? hi : lo;
}

bool en_rango(double a, double lo, double hi) {
    double tol = 1e-6;  // tolerancia en grados
    a = lo + modulo(a - lo, 360.0);
    return a <= hi + tol || a >= lo + 360.0 - tol;
}

void rangos_fabrik(double rangos[3][2]) {
    for (int i = 0; i < 3; i++) {
        rango_modelo(i, rangos[i]);
    }
}

bool es_valida(const Vector3D objetivo, const double angulos[5], double error) {
    if (error > EPSILON) {
        return false;
    }
    double rangos[3][2];
    rangos_fabrik(rangos);
    for (int i = 0; i < 3; i++) {
        if (!en_rango(angulos[i], rangos[i][0], rangos[i][1])) {
            return false;
        }
    }
    Geometria g;
    cinematica_directa(angulos, false, &g);
    return np_linalg_norm(g.puntos[5], objetivo) <= EPSILON + 1e-9;
}

SolucionPlano resolver_plano(FuncionIterar iterar, const Vector3D objetivo, double theta0, double r_c,
                             CadenaVirtual cadena, double theta3, double theta4, double theta1_ini,
                             double theta2_ini) {
    Vector2D T = objetivo_en_plano(objetivo, r_c, cadena);
    if (!alcanzable(T, cadena)) {
        SolucionPlano solucion = {.theta0 = theta0, .r_c = r_c, .alcanzable = false};
        return solucion;
    }
    Ejecucion ejecucion = iterar(T, cadena, theta1_ini, theta2_ini, false);
    double theta1 = ejecucion.theta1, theta2 = ejecucion.theta2, error = ejecucion.error;
    SolucionPlano solucion = {theta0, r_c, true, ejecucion, {theta0, theta1, theta2, theta3, theta4}, error, false};
    solucion.valida = es_valida(objetivo, solucion.angulos, error);
    return solucion;
}

Solucion resolver_planos(FuncionIterar iterar, const Vector3D objetivo, double theta3, double theta4,
                         double theta1_ini, double theta2_ini) {
    CadenaVirtual cadena = cadena_virtual(theta3, theta4);
    double candidatos[2][2];
    int n = planos_candidatos(objetivo, cadena.d, candidatos);
    Solucion resultado = {.valida = false, .angulos = {NAN, NAN, NAN, NAN, NAN}, .error = NAN, .n_planos = 0};
    for (int i = 0; i < n; i++) {
        SolucionPlano solucion = resolver_plano(iterar, objetivo, candidatos[i][0], candidatos[i][1], cadena,
                                                theta3, theta4, theta1_ini, theta2_ini);
        resultado.planos[resultado.n_planos++] = solucion;
        if (solucion.valida) {
            resultado.valida = true;
            memcpy(resultado.angulos, solucion.angulos, sizeof(resultado.angulos));
            resultado.error = solucion.error;
            return resultado;
        }
    }
    return resultado;
}
