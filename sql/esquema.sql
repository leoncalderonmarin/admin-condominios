-- ============================================================================
-- Administración de Condominios — Esquema SQL inicial
-- BORRADOR v0.1 — Etapa de investigación y diseño. NO es un esquema de
-- producción: refleja el modelo de datos PROPUESTO en docs/diseno.md y puede
-- cambiar cuando se resuelvan las preguntas de docs/preguntas-abiertas.md
-- (empezando por la secuencia actual de aplicación de pagos).
--
-- Dialecto: SQL estándar con tipos comunes (compatible en lo esencial con
-- PostgreSQL / MySQL / SQLite para prototipar). Montos en centavos enteros
-- para evitar errores de redondeo con decimales.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Unidades y propietarios
-- ----------------------------------------------------------------------------

CREATE TABLE unidades (
    id              INTEGER PRIMARY KEY,
    clave           TEXT NOT NULL UNIQUE,          -- Ej. 'T5-203'
    referencia_pago TEXT NOT NULL UNIQUE,          -- Referencia que el vecino usa al pagar (SPEI)
    tipo            TEXT,                          -- Ej. 'departamento', 'casa'
    activa          INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE propietarios (
    id            INTEGER PRIMARY KEY,
    unidad_id     INTEGER NOT NULL REFERENCES unidades(id),
    nombre        TEXT NOT NULL,
    correo        TEXT,
    telefono      TEXT,
    es_propietario INTEGER NOT NULL DEFAULT 1,     -- 1 propietario, 0 residente/inquilino
    vigente_desde TEXT NOT NULL,                   -- Fecha AAAA-MM-DD
    vigente_hasta TEXT                             -- NULL = vigente
);

-- ----------------------------------------------------------------------------
-- Periodos, cuotas y fondos
-- ----------------------------------------------------------------------------

CREATE TABLE periodos (
    id           INTEGER PRIMARY KEY,
    anio         INTEGER NOT NULL,
    mes          INTEGER NOT NULL CHECK (mes BETWEEN 1 AND 12),
    fecha_limite TEXT,                             -- Último día para pagar sin recargo
    cerrado      INTEGER NOT NULL DEFAULT 0,       -- 1 = periodo con candado
    UNIQUE (anio, mes)
);

CREATE TABLE fondos (
    id          INTEGER PRIMARY KEY,
    nombre      TEXT NOT NULL UNIQUE,              -- 'operación', 'reserva', 'extraordinario'
    descripcion TEXT
);

CREATE TABLE cuotas (
    id         INTEGER PRIMARY KEY,
    periodo_id INTEGER NOT NULL REFERENCES periodos(id),
    tipo_unidad TEXT,                              -- NULL = aplica a todas las unidades
    fondo_id   INTEGER REFERENCES fondos(id),
    monto      INTEGER NOT NULL                    -- Centavos
);

-- ----------------------------------------------------------------------------
-- Cargos (lo que cada unidad debe)
-- ----------------------------------------------------------------------------

CREATE TABLE cargos (
    id                INTEGER PRIMARY KEY,
    unidad_id         INTEGER NOT NULL REFERENCES unidades(id),
    periodo_id        INTEGER REFERENCES periodos(id),
    fondo_id          INTEGER REFERENCES fondos(id),
    concepto          TEXT NOT NULL,
    tipo              TEXT NOT NULL,               -- 'cuota' | 'recargo' | 'extraordinario' | 'otro'
    monto             INTEGER NOT NULL,            -- Centavos
    fecha_vencimiento TEXT,
    estado            TEXT NOT NULL DEFAULT 'pendiente'
                      -- 'pendiente' | 'parcial' | 'aplicado' | 'cancelado'
);

-- Detalle de los cargos que no son la cuota ordinaria (multas, áreas comunes…)
CREATE TABLE cargos_extra (
    id             INTEGER PRIMARY KEY,
    cargo_id       INTEGER NOT NULL UNIQUE REFERENCES cargos(id),
    motivo         TEXT,
    autorizado_por TEXT,
    documento_ref  TEXT                            -- Acta, aviso, etc.
);

-- ----------------------------------------------------------------------------
-- Pagos recibidos (tal como llegaron) y su aplicación
-- ----------------------------------------------------------------------------

CREATE TABLE pagos_recibidos (
    id              INTEGER PRIMARY KEY,
    unidad_id       INTEGER REFERENCES unidades(id),  -- NULL hasta identificarse
    monto           INTEGER NOT NULL,                 -- Centavos
    fecha_pago      TEXT NOT NULL,
    canal           TEXT NOT NULL,                    -- 'spei' | 'tarjeta' | 'deposito' | 'efectivo'
    referencia_cruda TEXT,                            -- Referencia tal como vino del banco
    clave_rastreo   TEXT,
    folio_bancario  TEXT UNIQUE,                      -- Llave de idempotencia de la ingestión
    estado          TEXT NOT NULL DEFAULT 'recibido'
                    -- 'recibido' | 'identificado' | 'aplicado' | 'excepcion' | 'revertido'
    ,
    origen          TEXT NOT NULL DEFAULT 'ingesta'   -- 'ingesta' automática | 'manual'
);

-- Cómo se repartió cada pago entre los cargos de la unidad.
-- Una reversión NO borra la fila: se marca revertida y se liga al movimiento
-- compensatorio.
CREATE TABLE aplicaciones (
    id                    INTEGER PRIMARY KEY,
    pago_id               INTEGER NOT NULL REFERENCES pagos_recibidos(id),
    cargo_id              INTEGER NOT NULL REFERENCES cargos(id),
    monto_aplicado        INTEGER NOT NULL,           -- Centavos
    orden_aplicacion      INTEGER,                    -- Posición dentro del reparto del pago
    regla_aplicada        TEXT,                       -- Ej. 'adeudo_vencido', 'recargo', 'cuota_vigente', 'saldo_a_favor'
    revertida             INTEGER NOT NULL DEFAULT 0,
    aplicacion_reversa_id INTEGER REFERENCES aplicaciones(id)
);

-- ----------------------------------------------------------------------------
-- Recibos
-- ----------------------------------------------------------------------------

CREATE TABLE recibos (
    id            INTEGER PRIMARY KEY,
    folio         INTEGER NOT NULL UNIQUE,            -- Consecutivo
    pago_id       INTEGER NOT NULL REFERENCES pagos_recibidos(id),
    unidad_id     INTEGER NOT NULL REFERENCES unidades(id),
    monto_total   INTEGER NOT NULL,                   -- Centavos
    fecha_emision TEXT NOT NULL,
    cfdi_uuid     TEXT                                -- Solo si se define que se emite CFDI
);

-- ----------------------------------------------------------------------------
-- Bitácora inmutable de eventos
-- ----------------------------------------------------------------------------

CREATE TABLE bitacora (
    id         INTEGER PRIMARY KEY,
    fecha_hora TEXT NOT NULL,                         -- ISO 8601
    actor      TEXT NOT NULL,                         -- Usuario o 'sistema'
    accion     TEXT NOT NULL,                         -- Ej. 'pago.ingerido', 'pago.aplicado', 'aplicacion.revertida', 'excepcion.resuelta'
    entidad    TEXT NOT NULL,                         -- Tabla afectada
    entidad_id INTEGER,
    detalle    TEXT,                                  -- JSON con el detalle del evento
    ip         TEXT
);

-- Índices de apoyo para las consultas más frecuentes (saldo por unidad,
-- cargos abiertos por periodo, excepciones por resolver).
CREATE INDEX idx_cargos_unidad_estado   ON cargos (unidad_id, estado);
CREATE INDEX idx_aplicaciones_pago      ON aplicaciones (pago_id);
CREATE INDEX idx_aplicaciones_cargo     ON aplicaciones (cargo_id);
CREATE INDEX idx_pagos_estado           ON pagos_recibidos (estado);
CREATE INDEX idx_bitacora_entidad       ON bitacora (entidad, entidad_id);
