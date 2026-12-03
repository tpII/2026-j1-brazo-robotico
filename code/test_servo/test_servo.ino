/**
 * @file
 * @brief Prueba de un servo MG90S solo, en el pin 18.
 *
 * Lo lleva a 1500 us y después lo mueve una y otra vez de 1500 a 1800 us, de 1800 a 1200 y de
 * vuelta a 1500, de a 5 us cada 20 ms.
 * Implementación J1.
 */
#include <ESP32Servo.h>
#include "soc/soc.h"
#include "soc/rtc_cntl_reg.h"

Servo testServo;
const int SERVO_PIN = 18; // GPIO 18 (cable naranja/amarillo)
const int LED_PIN = 2;    // LED integrado en la placa

/** @brief Prepara el servo y lo lleva a 1500 us. */
void setup() {
  // Desactivar temporalmente el detector de caídas de tensión (brownout)
  // por si el USB de la PC tiene micro-caídas al encender el motor
  WRITE_PERI_REG(RTC_CNTL_BROWN_OUT_REG, 0);

  Serial.begin(115200);
  delay(500);

  pinMode(LED_PIN, OUTPUT);
  digitalWrite(LED_PIN, HIGH);

  Serial.println("\n==============================================");
  Serial.println("--- TEST SEGURO MG90S: MOVIMIENTO ULTRA SUAVE ---");
  Serial.println("==============================================");

  // Período 50 Hz estándar
  testServo.setPeriodHertz(50);
  
  // Attach idéntico al firmware del brazo (SERVO_MIN_US y SERVO_MAX_US de la base en configuracion.c)
  testServo.attach(SERVO_PIN, 550, 2450);

  Serial.println("Colocando en posición central (1500 us)...");
  testServo.writeMicroseconds(1500);
  delay(1000);
  digitalWrite(LED_PIN, LOW);
  Serial.println("Iniciando barrido continuo tipo limpiaparabrisas...");
}

/** @brief Un ciclo del barrido: a 1800 us, a 1200 us y de vuelta a 1500 us. */
void loop() {
  // Barrido hacia un lado (1500 -> 1800 us) con pasos diminutos para no exigir corriente
  digitalWrite(LED_PIN, HIGH);
  for (int us = 1500; us <= 1800; us += 5) {
    testServo.writeMicroseconds(us);
    delay(20);
  }
  Serial.print("+");
  digitalWrite(LED_PIN, LOW);
  delay(400);

  // Barrido hacia el otro lado (1800 -> 1200 us)
  digitalWrite(LED_PIN, HIGH);
  for (int us = 1800; us >= 1200; us -= 5) {
    testServo.writeMicroseconds(us);
    delay(20);
  }
  Serial.print("-");
  digitalWrite(LED_PIN, LOW);
  delay(400);

  // Regreso al centro (1200 -> 1500 us)
  for (int us = 1200; us <= 1500; us += 5) {
    testServo.writeMicroseconds(us);
    delay(20);
  }
  Serial.println(" [Ciclo OK]");
  delay(500);
}
