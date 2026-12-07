#import "@local/informe-unlp:0.1.0": apendice, informe, no-codly
#import "@preview/fletcher:0.5.8" as fletcher: diagram, edge, node
#import "@preview/cetz:0.3.4"

#let norm(x) = $lr(‖ #x ‖)$

#let azul = rgb("#0072B2")
#let bermellon = rgb("#D55E00")
#let naranja = rgb("#E69F00")
#let celeste = rgb("#56B4E9")
#let purpura = rgb("#CC79A7")
#let verde = rgb("#009E73")
#let gris = rgb("#7F7F7F")

#let caja(color, dash: none) = (fill: color.lighten(82%), stroke: (paint: color, thickness: 0.7pt, dash: dash))

#let enlace-video = "https://drive.google.com/file/d/1wlVNxRTuxiFFZvyJ3TaKneW238CWIx8e/view?usp=sharing"
#let capturas-listas = true

#let repo = "https://github.com/tpII/2026-j1-brazo-robotico"
#let bitacora = "https://docs.google.com/document/d/10rTo3Ey651mk7nShooTuPY7t9uNhYceF5nL0UofQub0/edit?usp=sharing"
#let pdf-investigacion = repo + "/blob/main/docs/investigaciones/investigacion-modelos.pdf"
#let pdf-implementacion = repo + "/blob/main/docs/investigaciones/implementacion-fabrik.pdf"

#show: informe.with(
  unidad-academica: "informática",
  carrera: "Ingeniería en Computación",
  asignatura: "Taller de Proyecto II",
  trabajo: "Informe Final",
  equipo: "Grupo J1",
  autores: (
    (nombre: "Terruzzi, Ana Justina", legajo: "02557/9"),
    (nombre: "Guitera Woida, Emma", legajo: "03352/2"),
    (nombre: "Tarifa, Armando Ezequiel", legajo: "02893/4"),
  ),
  docentes: ("Julián Delekta",),
  titulo: [Brazo Robótico (Evolución y Gemelo Digital)],
)

#set table(fill: (_, y) => if y == 0 { luma(232) })
#show figure.where(kind: table): set block(breakable: true)
#show figure.caption.where(position: top): it => block(sticky: true, it)

#show link: set text(black)
#show ref: set text(black)
#show link: it => if type(it.dest) == str { set text(blue); it } else { it }

#show ref: it => {
  let el = it.element
  if el != none and el.func() == heading and el.numbering != none {
    let n = counter(heading).at(el.location())
    link(el.location(), [#el.supplement~#numbering("1.1", ..n)])
  } else {
    it
  }
}

= Descripción General del Proyecto <sec-descripcion>

Este documento presenta el Informe Final del proyecto de continuación de un brazo robótico manipulador de 5 grados de libertad, controlado por un ESP32, que retoma el hardware y el firmware de grupos anteriores.

El brazo heredado se controlaba con un potenciómetro y dos pulsadores. Sobre esa base se propuso integrar una cinemática inversa iterativa con detección de autocolisiones, suavizar el movimiento de los servos y desarrollar una interfaz web con un gemelo digital que anticipara los movimientos. Con el docente se acordó eliminar el potenciómetro y los pulsadores, de modo que todas las órdenes se dan desde la interfaz web.

== Lo propuesto originalmente <sec-propuesto>

El Plan de Proyecto fijó como objetivo general integrar una cinemática inversa iterativa con la detección de autocolisiones, para planificar trayectorias seguras, y llevar la supervisión del brazo a una interfaz web que funcione como gemelo digital. De ese objetivo salieron cinco requerimientos funcionales:

+ replicar y adaptar el código y el hardware del año anterior;
+ implementar un algoritmo iterativo que encuentre los ángulos para llevar el brazo al punto que pide el usuario;
+ detectar las autocolisiones antes de ejecutar el movimiento;
+ suavizar la transición de los servos con incrementos angulares, sin saltos bruscos;
+ mejorar la interfaz web con un gemelo digital que muestre los movimientos previstos y avise de los choques.

Los requerimientos no funcionales pedían trabajar dentro de los límites de tensión y corriente de los servos, una interfaz intuitiva y un firmware documentado y dividido en módulos. El trabajo se organizó en los hitos H0 (preparación), H1 (entrega de octubre) y H2 (entrega de noviembre), y se definieron seis métricas para validar el sistema al final. La @sec-cumplimiento repasa el estado de cada requerimiento, de cada hito y de cada métrica.

== Cambios a partir de las evaluaciones de la cátedra <sec-cambios-catedra>

Las observaciones y las indicaciones del docente durante el desarrollo del proyecto llevaron a estos cambios:

- El modelo de J5, el grupo de 2025, tenía 9 esferas de 1 cm. Se propuso al docente aumentar la cantidad de esferas y revisar los choques en cada paso del movimiento. La cantidad y el tamaño se eligieron con pruebas sobre el brazo, y quedaron 17 esferas de 1.5 cm (@sec-colisiones).
- Por seguridad, el movimiento también respeta un límite de velocidad para cada articulación y otro para cada punto del brazo (@sec-trayectoria).
- El Plan alimentaba el ESP32 por USB, sin compartir el GND con la fuente de los servos. Al armar el brazo se unificó el GND, y en la versión final el ESP32 toma los 5 V de la misma fuente por el pin VIN (@sec-conexiones).


== Otras decisiones de desarrollo <sec-decisiones>

- Para la cinemática inversa se eligió FABRIK, después de compararlo con el Jacobiano transpuesto, los mínimos cuadrados amortiguados (DLS) y CCD. Para adaptarlo, se lo resuelve en el plano vertical del brazo, con los límites de los servos aplicados en cada paso y una regla para el codo tomada de la técnica _pole_ de Blender y Maya. El usuario solo indica el punto, y la muñeca y la pinza se eligen con una búsqueda automática (@sec-modelos).
- Los servos SG90 se recalentaban. El de la pinza se quemaba. Por eso se pasó a MG90S en todas las articulaciones, el modelo que ya tenía la base. Para que respondieran bien hizo falta medir una tabla de calibración para cada servo y cambiar dos valores de la librería ESP32Servo (@sec-auxiliares).
- Los largos de los eslabones y la forma del brazo se tomaron de los archivos STL de las piezas impresas y de la hoja de datos del MG90S, y la página dibuja esas mismas piezas.



= Presentación Esquemática del Proyecto <sec-esquemas>

== Gráfico de procesos y funciones <sec-procesos>

La @fig-modulos muestra los módulos del sistema, por dónde viajan los datos y cómo se alimentan la placa y los servos.

#figure(
  image("figuras/flujo-de-datos.png", width: 100%),
  caption: [Flujo de datos y módulos del sistema.],
) <fig-modulos>

El pedido de movimiento se origina en la página y recorre el sistema en este orden:

+ El usuario escribe las coordenadas $(x, y, z)$ en el formulario o elige el punto con dos clics en la escena: el primero, sobre el piso, fija $x$ e $y$, y el segundo, sobre una línea vertical, fija $z$.
+ La página manda `POST /set` con `x`, `y` y `z` al ESP32, por la red WiFi.
+ El servidor HTTP alojado en el ESP32 revisa que los tres valores sean números y le pasa el objetivo al centralizador.
+ El centralizador llama a la búsqueda. Para cada posición de la muñeca y la pinza, FABRIK calcula la base, el hombro y el codo, y la cinemática directa da los puntos y las esferas de la pose. El módulo de colisiones revisa la pose, y el de trayectoria planifica el camino desde la pose actual, que también se revisa paso por paso.
+ Si alguna pose llega sin chocar, el brazo pasa al estado `moviendo` y la respuesta es `ok`. Si no, la respuesta dice por qué (`fuera_de_alcance`, `bloqueado_por_limites` o `colision`) y el brazo no se mueve.
+ Cada 20 ms, `loop()` calcula la siguiente pose de la trayectoria. Antes de aplicarla, la revisa otra vez contra los choques, y después la convierte a pulsos con las tablas de calibración y se los manda a los servos con ESP32Servo.
+ Cada 100 ms, la página pide `GET /data`. Con esa telemetría, el gemelo dibuja la pose actual, la pose final y la silueta, y el panel muestra el estado y el mensaje que corresponde.

== Esquemático de conexiones <sec-conexiones>

La @fig-placa muestra las conexiones del hardware. La fuente ATX de 500 W tiene tres salidas con jack, y el brazo usa una sola, enchufada en un jack hembra a bornera de 2 pines. Desde la bornera, los 5 V llegan a los cinco servos MG90S, que se alimentan con 4.8 a 6 V, y al ESP32 por el pin VIN. El regulador de la placa baja esa tensión a los 3.3 V con que trabaja el chip. Todos comparten el GND de la fuente, que es la referencia común que necesitan las señales de 3.3 V del ESP32 para que los servos las lean. Cada servo recibe su señal de un pin del ESP32 (@tab-pines), que manda un pulso cada 20 ms (50 Hz) cuyo ancho fija el ángulo. Del prototipo de J5 se sacaron el potenciómetro y los dos pulsadores, porque todas las órdenes llegan desde la página.

#figure(
  table(
    columns: (auto, auto, auto, auto, auto, auto),
    align: (center, left, center, right, right, right),
    table.header([Servo], [Articulación], [Pin], [Mínimo (µs)], [Máximo (µs)], [Home (µs)]),
    [0], [Base], [D18], [550], [2450], [1647],
    [1], [Hombro], [D19], [550], [2450], [2006],
    [2], [Codo], [D21], [550], [2500], [1199],
    [3], [Muñeca], [D22], [550], [2450], [1655],
    [4], [Pinza], [D23], [450], [2400], [450],
  ),
  caption: [Pines del ESP32 y pulsos de cada servo (`configuracion.c`). El firmware nunca manda un pulso fuera del rango mínimo a máximo.],
) <tab-pines>

#figure(
  image("figuras/conexionado-placa.png", width: 75%),
  caption: [Conexionado del ESP32 con los cinco servos MG90S. Los 5 V y el GND llegan desde la fuente, por el jack hembra a bornera.],
) <fig-placa>

