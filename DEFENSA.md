# Guía para la defensa (10 minutos)

## Antes de entrar

- Terminal 1 con `node sut\servidor.js` corriendo.
- Abiertos en el editor: `paginas/pedido_pagina.py`, `datos/login.json` y `rendimiento/escenario.md`.
- Abiertos en el navegador: `reportes/reporte.html`, `reportes/reporte_hallazgos.html` y `rendimiento/resultados/100vu/reporte/index.html`.

## Guion sugerido

| Minuto | Qué mostrar | Qué decir |
|---|---|---|
| 0–1 | La respuesta | «Salimos / salimos con condiciones / no salimos, y estas son las dos métricas que lo sostienen…» Se empieza por la respuesta, como pidió el gerente. |
| 1–3 | `paginas/pedido_pagina.py` | **El Page Object.** Los selectores viven aquí y no en las pruebas. Se localiza por `data-test` con `get_by_test_id`: cero XPath. Si la pantalla cambia, se corrige un solo archivo. |
| 3–4 | La misma clase, `continuar_a_envio()` y `aplicar_cupon()` | **Las esperas explícitas.** `expect(self.boton_continuar).to_be_enabled()` espera a que el botón se habilite, porque empieza deshabilitado. `expect_response(...)` espera la respuesta de `POST /cupones/validar` antes de seguir. Nunca se usa `sleep`. |
| 4–5 | `datos/login.json` y el reporte | **El data driven.** Seis filas con id y propósito: 2 positivas y 4 negativas (clave incorrecta 401, cuenta desactivada 403, usuario vacío, clave vacía). Los datos están fuera del código. |
| 5–6 | `reportes/reporte_hallazgos.html` | **La captura en cada fallo.** H01: el consultor ve el café inactivo, que la especificación dice que no debe ver. La captura está incrustada en el reporte. |
| 6–8 | `escenario.md` y el reporte de 100 usuarios | **La carga.** Las cinco líneas y los umbrales se acordaron antes (lo prueba el historial de Git). Luego la tabla de 10, 50 y 100 usuarios frente a los umbrales. |
| 8–10 | — | La pregunta incómoda. |

## La pregunta incómoda: respuestas preparadas

**«La campaña es de al menos 100 usuarios. ¿Cómo saben que aguanta?»**
Se probaron 100 usuarios simultáneos, el nivel exacto de la campaña, además de 10 y 50 para ver la tendencia. Si el gerente quiere margen, el plan acepta `-Jusuarios=200` sin tocar nada.

**«Lo probaron en su computadora. Producción no es localhost.»**
Es cierto, y por eso la decisión lleva condiciones. Las cifras valen para este ambiente: servidor y JMeter en la misma máquina, sin red de por medio y con el estado en memoria. La mitigación es vigilar el p95 y la tasa de error durante la primera hora de la campaña, con un umbral de reversión acordado.

**«¿Por qué cada usuario virtual tiene su propia cuenta? ¿No es hacer trampa?»**
Es lo contrario. El sistema limita a 60 las validaciones de cupón por minuto **por usuario** (`servidor.js`: `const clave = s.usuario`). Si los 100 hilos usaran la misma cuenta, después de 60 validaciones por minuto todo serían errores 429: un error del diseño de la prueba, no del sistema. En la campaña real cada cliente tiene su cuenta.

**«¿Y si un cliente le da doble clic a Confirmar?»**
El portal deshabilita el botón mientras envía, y cada pedido viaja con una `Idempotency-Key`. Si se repite la misma llave, el sistema devuelve el mismo pedido en lugar de cobrar dos veces. El plan de carga manda una llave distinta por pedido, igual que el portal.

**«¿Por qué miran el p95 y no el promedio?»**
El promedio esconde la cola. Con un p95 de 800 ms, 95 de cada 100 clientes esperan menos que eso; el promedio puede verse bien aunque 1 de cada 10 clientes espere varios segundos.

**«Si todo responde en milisegundos, ¿dónde está el cuello de botella?»**
Hay que decirlo como hipótesis, no como hecho:
1. Node.js atiende todo en un solo hilo, con un solo proceso y sin clúster. Cuando la CPU de ese hilo se sature, la latencia va a crecer de golpe y no poco a poco.
2. El servidor escribe una línea en consola por cada petición, y esa escritura compite con la atención de las peticiones.
3. El estado vive en memoria: los pedidos y la bitácora crecen durante toda la campaña. En producción, con base de datos, el costo sería otro.
4. JMeter y el servidor comparten la misma CPU, así que una parte del tiempo medido es del propio generador de carga.
5. El límite de 60 validaciones por minuto por usuario funciona como un cuello de botella por política: frena a un cliente que reintenta muy rápido (o a un bot).

**«¿Cómo sé que sus pruebas pueden fallar?»**
El hallazgo H01 falla de verdad y deja captura. Además, si se cambia el total esperado en `datos/pedido.json` (21200 por 21201), la prueba del flujo falla en la línea del cobro.

**«¿Los umbrales los pusieron después de ver los números?»**
No. `rendimiento/escenario.md` está en un commit anterior al de los resultados: `git log --oneline`.
