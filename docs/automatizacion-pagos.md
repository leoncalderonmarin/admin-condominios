# Automatización de recepción y aplicación de pagos — investigación

> Documento de investigación, etapa de diseño. La secuencia propuesta retoma el patrón de automatización de pagos que el autor construyó en Concord Servicing (2022–2025): ingestión automática de registros, identificación, aplicación por reglas de negocio, conciliación y excepciones revisadas por una persona.

## 1. La secuencia actual: desconocida (pregunta abierta #1)

**Hoy no se conoce la secuencia actual de aplicación de pagos del condominio.** No se ha podido preguntar a quien administra actualmente cómo recibe los pagos, cómo los identifica, en qué orden los aplica ni cómo concilia. Por tanto:

- Este documento **no afirma** que la secuencia propuesta sea la actual.
- La primera tarea del proyecto es levantar esa información (ver `preguntas-abiertas.md`): quién recibe, en qué banco y canales, con qué referencias, en qué orden se aplica un pago cuando hay varios adeudos, cómo se trata un pago parcial o sin referencia, y qué se entrega hoy al vecino como comprobante.
- Cuando se conozca, la secuencia actual se documentará aquí como «estado actual» y se comparará contra la propuesta antes de automatizar nada: automatizar un proceso que no se entiende solo acelera sus errores.

## 2. Secuencia propuesta (ideal)

### Paso 1 — Recepción del pago
Canales previstos, en orden de preferencia por trazabilidad:

1. **SPEI / transferencia con CLABE referenciada por unidad.** Cada unidad tiene una referencia única (ver `unidades.referencia_pago`); el vecino la captura al transferir. Es el canal ideal: el pago llega identificado desde el origen.
2. **Tarjeta** (terminal o liga de pago asociada a la unidad).
3. **Depósito en ventanilla / practicaja**, con la referencia escrita en la ficha.
4. **Efectivo** entregado a la administración: es el único canal con registro manual, y exige folio y doble registro (quién recibió y quién registró).

### Paso 2 — Ingestión automática
- El sistema descarga o recibe los movimientos del banco (archivo de estado de cuenta en el formato que el banco entregue —CSV, TXT, XML— o conexión automática si el banco la ofrece) con una periodicidad definida (diaria como mínimo; por horas si el canal lo permite).
- Cada movimiento se guarda **crudo** en `pagos_recibidos` antes de interpretarse: monto, fecha, referencia tal como vino, clave de rastreo y folio bancario.
- **Idempotencia:** el folio bancario es único; si el mismo movimiento aparece en dos archivos o dos descargas, se ingiere una sola vez.

### Paso 3 — Identificación del pago → unidad
En orden:
1. Referencia exacta → unidad dueña de la referencia.
2. Referencia parcial o con errores de captura → coincidencia probable (se propone, no se aplica sola si hay ambigüedad).
3. Sin referencia → candidatos por monto exacto contra cargos abiertos y por historial del pagador; si no hay un candidato claro, el pago queda **sin identificar** y pasa a excepciones.

### Paso 4 — Casación con los cargos del periodo
- Se listan los cargos abiertos de la unidad (pendientes o parciales) y se verifica que el monto tenga sentido contra ellos.
- Un pago puede cubrir varios cargos; un cargo puede recibir varios pagos (pagos parciales).

### Paso 5 — Aplicación en orden (regla propuesta)
El monto identificado se reparte en este orden, generando un registro en `aplicaciones` por cada cargo tocado:

1. **Adeudos vencidos** (el más antiguo primero).
2. **Recargos** generados por esos adeudos.
3. **Cuota vigente** del periodo en curso.
4. **Saldo a favor**: si sobra dinero, queda registrado como crédito de la unidad para el siguiente periodo (visible para el vecino).

> El orden exacto es una **regla de negocio por confirmar** con la administración y el reglamento del condominio (pregunta abierta): algunos condominios aplican primero recargos, otros primero capital. El sistema debe permitir configurar el orden, no fijarlo en el código.

### Paso 6 — Recibo y notificación
- Al completarse la aplicación se genera el **recibo** con folio consecutivo (y CFDI si se define que aplica).
- Se notifica al vecino: monto recibido, detalle de la aplicación (a qué cargos fue cada peso) y saldo resultante.
- El saldo consultable por el vecino se actualiza en ese momento (tiempo real, sin esperar cortes).

### Paso 7 — Conciliación diaria automática
- Cada día el sistema compara: pagos en el sistema contra movimientos del estado de cuenta.
- Resultado esperado: todo casado. Lo que no casa va a la **cola de excepciones** (paso 8), no se ajusta a mano en silencio.

### Paso 8 — Cola de excepciones (revisión humana)
Casos típicos:

| Caso | Tratamiento propuesto |
|---|---|
| Pago sin referencia y sin candidato claro | Queda sin identificar; el administrador lo asigna a mano con la evidencia disponible. |
| Pago parcial (menor al adeudo) | Se aplica hasta donde alcanza siguiendo el orden de aplicación; el resto del cargo queda pendiente y visible. |
| Pago mayor al adeudo | El excedente queda como saldo a favor (paso 5.4). |
| Pago duplicado sospechoso (mismo monto, misma unidad, fechas cercanas) | Se marca y **no** se aplica hasta que una persona confirme si es duplicado real o dos pagos legítimos. |
| Movimiento en el banco que no está en el sistema | Se ingiere tarde con su fecha real y se marca su origen. |
| Pago en el sistema sin respaldo bancario | Alerta inmediata: posible error de registro o fraude; requiere revisión del administrador y, según se defina, del comité. |

## 3. Qué se automatiza, qué queda manual y por qué

**Se automatiza:**
- Ingestión de movimientos bancarios y su registro crudo.
- Identificación por referencia y casación con cargos.
- Aplicación por reglas y cálculo de saldos.
- Generación de recibos y notificaciones.
- Conciliación diaria y detección de duplicados.
- Generación de cargos de cada periodo y reportes de cobranza/morosidad.

**Queda manual (a propósito):**
- Resolución de excepciones: un pago ambiguo aplicado mal es peor que un pago esperando revisión; el costo de equivocarse con el dinero de un vecino es alto y la decisión necesita contexto que el sistema no tiene.
- Registro de pagos en efectivo (canal sin rastro bancario automático).
- Definición de reglas: montos de cuota, recargos, orden de aplicación y aprobaciones los fijan administración/asamblea, no el sistema.

## 4. Controles

- **Bitácora inmutable** (`bitacora`): cada ingestión, identificación, aplicación, reversión y resolución de excepción queda registrada con actor (persona o «sistema»), fecha y detalle. Nada se borra.
- **Reversibilidad:** una aplicación incorrecta se revierte con movimientos compensatorios ligados a la aplicación original (`aplicaciones.aplicacion_reversa_id`); el historial muestra el error y su corrección, no los esconde.
- **Idempotencia:** folio bancario único; la ingestión y la aplicación pueden repetirse sin duplicar efectos.
- **Alertas:** pago sin respaldo bancario, duplicado sospechoso, excepción que envejece sin resolverse, diferencia de conciliación al cierre del periodo.
- **Separación de funciones:** quien resuelve una excepción no debería ser quien la generó cuando el origen fue manual; el comité tiene visibilidad de supervisión (ver roles en `diseno.md`).
- **Cierre de periodo con candado:** un periodo cerrado no acepta aplicaciones nuevas sin reapertura registrada en bitácora.