== Cumplimiento de requerimientos e hitos <sec-cumplimiento>

La @tab-requerimientos resume el estado de cada requerimiento del Plan y la @tab-hitos, el de cada hito. Todos los requerimientos se cumplieron. De los hitos queda parcial el H2.5, porque dos de las seis métricas no se llegaron a calcular por falta de tiempo.

#figure(
  table(
    columns: (1fr, 0.75fr, 2.4fr),
    table.header([Requerimiento], [Estado], [Cómo se cumple]),
    table.cell(colspan: 3, fill: luma(245))[_Funcionales_],
    [Replicación de código y hardware], [Cumplido], [Se rearmó el brazo de J5 con servos MG90S y sin el potenciómetro ni los pulsadores. El firmware conserva la base de J5: la conexión WiFi, el servidor web, la cinemática directa y los tipos de vectores y matrices (@sec-firmware).],
    [Cinemática inversa iterativa], [Cumplido], [FABRIK en el plano del brazo, con la búsqueda de la muñeca y la pinza, corre en el ESP32 (@sec-fabrik).],
    [Autocolisiones antes del movimiento], [Cumplido], [Se revisan la pose final y todos los pasos del camino antes de mover, y cada paso otra vez mientras el brazo se mueve (@sec-colisiones).],
    [Suavizado del movimiento], [Cumplido], [Un paso cada 20 ms, rampas de 0.3 s y límites de 120 °/s por articulación y 20 cm/s por punto. El timer de 16 bits evita los saltos del pulso (@sec-trayectoria).],
    [Gemelo digital con alertas], [Cumplido], [La página dibuja el brazo con sus piezas, la pose final, la silueta y las esferas que chocan en rojo, con un mensaje para cada resultado (@sec-web).],
    table.cell(colspan: 3, fill: luma(245))[_No funcionales_],
    [Límites de tensión y corriente], [Cumplido], [Los servos trabajan a 5 V, dentro de su rango, y con la velocidad limitada.],
    [Interfaz intuitiva], [Cumplido], [El punto se escribe o se elige con dos clics, hay botones Detener y Home, y cada resultado tiene un mensaje que lo explica.],
    [Firmware documentado y modular], [Cumplido], [Once módulos `.c` con su `.h`, cada uno con una tarea, comentados con Doxygen (@sec-firmware).],
  ),
  caption: [Estado de los requerimientos del Plan de Proyecto.],
) <tab-requerimientos>

#figure(
  table(
    columns: (auto, 1fr, auto, 1.3fr),
    table.header([Hito], [Descripción], [Planificado], [Estado final]),
    [H0.1], [Análisis del código y el firmware de J5], [Preparación], [Cumplido.],
    [H0.2], [Familiarización con el hardware], [Preparación], [Cumplido.],
    [H0.3], [Investigación de la cinemática inversa iterativa], [Preparación], [Cumplido, en el documento de investigación de modelos.],
    [H0.4], [Investigación del modelo de esferas], [Preparación], [Cumplido, en el documento de investigación de modelos.],
    [H1.1], [Replicación del hardware y el firmware de 2025], [Octubre], [Cumplido en octubre.],
    [H1.2], [Diseño de la cinemática inversa iterativa], [Octubre], [Cumplido en octubre, con FABRIK.],
    [H1.3], [Diseño del modelo de esferas], [Octubre], [Cumplido en octubre con las 9 esferas de J5. En noviembre pasó a 17 esferas.],
    [H2.1], [Cinemática inversa sobre el hardware real], [Noviembre], [Cumplido a fines de noviembre. En el Informe de Avance II estaba en proceso por las fallas de los servos, que se resolvieron con los MG90S, sus tablas de calibración y los cambios a ESP32Servo.],
    [H2.2], [Autocolisiones en el bucle de control], [Noviembre], [Cumplido. El código estaba terminado en el Informe de Avance II y se probó en el brazo a fines de noviembre.],
    [H2.3], [Suavizado del movimiento], [Noviembre], [Cumplido. Las velocidades son de 120 °/s y 20 cm/s.],
    [H2.4], [Interfaz web con gemelo digital], [Noviembre], [Cumplido, igual que el H2.2.],
    [H2.5], [Verificación de las métricas], [Entrega final], [Parcial: se midieron las métricas 1, 2, 3 y 5; la 4 y la 6 no se llegaron a calcular por falta de tiempo (@sec-metricas).],
  ),
  caption: [Estado de los hitos del Plan de Proyecto.],
) <tab-hitos>

=== Métricas <sec-metricas>

Las métricas se midieron con mensajes que el firmware imprime por el monitor serie. Se mandaron 20 objetivos, con la telemetría pedida cada 100 ms. De esos 20, 11 llegaron, 4 chocaron, 3 quedaron bloqueados por los límites y 2, fuera de alcance. Por eso cada fila tiene su propia cantidad de mediciones ($n$): las métricas 1 y 2 se calculan con los 11 que llegaron, la 5 con los 4 que chocaron y la 3 con las 142 respuestas de `GET /data` durante los movimientos. La @tab-metricas resume los resultados.

#figure(
  table(
    columns: (auto, 1.1fr, 1.6fr, auto, auto, auto, auto),
    align: (center, left, left, right, right, right, right),
    table.header([N.º], [Métrica del Plan], [Qué mide el firmware], [$n$], [Promedio], [Mínimo], [Máximo]),
    table.cell(rowspan: 2)[1], table.cell(rowspan: 2)[Tiempo de cómputo de la cinemática inversa], [Tiempo de toda la búsqueda en `POST /set`, para los objetivos que llegan], [11], [238 ms], [171 ms], [500 ms],
    [Iteraciones de FABRIK de la ejecución aceptada], [11], [4.9], [1], [18],
    [2], [Tiempo de reacción], [Desde que llega `POST /set` hasta el primer paso del movimiento], [11], [254 ms], [187 ms], [516 ms],
    [3], [Latencia entre el brazo y el gemelo], [Antigüedad de la pose que manda `GET /data`, durante el movimiento], [142], [18.5 ms], [17.7 ms], [30.4 ms],
    [4], [Aciertos del modelo de esferas], table.cell(colspan: 5)[No se llegó a calcular por falta de tiempo.],
    [5], [Tiempo de bloqueo], [Tiempo de la búsqueda cuando todas las poses que llegan chocan (`colision`)], [4], [641 ms], [396 ms], [786 ms],
    [6], [Margen de seguridad], table.cell(colspan: 5)[No se llegó a calcular por falta de tiempo.],
  ),
  caption: [Métricas medidas.],
) <tab-metricas>

#pagebreak()
= Documentación del Software del Proyecto <sec-software>

El código completo está en el repositorio del proyecto (@sec-enlaces). Todas las funciones del firmware están comentadas con Doxygen, y las tablas de esta sección resumen esos comentarios.

== Modelos implementados <sec-modelos>

Los modelos se estudiaron en el documento de investigación de modelos y se detallan, con sus mediciones, en el de implementación de FABRIK. Los dos están en la carpeta `docs/investigaciones` del repositorio, y sus enlaces, en la @sec-enlaces. Esta sección resume la versión que corre en el firmware.

=== Cadena cinemática y ángulos <sec-cadena>

#let figura-cadena = {
  set text(size: 7pt)
  diagram(
    spacing: (11mm, 5mm),
    node-shape: rect,
    node-corner-radius: 3pt,
    node-inset: 4pt,
    edge-stroke: 0.6pt,
    node((0, 0), align(center)[*Base* \ servo 0 \ gira sobre $z$], name: <s0>, ..caja(azul)),
    node((1, 0), align(center)[*Hombro* \ servo 1 \ bisagra], name: <s1>, ..caja(azul)),
    node((2, 0), align(center)[*Codo* \ servo 2 \ bisagra $parallel$ hombro], name: <s2>, ..caja(azul)),
    node((3, 0), align(center)[*Muñeca* \ servo 3 \ gira sobre \ el antebrazo], name: <s3>, ..caja(naranja)),
    node((4, 0), align(center)[*Pinza* \ servo 4 \ inclina la mano], name: <s4>, ..caja(naranja)),
    node((5, 0), align(center)[$bold(p)_5$ \ punta de la pinza], name: <p5>, shape: fletcher.shapes.pill, stroke: 0.6pt),
    edge(<s0>, <s1>, "-|>", [4.58], label-side: left),
    edge(<s1>, <s2>, "-|>", [6.25], label-side: left),
    edge(<s2>, <s3>, "-|>", [5.89], label-side: left),
    edge(<s3>, <s4>, "-|>", [1.29], label-side: left),
    edge(<s4>, <p5>, "-|>", [4.33], label-side: left),
  )
}

El brazo es una cadena de cinco articulaciones (@fig-cadena). La base gira sobre el eje vertical, y el hombro y el codo son bisagras paralelas. La muñeca hace girar la mano sobre el eje del antebrazo, y la pinza la inclina. La mano tiene forma de pala y no abre ni cierra. Su punta, $bold(p)_5$, es el punto que se lleva al objetivo.

#figure(
  figura-cadena,
  caption: [La cadena del brazo. Los números son las distancias entre articulaciones, en cm; FABRIK calcula las articulaciones en azul y la búsqueda elige las de naranja.],
) <fig-cadena>

La cinemática directa (`cinematica_directa`) calcula la matriz de cada eslabón en coordenadas homogéneas:

$ M_i = A_i dot R_i^"fijo" dot R_z (theta_i), quad A_0 = I, quad A_(i+1) = M_i dot T(bold(s)_i) $

donde $R_i^"fijo"$ es la rotación de montaje del servo, que viene de J5; $R_z (theta_i)$, el giro de la articulación, y $T(bold(s)_i)$, la traslación hasta la articulación siguiente (`SALTO_0` a `SALTO_4` en `configuracion.c`). De esas matrices salen los puntos $bold(p)_0$ a $bold(p)_5$, los centros de las esferas y los marcos que la página usa para ubicar cada pieza.

