# Diseño — estructura básica de funcionamiento

> Documento de diseño, etapa de investigación. Describe cómo funcionaría el sistema; todavía no es una especificación de implementación. La secuencia actual de aplicación de pagos del condominio es desconocida (ver `preguntas-abiertas.md`, pregunta 1), por lo que este diseño describe el funcionamiento **propuesto**.

## 1. Módulos

### 1.1 Padrón de unidades y propietarios
- Alta y edición de unidades (departamentos/casas) con su identificador interno y su **referencia de pago** (la clave que el vecino usa al transferir, derivada de la unidad).
- Propietarios y residentes por unidad, con datos de contacto para notificaciones.
- Historial de cambios de propietario/residente (quién vivía en la unidad en cada periodo importa para los adeudos).

### 1.2 Cuotas y cargos
- Definición de periodos (mes) y de la cuota ordinaria por periodo.
- Cuotas diferenciadas si el condominio las maneja (por tipo de unidad, por ejemplo).
- Cargos extra: multas, recargos, cuotas extraordinarias aprobadas en asamblea, renta de áreas comunes, etc.
- Generación automática de los cargos de cada periodo para todas las unidades (nadie captura cuota por cuota).

### 1.3 Recepción de pagos
- Canales: SPEI/transferencia con CLABE referenciada por unidad, tarjeta, depósito en ventanilla o en efectivo registrado.
- Ingestión automática de los movimientos bancarios (archivo de estado de cuenta o conexión con el banco, según lo que el banco del condominio permita).
- Cada pago recibido se guarda **tal como llegó** (monto, fecha, referencia cruda, canal, comprobante) antes de cualquier interpretación.

### 1.4 Aplicación de pagos
- Identificación del pago → unidad (por referencia; si falta, por reglas de coincidencia y, en último caso, revisión humana).
- Casación del pago contra los cargos abiertos de la unidad.
- Aplicación en un orden definido por reglas (ver `automatizacion-pagos.md`): adeudos vencidos → recargos → cuota vigente → saldo a favor.
- Cada aplicación genera movimientos individuales pago→cargo, reversibles.

### 1.5 Conciliación
- Comparación diaria automática entre pagos registrados en el sistema y movimientos del estado de cuenta.
- Diferencias a la cola de excepciones: pagos en el banco que no están en el sistema, pagos en el sistema sin respaldo bancario, montos que no coinciden.
- Idempotencia: un mismo movimiento bancario nunca se ingiere ni se aplica dos veces.

### 1.6 Recibos y notificaciones
- Generación del recibo al aplicarse un pago (con folio consecutivo).
- Notificación al vecino (correo y/o mensajería) con el detalle: monto recibido, cómo se aplicó y saldo resultante.
- Pendiente de definir si se requiere CFDI (ver `preguntas-abiertas.md`).

### 1.7 Consultas del vecino en tiempo real
- Cada vecino consulta solo su unidad: cargos del periodo, historial de pagos, aplicaciones, saldo actual y saldo a favor.
- La consulta lee el mismo saldo que produce la aplicación de pagos: en cuanto un pago se aplica, el saldo visible se actualiza (sin procesos nocturnos de por medio).

### 1.8 Reportes a la asamblea y al comité
- Estado de cobranza por periodo: cuánto se generó, cuánto se aplicó, cuánto queda por cobrar y de qué unidades.
- Morosidad por unidad y antigüedad de adeudos.
- Flujo por fondo (operación, reserva, extraordinario) si el condominio separa fondos.
- Corte mensual exportable para la asamblea.

## 2. Modelo de datos propuesto

Esquema inicial en `sql/esquema.sql` (borrador v0.1). Tablas principales:

| Tabla | Para qué | Campos clave | Relaciones |
|---|---|---|---|
| `unidades` | Cada departamento/casa | `id`, `clave` (ej. «T5-203»), `referencia_pago` (única), `tipo`, `activa` | — |
| `propietarios` | Propietario/residente de una unidad en un periodo de tiempo | `id`, `unidad_id`, `nombre`, `correo`, `telefono`, `es_propietario`, `vigente_desde`, `vigente_hasta` | → `unidades` |
| `periodos` | Meses de cobranza | `id`, `anio`, `mes`, `fecha_limite`, `cerrado` | — |
| `cuotas` | Cuota ordinaria definida para un periodo | `id`, `periodo_id`, `tipo_unidad`, `monto` | → `periodos` |
| `cargos` | Cada cargo generado a una unidad (cuota del periodo o cargo suelto) | `id`, `unidad_id`, `periodo_id`, `concepto`, `tipo` (cuota/recargo/extraordinario/otro), `monto`, `fecha_vencimiento`, `estado` (pendiente/parcial/aplicado/cancelado) | → `unidades`, → `periodos` |
| `cargos_extra` | Detalle/origen de cargos no ordinarios (multas, áreas comunes, extraordinarios) | `id`, `cargo_id`, `motivo`, `autorizado_por`, `documento_ref` | → `cargos` |
| `pagos_recibidos` | Cada pago tal como llegó del banco o del canal | `id`, `unidad_id` (puede ser nulo hasta identificarse), `monto`, `fecha_pago`, `canal` (spei/tarjeta/deposito/efectivo), `referencia_cruda`, `clave_rastreo`, `folio_bancario` (único, para idempotencia), `estado` (recibido/identificado/aplicado/excepcion/revertido), `origen` (ingesta automática o registro manual) | → `unidades` |
| `aplicaciones` | Cómo se repartió un pago entre cargos | `id`, `pago_id`, `cargo_id`, `monto_aplicado`, `orden_aplicacion`, `regla_aplicada`, `revertida`, `aplicacion_reversa_id` | → `pagos_recibidos`, → `cargos` |
| `recibos` | Recibo emitido por un pago aplicado | `id`, `folio` (consecutivo único), `pago_id`, `unidad_id`, `monto_total`, `fecha_emision`, `cfdi_uuid` (si aplica) | → `pagos_recibidos`, → `unidades` |
| `fondos` | Destino contable de los cargos/pagos | `id`, `nombre` (operación/reserva/extraordinario), `descripcion` | ← referenciado por `cargos` y reportes |
| `bitacora` | Registro inmutable de eventos | `id`, `fecha_hora`, `actor` (usuario o «sistema»), `accion`, `entidad`, `entidad_id`, `detalle` (JSON), `ip` | Transversal |

Notas del modelo:

- El **saldo de una unidad no se guarda como un número editable**: se calcula de sus cargos menos sus aplicaciones vigentes. El «saldo a favor» es lo aplicado que excede los cargos (un pago mayor a lo adeudado queda como aplicación anticipada al siguiente cargo o como crédito registrado, según la regla que se defina).
- `pagos_recibidos.folio_bancario` único es la llave de **idempotencia**: si el banco reporta dos veces el mismo movimiento, la segunda ingesta se detecta y se descarta.
- Nada se borra: cancelar o revertir cambia estados y crea movimientos compensatorios, todo asentado en `bitacora`.

## 3. Roles

| Rol | Qué puede hacer |
|---|---|
| **Administrador** | Opera todo: padrón, cuotas y cargos, ingestión de pagos, revisión de la cola de excepciones, reversión de aplicaciones, recibos, reportes y cortes. |
| **Comité** | Consulta de supervisión: cobranza, morosidad, conciliación y reportes; puede aprobar o rechazar excepciones según se defina (ver preguntas abiertas). Sin capacidad de modificar pagos. |
| **Vecino** | Consulta únicamente su unidad: saldo en tiempo real, cargos, pagos, aplicaciones y recibos. Puede descargar sus recibos y actualizar sus datos de contacto. |

## 4. Flujo general (resumen)

1. Al abrir el periodo, el sistema genera los cargos de todas las unidades.
2. Los pagos llegan por los canales definidos y se ingieren automáticamente.
3. Cada pago se identifica, se casa con los cargos abiertos y se aplica por reglas.
4. Se genera el recibo, se notifica al vecino y su saldo visible se actualiza al momento.
5. Al cierre del día, la conciliación automática compara sistema contra banco; lo que no cuadra va a excepciones.
6. El administrador (y el comité, según se defina) resuelve las excepciones; todo queda en bitácora.