El firmware calcula en grados del modelo, medidos desde la pose cero, en la que todos los ángulos valen 0°. Cada servo trabaja entre 0° y 180°, y la relación entre los dos es lineal:

$ theta_i = "signo"_i dot s_i + "desvío"_i $

El ángulo del servo $s_i$ sale del pulso con la tabla de calibración de ese servo, que asigna cinco pulsos medidos a 0°, 45°, 90°, 135° y 180° e interpola entre ellos (`pulso_a_servo` y `servo_a_pulso`). La @tab-servos reúne las tablas, los signos, los desvíos y los rangos que resultan. El home del firmware deja el brazo en $(-90°, 129°, -122.6°, 4°, 4°)$.

#figure(
  table(
    columns: 6,
    align: (left, center, right, center, left, right),
    table.header([Servo], [Signo], [Desvío], [Rango del modelo], [Pulsos para 0°, 45°, 90°, 135° y 180° (µs)], [Home]),
    [0, base], [$+1$], [−192°], [−192° a −12°], [550, 1000, 1500, 2050, 2450], [−90°],
    [1, hombro], [$+1$], [−11°], [−11° a 169°], [550, 1000, 1500, 1950, 2450], [129°],
    [2, codo], [$-1$], [−8°], [−188° a −8°], [2500, 2050, 1500, 950, 550], [−122.6°],
    [3, muñeca], [$-1$], [108°], [−72° a 108°], [550, 1050, 1500, 2000, 2450], [4°],
    [4, pinza], [$+1$], [4°], [4° a 184°], [450, 900, 1500, 2000, 2400], [4°],
  ),
  caption: [Conversión entre pulsos, grados del servo y grados del modelo (`configuracion.c`).],
) <tab-servos>

Las tablas se midieron en el brazo, servo por servo. La pinza baja hasta 450 µs, por debajo del mínimo de 500 µs que acepta ESP32Servo, y por eso hubo que cambiar la librería (@sec-auxiliares).

=== FABRIK en el plano del brazo <sec-fabrik>

FABRIK mueve una cadena de puntos hacia el objetivo con dos pasadas por iteración. En la pasada hacia adelante (_forward_) la punta se pone sobre el objetivo y cada punto se acomoda a la distancia de su eslabón. En la pasada hacia atrás (_backward_) la base vuelve a su lugar y la cadena se acomoda desde ahí. En este brazo, una vez elegido el giro de la base, el hombro, el codo y la pinza quedan en un plano vertical. Por lo tanto, el firmware resuelve FABRIK dentro de ese plano, con tres puntos: el hombro, el codo y la punta $bold(p)_5$. En el plano, $r$ es la coordenada horizontal y $h$, la altura, las dos medidas desde el hombro.

La muñeca y la pinza no entran en la iteración. Para cada posición de las dos, el tramo que va del codo a $bold(p)_5$ se reemplaza por un eslabón virtual de largo $l_2$, inclinado un ángulo $alpha$ respecto del antebrazo y corrido una distancia $d$ hacia un costado del plano:

$
  l_1 = 6.25 "cm", quad bold(v) = (7.18 + 4.33 sin theta_4, thin -4.33 cos theta_3 cos theta_4), quad l_2 = norm(bold(v)), \
  alpha = op("atan2")(v_h, v_r), quad d = -0.5 - 4.33 sin theta_3 cos theta_4
$

Con esa cadena virtual, cada ejecución sigue estos pasos (@fig-flujo):

+ *Paso 0, alcance.* El objetivo $bold(T)$, medido desde el hombro dentro del plano, tiene que cumplir $norm(bold(T)) <= l_1 + l_2$. Con la muñeca y la pinza neutras, $l_1 + l_2$ vale 17.76 cm, su valor máximo.
+ *Paso 1, plano del brazo.* Con $rho = sqrt(x^2 + y^2)$, los planos que dejan $bold(p)_5$ sobre el objetivo cumplen
  $ r_c = plus.minus sqrt(rho^2 - d^2), quad theta_0 = op("atan2")(y, x) - op("atan2")(d, r_c) $
  Se prueba primero el que apunta hacia el objetivo ($r_c > 0$) y se descartan los que dejan la base fuera de su rango. Si $rho < |d|$ no hay ninguno.
+ *Paso 2, iteración.* Cada pasada hacia atrás deja el hombro fijo y recorta el hombro y el codo a sus rangos, llevándolos al tope más cercano medido en ángulo. En cada pasada hacia adelante se aplica, además, la regla del codo, tomada de la técnica _pole_ de Blender y Maya: el codo tiene que quedar siempre del mismo lado de la recta hombro→objetivo, que es el de arriba cuando el objetivo está delante del hombro. Se calcula $s = T_r E_h - T_h E_r$ y, si $s < 0$, el codo $bold(E)$ se espeja respecto de esa recta:
  $ bold(E)' = 2 (bold(E) dot.op hat(bold(u))) thin hat(bold(u)) - bold(E), quad hat(bold(u)) = bold(T) / norm(bold(T)) $
  El espejo conserva las distancias al hombro y al objetivo, así que la pasada sigue siendo válida. La iteración termina cuando el error baja de $epsilon = 0.5$ cm, cuando $bold(p)_5$ se mueve menos de $eta = 10^(-4)$ cm entre dos iteraciones o a las $k_max = 20$ iteraciones.
+ *Paso 3, ángulos.* Con el codo $bold(E)$ y la punta $bold(P)$ en el plano:
  $ theta_1 = op("atan2")(E_h, E_r), quad theta_2 = op("atan2")(P_h - E_h, thin P_r - E_r) - alpha - theta_1 $
+ *Control final.* La pose es válida si los ángulos están en rango y $bold(p)_5$, calculado con la cinemática directa, queda a $epsilon$ o menos del objetivo. Si no, se prueba el otro plano.

En las mediciones del documento de implementación, esta versión del método (v3) resuelve el 99 % de 2000 objetivos alcanzables, con 3.2 iteraciones en promedio.

#let figura-flujo = {
  set text(size: 7pt)
  let rombo = (shape: fletcher.shapes.diamond, fill: luma(242), stroke: 0.6pt)
  diagram(
    spacing: (6mm, 5.5mm),
    node-shape: rect,
    node-corner-radius: 3pt,
    node-inset: 5pt,
    edge-stroke: 0.6pt,
    node((0, 0), align(center)[Objetivo $(x, y, z)$], name: <obj>, shape: fletcher.shapes.pill, stroke: 0.6pt),
    node((0, 1), align(center)[Muñeca y pinza neutras \ o la siguiente posición], name: <mun>, ..caja(naranja)),
    node((-2, 1), align(center)[Silueta y mensaje \ (ninguna posición llega \ sin chocar)], name: <sil>, ..caja(bermellon)),
    node((0, 2), [*Paso 0.* ¿Alcanzable?], name: <alc>, ..rombo),
    node((2, 2), align(center)[Probar otra posición \ (primero la pinza, \ después la muñeca \ con la pinza)], name: <otra>, ..caja(naranja)),
    node((0, 3), align(center)[¿Queda un plano \ sin probar?], name: <qplano>, ..rombo),
    node((0, 4), align(center)[*Paso 1.* Plano del brazo $theta_0$ \ (primero el que apunta al objetivo)], name: <plano>, ..caja(azul)),
    node((0, 5), align(center)[*Paso 2, forward.* $bold(p)_5 <- bold(T)$; \ codo a $l_2$ de $bold(p)_5$], name: <fwd>, ..caja(azul)),
    node((0, 6), align(center)[¿Codo del \ lado prohibido?], name: <lado>, ..rombo),
    node((2, 6), align(center)[Espejar el codo \ (pole)], name: <esp>, ..caja(purpura)),
    node((0, 7), align(center)[*Paso 2, backward.* hombro fijo; \ límites de hombro y codo], name: <bwd>, ..caja(azul)),
    node((0, 8), align(center)[¿Error $<= epsilon$, sin cambio \ o $k = k_max$?], name: <corte>, ..rombo),
    node((0, 9), align(center)[*Paso 3.* Ángulos con atan2], name: <ang>, ..caja(azul)),
    node((0, 10), align(center)[¿Error $<= epsilon$ y \ ángulos en rango?], name: <val>, ..rombo),
    node((0, 11), align(center)[Camino hasta la pose: \ un paso cada 20 ms], name: <cam>, ..caja(azul)),
    node((0, 12), align(center)[¿Choca la pose o \ algún paso del camino?], name: <col>, ..rombo),
    node((0, 13), align(center)[Mover el brazo, \ revisando cada paso], name: <mov>, shape: fletcher.shapes.pill, ..caja(azul)),
    edge(<obj>, <mun>, "-|>"),
    edge(<mun>, <alc>, "-|>"),
    edge(<mun>, <sil>, "-|>", [no queda \ ninguna], label-side: right),
    edge(<alc>, <otra>, "-|>", [no], label-side: left),
    edge(<otra>, (2, 1), <mun>, "-|>"),
    edge(<alc>, <qplano>, "-|>", [sí], label-side: left),
    edge(<qplano>, (2, 3), <otra>, "-|>", [no], label-pos: (0, 50%), label-side: left),
    edge(<qplano>, <plano>, "-|>", [sí], label-side: left),
    edge(<plano>, <fwd>, "-|>"),
    edge(<fwd>, <lado>, "-|>"),
    edge(<lado>, <esp>, "-|>", [sí], label-side: left),
    edge(<esp>, (2, 7), <bwd>, "-|>"),
    edge(<lado>, <bwd>, "-|>", [no], label-side: left),
    edge(<bwd>, <corte>, "-|>"),
    edge(<corte>, (-2, 8), (-2, 5), <fwd>, "-|>", [no: otra \ iteración], label-pos: 0.5, label-side: right),
    edge(<corte>, <ang>, "-|>", [sí], label-side: left),
    edge(<ang>, <val>, "-|>"),
    edge(<val>, (-3, 10), (-3, 3), <qplano>, "-|>", [no: el otro \ plano], label-pos: (1, 50%), label-side: left),
    edge(<val>, <cam>, "-|>", [sí], label-side: left),
    edge(<cam>, <col>, "-|>"),
    edge(<col>, (-3, 12), (-3, 3), <qplano>, "-|>", [sí], label-pos: 0.1, label-side: right),
    edge(<col>, <mov>, "-|>", [no], label-side: left),
  )
}

#figure(
  figura-flujo,
  caption: [La búsqueda de la muñeca y la pinza, FABRIK en el plano y la revisión de choques, desde el objetivo hasta el movimiento.],
) <fig-flujo>

=== Búsqueda de la muñeca y la pinza <sec-busqueda>

El usuario solo da el punto, y la muñeca y la pinza las elige una búsqueda (`buscar`). Prueba primero la posición neutra, con la muñeca en 0° y la pinza en 90°; después, las posiciones de la pinza con la muñeca neutra y, por último, cada posición de la muñeca con todas las de la pinza. Los valores van de a 10°, del más cercano al neutro al más lejano y sin salir del rango. Quedan 18 para la muñeca y 18 para la pinza, 324 posiciones en total. Para cada una se arma la cadena virtual y se resuelve FABRIK en los planos candidatos, y la búsqueda se queda con la primera pose válida que, junto con el camino desde la pose actual, no choca.

Dos atajos ahorran ejecuciones. Una posición con la misma cadena virtual (el mismo $l_2$, $alpha$ y $d$) que otra que ya falló por alcance o por límites también falla, y se saltea sin contarla. Pasa, por ejemplo, con la muñeca girada y la pinza alineada con el antebrazo, porque entonces girar la muñeca no mueve $bold(p)_5$. A su vez, una posición con la misma cadena que otra que llegó pero chocaba reutiliza sus ángulos con su propia muñeca y su propia pinza. Por el primer atajo, cuando el objetivo no se alcanza, el contador muestra entre 307 y 324 posiciones.

Si ninguna posición llega, el resultado indica hasta dónde se avanzó:

- `fuera_de_alcance`: ninguna posición pasó el Paso 0. La silueta es la cadena estirada hacia el objetivo, sin límites, y se marcan los servos que quedarían fuera de rango.
- `bloqueado_por_limites`: el punto estaba al alcance, pero ninguna pose quedó dentro de los rangos. La silueta es el mejor intento, con los servos que quedaron en un tope marcados.
- `colision`: hubo poses válidas, pero todas chocaban, ellas o su camino. La silueta es la primera que chocaba, con las esferas del choque en rojo.

Con la búsqueda, los objetivos alcanzables resueltos pasan del 81.55 % con la muñeca y la pinza neutras al 99.55 %, según el documento de implementación.

=== Esferas y colisiones <sec-colisiones>

El modelo de J5 cubría el brazo con 9 esferas de 1 cm. En la versión final hay 17 esferas de radio $r = 1.5$ cm: una en cada articulación y las demás a lo largo de cada eslabón, separadas 1.5 cm o menos (@tab-esferas). Sus centros salen de la cinemática directa, con las mismas matrices $M_i$ que los puntos del brazo. La revisión de una pose (`detectar_colisiones`) tiene tres partes:

- *Entre eslabones.* Se revisan solo los pares de eslabones que marca la matriz de colisiones (@tab-matriz): (0, 2), (0, 3), (0, 4), (1, 3) y (1, 4). Los eslabones vecinos comparten una articulación y no se revisan entre sí. Son 52 pares de esferas, y hay choque si la distancia entre dos centros es de $2r$ o menos.
- *Tope del codo.* Un codo más cerrado que −139° cuenta como un choque entre el brazo y el antebrazo.
- *Mesa.* Las esferas de los eslabones 1 a 3 tocan la mesa si su centro queda a una altura de $r$ o menos. La mano se revisa con las 8 esquinas de su caja: de −0.8 a 0.8 cm en $x$, de −4.33 a 0.8 cm en $y$ y de −2.19 a 1.56 cm en $z$, en el marco de la mano. Toca la mesa si alguna esquina queda a una altura de 0 o menos.

La búsqueda revisa la pose final y cada paso del camino antes de mover el brazo. Durante el movimiento, `avanzar` revisa cada paso otra vez antes de aplicarlo y, si chocara, frena el brazo y deja ese paso como silueta.

#figure(
  table(
    columns: (auto, auto, auto, 1fr),
    align: (center, left, center, left),
    table.header([Eslabón], [Tramo], [Esferas], [Centros, en el marco del eslabón (cm)]),
    [0], [base, hasta el hombro], [4], [$z$ = 0, 1.145, 2.29 y 3.435],
    [1], [brazo, del hombro al codo], [5], [$x$ = 0, 1.25, 2.5, 3.75 y 5],
    [2], [antebrazo, del codo a la muñeca], [4], [$x$ = 0, 1.4725, 2.945 y 4.4175, sobre la recta que va hasta (5.89, 0, 0.5)],
    [3], [muñeca], [1], [el origen],
    [4], [mano], [3], [$y$ = 0, −1.415 y −2.83],
  ),
  caption: [Las 17 esferas de colisión, de radio 1.5 cm (`configuracion.c`).],
) <tab-esferas>

#figure(
  table(
    columns: 6,
    align: (left, center, center, center, center, center),
    table.header([Eslabón], [0], [1], [2], [3], [4]),
    [0, base], [0], [0], [*1*], [*1*], [*1*],
    [1, brazo], [0], [0], [0], [*1*], [*1*],
    [2, antebrazo], [*1*], [0], [0], [0], [0],
    [3, muñeca], [*1*], [*1*], [0], [0], [0],
    [4, mano], [*1*], [*1*], [0], [0], [0],
  ),
  caption: [Matriz de colisiones (`MATRIZ_COLISIONES`): un 1 indica que se revisan las esferas de ese par de eslabones.],
) <tab-matriz>

=== Trayectoria y suavizado <sec-trayectoria>

El camino de la pose actual a la final (`planificar`) es una recta en los ángulos del modelo, así que las cinco articulaciones arrancan y terminan juntas. La fracción recorrida $f(t)$ sigue un perfil de velocidad trapezoidal, con rampas de $T_r = 0.3$ s para arrancar y frenar (`fraccion`):

$
  f(t) = cases(
    a t^2 \/ 2 & "si" t < T_r,
    v (t - T_r \/ 2) & "si" T_r <= t <= T - T_r,
    1 - a (T - t)^2 \/ 2 & "si" t > T - T_r,
  ) quad quad v = 1 / (T - T_r), quad a = v / T_r
$

La duración $T$ se elige para que ninguna articulación supere $omega_max = 120$ °/s y ningún punto vigilado supere $v_max = 20$ cm/s. Los puntos vigilados son 22: $bold(p)_1$ a $bold(p)_5$ y los 17 centros de las esferas.

$ T = max(2 T_r, thin T_r + max(Delta theta_max / omega_max, thin L / v_max)) $

Acá $Delta theta_max$ es el mayor giro de una articulación y $L$, el mayor desplazamiento de un punto vigilado por unidad de fracción, estimado con una muestra por grado (10 como mínimo). El camino se corta en pasos de 20 ms. Si algún paso gira una articulación más de 2.4° o mueve un punto más de 0.4 cm, que es lo que permiten los límites en 20 ms, el movimiento se alarga un 5 % (un paso como mínimo) y se vuelve a generar. Cada paso se convierte a pulsos con las tablas de calibración, recortados al rango de cada servo (`pulsos_de`).

Las velocidades se duplicaron respecto a la primera versión del grupo, que usaba 60 °/s y 10 cm/s. Además, ESP32Servo se configuró con un timer de 16 bits. Con el de 10 bits que trae la librería, el pulso solo cambia de a 19.5 µs y el brazo avanza a saltos; con 16 bits cambia de a 0.3 µs (@sec-auxiliares).

== Estructura del repositorio <sec-estructura>

La @fig-arbol muestra las carpetas y los archivos del repositorio, y la @tab-carpetas describe el contenido de cada carpeta.

#figure(
  no-codly(
    ```text
    2026-j1-brazo-robotico/
    ├── README.md                        descripción, integrantes y enlaces
    ├── code/
    │   ├── firmware/                    firmware del ESP32 (sketch de Arduino)
    │   │   ├── firmware.ino             servidor HTTP, setup() y loop()
    │   │   ├── *.c y *.h                once módulos en C
    │   │   └── metricas_esp32.md        métricas medidas
    │   ├── index.html                   página del gemelo digital
    │   ├── web/                         scripts y estilo de la página
    │   └── test_servo/
    │       ├── test_servo.ino           barrido de un servo
    │       └── centrar_servos/
    │           └── centrar_servos.ino   centrado de los servos
    └── docs/
        ├── entregas/                    plan, informes de avance y presentación
        │   └── informe-final/           este informe: .typ, figuras y PDF
        └── investigaciones/             modelos e implementación de FABRIK
    ```,
  ),
  kind: image,
  caption: [Árbol del repositorio.],
) <fig-arbol>

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Carpeta o archivo], [Contenido]),
    [`README.md`], [Descripción del proyecto, integrantes, enlace a la bitácora y documentación.],
    [`code/firmware/`], [El firmware del ESP32: `firmware.ino` y once módulos `.c` con su `.h` (@sec-firmware). `arduino-cli` compila todos los archivos de la carpeta juntos. `metricas_esp32.md` guarda las métricas medidas.],
    [`code/index.html` y `code/web/`], [La página del gemelo digital (@sec-web).],
    [`code/test_servo/`], [Programas aparte para probar, centrar y calibrar los servos (@sec-auxiliares).],
    [`docs/entregas/`], [Plan de Proyecto, informes de avance, presentación y, en `informe-final/`, este informe con sus figuras.],
    [`docs/investigaciones/`], [Investigación de modelos e implementación de FABRIK, en Typst y en PDF, con sus referencias.],
  ),
  caption: [Contenido de cada carpeta del repositorio.],
) <tab-carpetas>

== Firmware del ESP32 <sec-firmware>

El firmware es el sketch de Arduino `code/firmware/firmware.ino`, con once módulos en C que se compilan junto con él (@tab-modulos). Las funciones de cada módulo se declaran en su `.h`, salvo las internas (`static`), que solo usa su propio `.c`.

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Archivo], [Contenido]),
    [`firmware.ino`], [Conexión WiFi, servidor HTTP con sus rutas, `setup()` y `loop()`.],
    [`configuracion.c` y `.h`], [Datos del brazo y parámetros: pulsos y tablas de los servos, saltos de los eslabones, esferas, matriz de colisiones y constantes de FABRIK y del movimiento.],
    [`numpy.c` y `.h`], [Tipos de vectores y matrices y funciones matemáticas básicas.],
    [`algebra_lineal.c` y `.h`], [Rotaciones y traslaciones 4×4 en coordenadas homogéneas.],
    [`cinematica.c` y `.h`], [Cinemática directa: puntos, marcos y esferas para cinco ángulos del modelo.],
    [`servos.c` y `.h`], [Conversión entre pulsos, grados del servo y grados del modelo.],
    [`plano.c` y `.h`], [Lo común de FABRIK: vectores del plano, cadena virtual, planos candidatos, recorte angular y control final.],
    [`fabrik.c` y `.h`], [La iteración de FABRIK v3 con la regla del codo.],
    [`colisiones.c` y `.h`], [Choques entre eslabones, tope del codo y mesa.],
    [`trayectoria.c` y `.h`], [Planificación del movimiento, con rampas y límites de velocidad.],
    [`busqueda.c` y `.h`], [Búsqueda de la muñeca y la pinza.],
    [`centralizador.c` y `.h`], [Estado del brazo, objetivo, pasos del movimiento y telemetría JSON.],
    [`metricas_esp32.md`], [Tabla con las métricas medidas.],
  ),
  caption: [Archivos del firmware.],
) <tab-modulos>

=== Funcionamiento general

`setup()` desactiva el detector de caídas de tensión (_brownout_), para que los picos de corriente de los servos no reinicien la placa. Después abre el monitor serie a 115200 baudios, reserva los cuatro timers PWM, se conecta a la red WiFi y desactiva el ahorro de energía del WiFi, para que la placa conteste en pocos milisegundos. Por último, registra las rutas del servidor, conecta los servos con sus pulsos mínimo y máximo, los lleva al home de a uno, con 300 ms entre servo y servo, e imprime la IP de la placa.

`loop()` atiende un pedido de la página, si hay uno, y cada 20 ms da un paso del movimiento (`avanzar`) y manda los pulsos que cambiaron (`mover_servos`). Si un paso se atrasa no recupera el tiempo, así que el brazo nunca va más rápido que lo planificado. La búsqueda corre dentro de `POST /set` y necesita más pila que los 8 KB que el core le da a `loop()`. Por eso la macro `SET_LOOP_TASK_STACK_SIZE` la sube a 16 KB.

=== Rutas del servidor

La @tab-api resume las rutas, y la @tab-telemetria, las claves de la telemetría. Todas las respuestas llevan el encabezado `Access-Control-Allow-Origin: *`, como hacía J5 en `/data`.

#pagebreak()

#figure(
  table(
    columns: (auto, auto, 1fr),
    table.header([Ruta], [Pedido], [Respuesta]),
    [`GET /`], [], [Un texto que indica que el servidor funciona.],
    [`GET /data`], [], [La telemetría en JSON (@tab-telemetria). Si no entra en el buffer de 16 KB, responde 500.],
    [`POST /set`], [Campos `x`, `y` y `z`, en cm], [`{"resultado", "error_cm", "metricas"}`. El resultado es `ok`, `fuera_de_alcance`, `bloqueado_por_limites`, `colision` u `ocupado`, si el brazo se está moviendo. Si falta un campo, no es un número o $z < 0$, responde 400 con `{"error"}` y el motivo.],
    [`POST /detener`], [], [`{"estado"}`: frena el brazo en el paso en que está.],
    [`POST /home`], [], [`{"resultado"}`: `ok` si el camino a Home no choca y el brazo arranca, `colision` si choca y `ocupado` si el brazo se está moviendo.],
  ),
  caption: [Rutas del servidor HTTP del ESP32.],
) <tab-api>

#figure(
  {
    set text(size: 9pt)
    table(
      columns: (auto, 1fr),
      table.header([Clave], [Contenido]),
      [`angles`], [Los cinco ángulos del modelo, en grados.],
      [`collision_detected`], [Si la pose actual choca.],
      [`colliding_centers`], [Los centros de las esferas que chocan.],
      [`sphere_radius`], [El radio de las esferas (1.5 cm).],
      [`spheres`], [Los centros de las 17 esferas, por eslabón.],
      [`puntos`], [Los puntos $bold(p)_0$ a $bold(p)_5$.],
      [`marcos`], [La rotación y el origen de cada eslabón, para ubicar las piezas.],
      [`esferas_en_choque`], [Las esferas que chocan, como pares (eslabón, esfera).],
      [`estado`], [`quieto`, `moviendo` o `detenido`.],
      [`pulsos_us`], [Los cinco pulsos que se mandan a los servos.],
      [`objetivo`], [El último objetivo, o `null`.],
      [`resultado`], [El resultado de la última búsqueda, o `null`.],
      [`error_cm`], [La distancia de $bold(p)_5$ al objetivo en la pose elegida.],
      [`metricas`], [Posiciones probadas, ejecuciones, iteraciones de la ejecución aceptada, iteraciones totales y tiempo de la búsqueda.],
      [`silueta`], [El mejor intento, con lo necesario para dibujarlo, su error y los servos fuera de rango, o `null`.],
      [`pose_final`], [La pose a la que va el brazo mientras se mueve, o `null`.],
    )
  },
  kind: table,
  caption: [Claves de la telemetría de `GET /data`.],
) <tab-telemetria>

=== Funciones

La @tab-funciones lista todas las funciones del firmware, agrupadas por archivo. 

#let archivo(nombre) = table.cell(colspan: 2, fill: luma(240))[#nombre]

#figure(
  {
    set text(size: 8.5pt)
    table(
      columns: (auto, 1fr),
      table.header([Función], [Objetivo]),
      archivo[*`firmware.ino`*],
      [`responder_json`], [Manda un JSON con el encabezado `Access-Control-Allow-Origin`.],
      [`responder_error`], [Responde 400 con el motivo del rechazo en el campo `error`.],
      [`leer_numero`], [Lee un número de un campo del formulario; falla si el texto no es un número.],
      [`manejar_data`], [Ruta `GET /data`: arma la telemetría y la manda. Imprime la métrica 3.],
      [`manejar_set`], [Ruta `POST /set`: valida `x`, `y` y `z`, le pasa el objetivo al centralizador y responde. Imprime las métricas 1 y 5 y prepara la 2.],
      [`manejar_detener`], [Ruta `POST /detener`: frena el brazo.],
      [`manejar_home`], [Ruta `POST /home`: planifica la vuelta a Home y la empieza si no choca.],
      [`mover_servos`], [Manda a cada servo el pulso del centralizador, si cambió.],
      [`ir_a_home`], [Lleva los servos a los pulsos del home de a uno, con 300 ms entre servo y servo.],
      [`setup`], [Conecta el WiFi, arranca el servidor y lleva los servos al home.],
      [`loop`], [Atiende la web y da un paso del movimiento cada 20 ms. Imprime la métrica 2.],
      archivo[*`centralizador.c`*],
      [`iniciar`], [Deja el brazo en el home, quieto y sin objetivo, como `setup()`.],
      [`pedir_objetivo`], [Valida el objetivo, corre la búsqueda y, si llega, empieza el movimiento. Escribe la respuesta de `/set`.],
      [`avanzar`], [Da un paso del movimiento. Antes lo revisa contra los choques; si chocara, frena el brazo y deja ese paso como silueta.],
      [`detener`], [Frena el brazo en el paso en que está.],
      [`pedir_home`], [Planifica el camino a Home y lo empieza si ningún paso choca.],
      [`telemetria`], [Arma el JSON de `/data` (@tab-telemetria).],
      [`escribir`], [Interna. Agrega texto al JSON, como `printf`, sin escribir fuera del buffer.],
      [`numero`, `numeros`], [Internas. Agregan un número, o `null` si no es finito, y una lista de números.],
      [`lista_puntos`, `lista_marcos`, `lista_esferas`], [Internas. Agregan los puntos $bold(p)_0$ a $bold(p)_5$, los marcos de los cinco eslabones y los centros de las esferas por eslabón.],
      [`centros`, `indices`], [Internas. Agregan las coordenadas de las esferas que chocan y los pares (eslabón, esfera).],
      [`dibujo`], [Interna. Agrega lo que la página necesita para dibujar una pose.],
      [`servos_fuera_de_rango`], [Interna. Marca, para cada servo, si el ángulo que hacía falta para llegar queda fuera de su rango.],
      [`metricas`], [Interna. Agrega los contadores de la última búsqueda, o `null`.],
      [`error_cm`], [Interna. El error de la última búsqueda, en cm.],
      archivo[*`busqueda.c`*],
      [`buscar`], [Busca una pose que llegue al objetivo desde la pose actual. Devuelve la pose, su camino y los contadores, o el motivo y la silueta si no llega.],
      [`alrededor`], [Interna. Los valores de la muñeca o la pinza alrededor de la posición neutra, de a 10°, dentro del rango.],
      [`misma_cadena`], [Interna. Si dos cadenas virtuales tienen el mismo $l_2$, $alpha$ y $d$.],
      [`revisar`], [Interna. Revisa los choques de una pose y del camino hasta ella.],
      [`aceptar`], [Interna. Acepta una pose válida si no choca y guarda su camino; si choca y es la primera, queda como silueta de `colision`.],
      [`llegar`], [Interna. Anota la pose que llega.],
      [`probar_posicion`], [Interna. Prueba una posición de la muñeca y la pinza en los planos candidatos, con los dos atajos de la cadena virtual.],
      archivo[*`plano.c`*],
      [`Ejecucion`], [Tipo: puntero a la función de iteración de una versión de FABRIK.],
      [`sumar`, `restar`, `por`, `dividir`], [Suma y resta de vectores del plano, y producto y división por un escalar.],
      [`norma`, `producto_escalar`], [La norma de un vector y el producto escalar.],
      [`u2`, `ang`], [El vector unitario a un ángulo dado y el ángulo de un vector, en grados.],
      [`cadena_virtual`], [La cadena virtual ($l_2$, $alpha$ y $d$) para una muñeca y una pinza, con la cinemática directa en la pose cero.],
      [`planos_candidatos`], [Paso 1: los planos que dejan $bold(p)_5$ sobre el objetivo, primero el que apunta hacia él, sin los que dejan la base fuera de rango.],
      [`objetivo_en_plano`], [El objetivo dentro del plano, medido desde el hombro.],
      [`alcanzable`], [Paso 0: si $norm(bold(T)) <= l_1 + l_2$.],
      [`cadena_estirada`], [La cadena estirada hacia el objetivo, sin límites: la silueta de `fuera_de_alcance`.],
      [`ajustar_angulo`], [Recorte angular: si el ángulo queda fuera del rango, lo lleva al tope más cercano.],
      [`en_rango`], [Si un ángulo está dentro del rango, módulo 360°.],
      [`rangos_fabrik`], [Los rangos de la base, el hombro y el codo, en grados del modelo.],
      [`es_valida`], [Control final: error de la iteración de $epsilon$ o menos, ángulos en rango y $bold(p)_5$, calculado con la cinemática directa, a $epsilon$ o menos del objetivo.],
      [`resolver_plano`], [Paso 0, iteración y control final en un plano.],
      [`resolver_planos`], [Prueba los planos candidatos en orden y se queda con el primero válido.],
      [`modulo`, `norm180`], [Internas. El resto de una división, entre 0 y el divisor, y un ángulo llevado a $[-180°, 180°)$.],
      archivo[*`fabrik.c`*],
      [`iterar`], [Paso 2: itera FABRIK en el plano, con los límites en cada paso y la regla del codo.],
      [`resolver`], [Pasos 0 a 3 y control final para una muñeca y una pinza dadas, probando los planos en orden.],
      archivo[*`colisiones.c`*],
      [`detectar_colisiones`], [Revisa los choques de una pose: pares de esferas, tope del codo y mesa.],
      [`contiene`, `marcar`], [Internas. Revisan si una esfera ya está en la lista y, si no estaba, la agregan a las que chocan.],
      [`agregar_par`], [Interna. Agrega un par de eslabones a los que chocan.],
      [`tocar_la_mesa`], [Interna. Agrega una esfera a las que tocan la mesa y a las que chocan.],
      archivo[*`trayectoria.c`*],
      [`puntos_vigilados`], [Los 22 puntos cuya velocidad se limita: $bold(p)_1$ a $bold(p)_5$ y los 17 centros de las esferas.],
      [`planificar`], [Los pasos de 20 ms de una pose a otra, con rampas y dentro de los límites de velocidad.],
      [`primer_choque`], [El primer paso del camino que choca, o −1.],
      [`fraccion`], [Interna. La fracción del camino recorrida en el instante $t$.],
      [`generar_pasos`], [Interna. Los pasos de una pose a otra, uno cada 20 ms.],
      [`respeta_limites`], [Interna. Si ningún paso gira una articulación ni mueve un punto más de lo permitido.],
      archivo[*`servos.c`*],
      [`pulso_a_servo`, `servo_a_pulso`], [Grados del servo para un pulso, interpolando en su tabla de calibración, y el pulso para un ángulo, con la tabla al revés.],
      [`servo_a_modelo`, `modelo_a_servo`], [Grados del modelo a partir de los del servo ($theta = "signo" dot s + "desvío"$) y la conversión inversa.],
      [`rango_servo`, `rango_modelo`], [El rango del servo en sus grados, con los pulsos que permite `configuracion.c`, y en grados del modelo.],
      [`home_modelo`], [La pose de Home en grados del modelo.],
      [`pulsos_de`], [Los cinco pulsos enteros de una pose, redondeados y recortados al rango de cada servo.],
      archivo[*`cinematica.c`*],
      [`np_linalg_norm`], [La distancia entre dos puntos 3D.],
      [`cinematica_directa`], [Los puntos, los marcos y las esferas del brazo para cinco ángulos del modelo.],
      archivo[*`algebra_lineal.c`*],
      [`matriz_rotacion_x`, `matriz_rotacion_y`, `matriz_rotacion_z`], [Rotaciones 4×4 alrededor de cada eje.],
      [`matriz_traslacion`], [Traslación 4×4.],
      [`aplicar_transformada`], [Aplica una transformación 4×4 a un punto 3D.],
      archivo[*`numpy.c`*],
      [`np_cos`, `np_sin`], [El coseno y el seno.],
      [`np_eye`, `np_identity`], [La matriz identidad 4×4.],
      [`np_append`], [Agrega la cuarta coordenada a un punto 3D.],
      [`np_matmul`], [El producto de una matriz 4×4 por un vector de cuatro coordenadas.],
      [`np_matmul_4x4_4x4`], [El producto de dos matrices 4×4.],
    )
  },
  kind: table,
  caption: [Funciones del firmware y su objetivo. Las internas se declaran `static` en su `.c`.],
) <tab-funciones>

=== Parámetros

La @tab-constantes reúne los parámetros de `configuracion.c` que no aparecen en otras tablas. Los pulsos de los servos están en la @tab-pines, las tablas de calibración, en la @tab-servos, y las esferas y la matriz de colisiones, en la @tab-esferas y la @tab-matriz.

#figure(
  table(
    columns: (auto, 1.3fr, 1fr),
    table.header([Constante], [Valor], [Uso]),
    [`DT`], [0.02 s], [Tiempo entre dos pasos del movimiento.],
    [`VEL_MAX_ARTICULACION`], [120 °/s], [Velocidad máxima de cada articulación.],
    [`VEL_MAX_PUNTO`], [20 cm/s], [Velocidad máxima de cada punto vigilado.],
    [`T_RAMPA`], [0.3 s], [Duración de las rampas de arranque y frenado.],
    [`EPSILON`], [0.5 cm], [Error máximo aceptado.],
    [`ETA`], [$10^(-4)$ cm], [Corte de FABRIK cuando $bold(p)_5$ ya casi no se mueve.],
    [`K_MAX`], [20], [Máximo de iteraciones de FABRIK.],
    [`PASO_BUSQUEDA`], [10°], [Paso de la búsqueda de la muñeca y la pinza.],
    [`MUNECA_NEUTRA`, `PINZA_NEUTRA`], [0° y 90°], [Posición neutra de la muñeca y de la pinza.],
    [`SALTO_0` a `SALTO_4`], [(0, 0, 4.58), (6.25, 0, 0), (5.89, 0, 0.5), (0, 0, −1.29) y (0, −4.33, 0) cm], [Traslación de cada eslabón hasta la articulación siguiente.],
    [`RADIO_ESFERA`], [1.5 cm], [Radio de las esferas.],
    [`TOPE_CODO`], [−139°], [Codo más cerrado permitido.],
    [`CAJA_PALA`], [$x$: −0.8 a 0.8, $y$: −4.33 a 0.8, $z$: −2.19 a 1.56 cm], [Caja de la mano para revisar la mesa.],
    [`PLANO_PISO_Z`], [0 cm], [Altura de la mesa.],
    [`TOL_COLISION`], [$10^(-9)$ cm], [Tolerancia numérica de los choques.],
    [`T_BASE_GLOBAL`], [(0, 0, 0)], [Posición de la base.],
  ),
  caption: [Parámetros del firmware (`configuracion.c`).],
) <tab-constantes>

== Página web <sec-web>

La página es `code/index.html`, con los scripts y el estilo de `code/web/` (@tab-web). Como en 2025, el navegador carga los scripts del disco, descarga three.js 0.160.0 de jsDelivr y le pide los datos al ESP32, a la dirección escrita en `conexion.js`. El panel tiene el formulario del objetivo, las opciones para mostrar las esferas y el brazo, los botones Home y Detener, el mensaje del resultado y los datos de la última búsqueda.

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Archivo], [Contenido]),
    [`index.html`], [La vista 3D y el panel. Importa three.js y sus controles de cámara y carga los scripts en orden.],
    [`web/style.css`], [El estilo: la vista ocupa la ventana y el panel queda arriba a la izquierda.],
    [`web/conexion.js`], [La dirección del ESP32 y los pedidos HTTP.],
    [`web/escena.js`], [La escena, la cámara, las luces, la grilla, los controles y la marca del objetivo.],
    [`web/piezas.js`], [Los vértices y los triángulos de las piezas impresas, sacados de sus STL.],
    [`web/brazo.js`], [El brazo 3D, armado con las piezas en el marco de cada eslabón.],
    [`web/esferas.js`], [Las esferas de colisión.],
    [`web/seleccion.js`], [La selección del objetivo con dos clics.],
    [`web/panel.js`], [Los datos y los mensajes del panel.],
    [`web/principal.js`], [El punto de entrada: une la escena, los brazos, las esferas, el panel y los pedidos, y maneja el formulario y los botones.],
  ),
  caption: [Archivos de la página.],
) <tab-web>

Por indicación del docente, la @tab-funciones-web lista solo las funciones principales, las que hacen falta para entender cómo la página manda los objetivos y dibuja el gemelo. Las demás son auxiliares para armar las piezas y la escena, y están documentadas con JSDoc en el código.

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Función (archivo)], [Qué hace]),
    [`pedirDatosCada` (`conexion.js`)], [Pide `GET /data` cada 100 ms, sin mandar un pedido nuevo hasta que termina el anterior, y le pasa la telemetría a `dibujar`. Después de tres fallas seguidas muestra «Sin conexión».],
    [`mandarObjetivo` (`conexion.js`)], [Manda `POST /set` con $x$, $y$ y $z$ y devuelve si el servidor lo aceptó, el código HTTP y la respuesta.],
    [`detener` e `irAHome` (`conexion.js`)], [Mandan `POST /detener` y `POST /home`.],
    [`crearEscena` y `dibujarSiempre` (`escena.js`)], [Arman la escena de three.js con su cámara y su renderizador, y la dibujan en cada cuadro.],
    [`crearBrazo` (`brazo.js`)], [Arma un brazo con las piezas impresas y devuelve la función que lo pone en una pose: ubica cada pieza con el marco de su eslabón (`marcos`).],
    [`actualizarEsferas` (`esferas.js`)], [Pone las esferas en sus centros. Las que chocan se ven siempre, en rojo; las demás, solo si está marcada la opción.],
    [`activarSeleccion` (`seleccion.js`)], [Maneja los dos clics: el primero, en el piso, fija $x$ e $y$ y levanta una línea vertical; el segundo, sobre esa línea, fija $z$. Escape cancela.],
    [`dibujar` (`principal.js`)], [Con cada telemetría dibuja tres brazos: la pose actual, la pose final en azul transparente mientras se mueve y la silueta en gris.],
    [`mover` (`principal.js`)], [Manda el objetivo del formulario o de los dos clics y avisa si el servidor lo rechazó o si el brazo estaba ocupado.],
    [`mostrarDatos` (`panel.js`)], [Llena el panel: estado, error, iteraciones, posiciones, tiempo de cálculo, ángulos, mejor intento y pulsos.],
    [`mensajeDe` (`panel.js`)], [Elige el mensaje según el estado y el resultado (@tab-resultados).],
  ),
  caption: [Funciones principales de la página.],
) <tab-funciones-web>

== Herramientas auxiliares y librería <sec-auxiliares>

El repositorio tiene dos programas aparte del firmware, que se suben al ESP32 en su lugar para preparar el hardware:

- `code/test_servo/centrar_servos/centrar_servos.ino` centra y calibra los servos con comandos por el monitor serie, a 115200 baudios. Con `0` a `4` se elige el servo; con `c`, el servo elegido va a 1500 µs (90°), y con los cinco ahí se montan los horns con el brazo en L. Con `h` todos los servos van al home del firmware, para comprobar que el brazo llega; con `w` el servo elegido se mueve un poco para cada lado, para identificarlo; con `+` y `-` el pulso cambia de a 25 µs, y con `m` se muestra el menú. Usa los mismos pulsos y tablas que `configuracion.c`. Sus funciones son `imprimirMenu`, `mostrarEstadoServo`, `moverAHome`, `moverTodosAHome`, `testWiggle`, `setup` y `loop`.
- `code/test_servo/test_servo.ino` prueba un servo en el pin 18: lo lleva a 1500 µs y lo barre hasta 1800 µs, hasta 1200 µs y de vuelta a 1500 µs, de a 5 µs cada 20 ms. Tiene solo `setup` y `loop`.

En la librería ESP32Servo 3.2.1 se cambiaron dos valores de su archivo `src/ESP32Servo.h`:

- `MIN_PULSE_WIDTH` pasó de 500 a 450 µs, porque la pinza baja hasta 450 µs y la librería no manda pulsos más cortos que ese mínimo.
- `DEFAULT_TIMER_WIDTH` pasó de 10 a 16 bits. Así el pulso se ajusta de a 0.3 µs y no de a 19.5 µs, que hacían avanzar el brazo a saltos.

== Cómo replicar el proyecto <sec-replicacion>

=== Software y versiones <sec-software-versiones>

El firmware se compiló y se subió desde la terminal con `arduino-cli`, para la placa ESP32 Dev Module (`esp32:esp32:esp32`). Hacen falta el core esp32 3.3.12 de Espressif y la librería ESP32Servo 3.2.1, con los dos cambios de la @sec-auxiliares en `Documentos/Arduino/libraries/ESP32Servo/src/ESP32Servo.h`. La página no necesita instalación: descarga three.js de internet al abrirse.

=== Pasos

+ Armar el brazo con los cinco MG90S: base, hombro, codo, muñeca y pinza.
+ Cablear el brazo: una de las tres salidas con jack de la fuente se enchufa en el jack hembra a bornera, y de la bornera salen el bus de +5 V, por la rama azul del arnés, y el de GND, por la marrón. Las señales de los servos van a D18, D19, D21, D22 y D23, y sus cables de +5 V y GND, a los buses. Las líneas de los servos se alargaron con extensiones soldadas y cables Dupont. El VIN y el GND del ESP32 también van a los buses.
+ Instalar el software de la @sec-software-versiones. Al compilar `code/firmware/`, `arduino-cli` compila `firmware.ino` junto con los `.c` y `.h` de la carpeta.
+ Para montar los horns, subir `centrar_servos.ino` por USB y prender la fuente. El ESP32 sigue alimentado por el USB y comparte el GND con los servos.
+ Escribir el nombre y la clave de la red WiFi en `ssid` y `password`, al principio de `firmware.ino`.
+ Subir el firmware por USB, con VIN desconectado.
+ Abrir el monitor serie a 115200 baudios y anotar la IP que imprime la placa cuando se conecta a la red. Escribirla en la constante `ESP32` de `code/web/conexion.js`, o agregar `?servidor=http://` y la IP al final de la dirección de la página.
+ Desconectar el USB, conectar VIN y prender la fuente. El ESP32 se conecta a la red y lleva el brazo al home.
+ Abrir `code/index.html` en una computadora conectada a la misma red y con acceso a internet para descargar three.js.


=== Red WiFi

Este proyecto mantiene el modo estación del firmware de J5, en el que el ESP32 y la computadora se conectan a la misma red WiFi, y la página descarga three.js de internet, igual que la de 2025. Con el ESP32 como Access Point, la computadora conectada a su red no tendría internet y la página no podría descargar three.js.

== Caso de uso: llevar la mano a un punto <sec-caso-uso>

El caso de uso parte de la función principal del sistema (@sec-procesos): el usuario pide un punto y el brazo lleva la punta de la pinza hasta él. Al empezar, el ESP32 está conectado a la red, la página muestra «Conectado» y el brazo está quieto en Home.

+ El usuario escribe `-12.88, -8.32, 10.69` en el formulario y aprieta Mover, o elige el punto con dos clics.
+ `mover` (`principal.js`) llama a `mandarObjetivo`, que manda `POST /set`.
+ `manejar_set` valida los números y llama a `pedir_objetivo`, que llama a `buscar`.
+ La búsqueda prueba la posición neutra de la muñeca y la pinza. FABRIK llega en una iteración, a 0.22 cm del objetivo, y ni la pose ni su camino chocan. La búsqueda tarda 202.6 ms.
+ El centralizador pasa a `moviendo` y la respuesta es `ok`.
+ Cada 20 ms, `loop()` llama a `avanzar`, que toma el siguiente paso y lo revisa contra los choques, y `mover_servos` manda los pulsos a los MG90S.
+ Cada 100 ms, la página pide `/data` y dibuja la pose actual y, en azul, la final, hasta que el brazo llega y el estado vuelve a `quieto`.

La @fig-secuencia muestra el mismo caso como diagrama de secuencia, y la @tab-resultados, los otros resultados posibles, con un objetivo medido de cada uno.

#let figura-secuencia = cetz.canvas(length: 0.8cm, {
  import cetz.draw: *
  let xs = (usuario: 0, pagina: 3.3, firmware: 6.6, central: 9.9, busqueda: 13.2, servos: 16.5)
  let fin = -15.3
  let actores = (("usuario", [Usuario]), ("pagina", [Página]), ("firmware", [`firmware.ino`]), ("central", [Centralizador]), ("busqueda", [Búsqueda]), ("servos", [MG90S]))
  for (clave, nombre) in actores {
    let x = xs.at(clave)
    line((x, -0.35), (x, fin), stroke: (paint: luma(140), dash: "dashed", thickness: 0.5pt))
    rect((x - 1.35, -0.35), (x + 1.35, 0.35), fill: luma(238), stroke: 0.6pt)
    content((x, 0), text(size: 7pt, weight: "bold", nombre))
  }
  let msg(a, b, y, cuerpo, vuelta: false) = {
    let xa = xs.at(a)
    let xb = xs.at(b)
    line((xa, y), (xb, y), stroke: (thickness: 0.6pt, dash: if vuelta { "dashed" } else { none }), mark: (end: if vuelta { "straight" } else { "stealth" }, fill: black, scale: 0.6))
    content(((xa + xb) / 2, y), anchor: "south", padding: 0.07, text(size: 6.5pt, cuerpo))
  }
  let marco(x0, y0, x1, y1, etiqueta, guarda) = {
    rect((x0, y0), (x1, y1), stroke: 0.6pt + luma(80))
    line((x0, y0 - 0.42), (x0 + 1.05, y0 - 0.42), (x0 + 1.25, y0 - 0.22), (x0 + 1.25, y0), stroke: 0.6pt + luma(80))
    content((x0 + 0.55, y0 - 0.21), text(size: 6.5pt, weight: "bold", etiqueta))
    content((x0 + 1.4, y0 - 0.21), anchor: "west", text(size: 6.5pt, guarda))
  }
  msg("usuario", "pagina", -1.0, [punto $(x, y, z)$])
  msg("pagina", "firmware", -1.8, [`POST /set` x, y, z])
  msg("firmware", "central", -2.6, [`pedir_objetivo()`])
  msg("central", "busqueda", -3.4, [`buscar()`])
  rect((13.05, -3.55), (13.35, -5.25), fill: luma(220), stroke: 0.5pt)
  content((13.5, -4.4), anchor: "west", align(left, text(size: 6pt)[FABRIK, choques \ y trayectoria \ (171 a 786 ms)]))
  msg("busqueda", "central", -5.5, [pose y camino, o motivo], vuelta: true)
  msg("central", "firmware", -6.3, [respuesta JSON], vuelta: true)
  msg("firmware", "pagina", -7.1, [`{"resultado", "error_cm", ...}`], vuelta: true)
  marco(-1.5, -7.6, 17.95, -14.9, [alt], [[resultado `ok`]])
  marco(5.0, -8.3, 17.7, -10.6, [loop], [[cada 20 ms, hasta llegar]])
  msg("firmware", "central", -9.2, [`avanzar()`])
  msg("firmware", "servos", -10.0, [`writeMicroseconds()`])
  marco(-1.3, -10.9, 11.6, -13.3, [loop], [[cada 100 ms]])
  msg("pagina", "firmware", -11.6, [`GET /data`])
  msg("firmware", "pagina", -12.3, [telemetría JSON], vuelta: true)
  msg("pagina", "usuario", -13.0, [pose actual y final], vuelta: true)
  line((-1.5, -13.6), (17.95, -13.6), stroke: (paint: luma(80), dash: "dashed", thickness: 0.6pt))
  content((-1.35, -13.68), anchor: "north-west", text(size: 6.5pt)[[otro resultado]])
  msg("pagina", "usuario", -14.5, [silueta y mensaje], vuelta: true)
})

#figure(
  figura-secuencia,
  caption: [Diagrama de secuencia del caso de uso. Las flechas llenas son llamadas o pedidos, y las punteadas, respuestas.],
) <fig-secuencia>

#pagebreak()

#figure(
  {
    set text(size: 9pt)
    table(
      columns: (auto, 1fr, 1.4fr, auto),
      table.header([Resultado], [Cuándo pasa], [Qué muestra la página], [Ejemplo medido]),
      [`ok`], [Una pose llega a 0.5 cm o menos y ni ella ni su camino chocan. El brazo se mueve.], [«Moviendo hacia el objetivo», con la pose final en azul. Al llegar, «Objetivo alcanzado (error 0.22 cm)».], [(−12.88, −8.32, 10.69)],
      [`fuera_de_alcance`], [Ninguna posición pasa el Paso 0. El brazo no se mueve.], [«Fuera de alcance: ninguna posición de la muñeca llega a ese punto», con la cadena estirada como silueta.], [(20, 0, 3)],
      [`bloqueado_por_limites`], [El punto está al alcance, pero los topes de los servos no dejan llegar. El brazo no se mueve.], [«Bloqueado por límites: los topes de los servos no dejan llegar. Mejor intento a ... cm», con el mejor intento como silueta y los servos en un tope marcados.], [(0.29, 3.86, 6.91)],
      [`colision`], [Todas las poses que llegan chocan, ellas o su camino. El brazo no se mueve.], [«Colisión: todas las poses que llegan chocan. En rojo, las esferas que chocan», con la primera pose que chocaba como silueta.], [(−3.09, 4.02, 3.71)],
      [`ocupado`], [Llega un objetivo mientras el brazo se mueve. El movimiento sigue.], [«El brazo se está moviendo: apretá Detener antes de mandar otro objetivo».], [],
    )
  },
  kind: table,
  caption: [Resultados posibles de `POST /set` y lo que ve el usuario. Los ejemplos son objetivos de la medición de las métricas (@sec-metricas).],
) <tab-resultados>

= Otra Documentación Relacionada <sec-otra>

== Fotos del brazo <sec-fotos>

La @fig-fotos-brazo y la @fig-fotos-conexion muestran el hardware construido. Cada servo lleva un rótulo con su articulación y el pin del ESP32 al que va su señal, los mismos del esquemático de la @sec-conexiones.

#let foto(archivo, ancho: auto, alto: auto) = image("figuras/" + archivo, width: ancho, height: alto)

#figure(
  grid(
    columns: 2,
    column-gutter: 10pt,
    align: bottom,
    foto("brazo-armado.jpg", alto: 7.2cm), foto("servos-rotulados.jpg", alto: 7.2cm),
    v(2pt), v(2pt),
    text(size: 8pt)[(a) El brazo armado sobre su soporte.], text(size: 8pt)[(b) Vista desde arriba, con los servos rotulados.],
  ),
  caption: [El brazo con los cinco servos MG90S (@sec-cadena y @sec-conexiones).],
) <fig-fotos-brazo>

#figure(
  grid(
    columns: 2,
    column-gutter: 10pt,
    align: bottom,
    foto("cableado-esp32.jpg", alto: 7.2cm), foto("brazo-y-gemelo.jpg", alto: 7.2cm),
    v(2pt), v(2pt),
    text(size: 8pt)[(a) El ESP32 con los cables de señal rotulados, el GND común y el arnés de 5 V.], text(size: 8pt)[(b) El brazo y, detrás, el gemelo digital en la computadora.],
  ),
  caption: [Las conexiones del ESP32 (@sec-conexiones) y el brazo junto a la página (@sec-web).],
) <fig-fotos-conexion>

== Capturas de la página <sec-capturas>

La @fig-capturas muestra la página en los cuatro resultados de la @tab-resultados, con los objetivos de ejemplo de esa tabla. En cada captura se ven la vista 3D, con el brazo y las esferas, y el panel con el mensaje y los datos de la búsqueda (@sec-web).

#let captura(archivo, texto) = if capturas-listas {
  image("figuras/" + archivo, width: 100%)
} else {
  rect(width: 100%, height: 4.6cm, fill: luma(245), stroke: (paint: luma(150), dash: "dashed"), align(center + horizon, text(size: 8pt)[Captura pendiente: #texto]))
}

#figure(
  grid(
    columns: 2,
    column-gutter: 10pt,
    row-gutter: 6pt,
    captura("captura-ok.jpg", [objetivo alcanzado]), captura("captura-fuera.jpg", [fuera de alcance]),
    text(size: 8pt)[(a) `ok`: el brazo va hacia el objetivo y la pose final se ve en azul.], text(size: 8pt)[(b) `fuera_de_alcance`: la cadena estirada, en gris.],
    captura("captura-limites.jpg", [bloqueado por límites]), captura("captura-colision.jpg", [colisión]),
    text(size: 8pt)[(c) `bloqueado_por_limites`: el mejor intento, en gris, y los servos en un tope marcados.], text(size: 8pt)[(d) `colision`: la primera pose que chocaba, con las esferas del choque en rojo.],
  ),
  kind: image,
  caption: [La página del gemelo digital en los cuatro resultados.],
) <fig-capturas>

== Video <sec-video>

El video muestra el caso de uso de la @sec-caso-uso con el brazo y la página: un objetivo que se alcanza y los tres casos en que el brazo no se mueve (fuera de alcance, bloqueado por los límites de los servos y colisión de las esferas). El enlace está en la @sec-enlaces.



== Enlaces <sec-enlaces>

#{
  set par(first-line-indent: 0pt, justify: false)
  set text(size: 9pt)
  grid(
    columns: (auto, 1fr),
    column-gutter: 10pt,
    row-gutter: 8pt,
    [*Repositorio*], link(repo),
    [*Bitácora*], link(bitacora),
    [*Investigación de modelos*], link(pdf-investigacion),
    [*Implementación de FABRIK*], link(pdf-implementacion),
    [*Video*], if enlace-video == none [pendiente (@sec-video)] else { link(enlace-video) },
  )
}

#show: apendice

#pagebreak(weak: true)
#heading(numbering: none)[Apéndice A: Materiales y Presupuesto] <sec-materiales>

La @tab-materiales lista todo el hardware necesario para construir el brazo, con el precio aproximado de cada elemento en la fecha en que se consultó, dentro del período del proyecto. Como pide la plantilla, no se incluye la computadora. El proyecto no usa servicios en la nube ni suscripciones, y la red WiFi es la que ya existe en el lugar de uso. Los SG90 que tenía el brazo de 2025 se reemplazaron por los MG90S, y el potenciómetro y los dos pulsadores, por la página web, así que no figuran en la lista.

#let ml(url) = link(url)[Mercado Libre]

#figure(
  table(
    columns: (1fr, auto, auto, auto, 1.1fr),
    align: (left, center, right, left, left),
    table.header([Elemento], [Cant.], [Precio aprox.], [Origen], [Referencia del precio]),
    [Kit de piezas impresas en 3D del brazo (6 grados de libertad, sin controlador ni servos)], [1], [\$54~000], [Cátedra], [#ml("https://www.mercadolibre.com.ar/kit-piezas-brazo-robotico-6-dof-scontrolador-sservos/up/MLAU174706937"), 11/10/2026],
    [Fuente de PC ATX de 500 W], [1], [\$30~000], [Cátedra], [#ml("https://www.mercadolibre.com.ar/fuente-alimentacion-pc-atx-500w-ds-ds500/up/MLAU3007127831"), 11/10/2026],
    [Placa NodeMCU ESP32 de 38 pines], [1], [\$15~000], [Cátedra], [#ml("https://www.mercadolibre.com.ar/nodemcu-esp32-38-pines-micro-usb-wifi-bluetooth-42-esp32s-placa-de-desarrollo-de-iot-controlador-wifi-compatible-con-arduino-y-micro-python/p/MLA34891403"), 11/10/2026],
    [Servo MG90S de la base], [1], [\$8~250], [Cátedra], [Estimado: un cuarto del pack de cuatro.],
    [Servos Tower Pro MG90S, pack de cuatro], [1], [\$32~990], [Comprado], [#ml("https://www.mercadolibre.com.ar/servo-motor-tower-pro-mg90s-180-grados-18k-engranajes-metalicos-x4/p/MLA78751048?pdp_filters=item_id%3AMLA2052233557"), 2/11/2026],
    [Cables Dupont: 15 macho-hembra y 1 hembra-hembra], [16], [\$3~500], [Comprado], [Electrónica Univel (calle 3 n.º 712, La Plata), 5/10/2026],
    [Conector jack hembra a bornera de 2 pines], [1], [\$3~000], [Comprado], [Electrónica Univel, 5/10/2026],
    table.cell(colspan: 2)[*Total*], [*\$146~740*], [], [],
  ),
  caption: [Materiales y presupuesto del proyecto, en pesos argentinos.],
) <tab-materiales>
