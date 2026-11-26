# Administración de Condominios

Sistema para simplificar la administración de un condominio: padrón de unidades y propietarios, cuotas y cargos, recepción y aplicación automática de pagos, conciliación bancaria y consulta de saldos en tiempo real para cada vecino.

## Estado del proyecto

**Etapa: investigación y documentación de diseño.** Todavía no se escribe la aplicación. Este repositorio contiene, por ahora:

- El diseño de la estructura básica de funcionamiento: módulos, modelo de datos y roles.
- La investigación sobre cómo automatizar la recepción y la aplicación de pagos.
- El esquema SQL inicial (borrador v0.1) derivado del modelo de datos propuesto.
- La lista de preguntas abiertas que deben resolverse antes de programar.

La pregunta abierta número uno es conocer la **secuencia actual de aplicación de pagos** del condominio (hoy no documentada); el diseño propone la secuencia ideal sin afirmar que sea la actual.

## El problema que resuelve

En la administración típica de un condominio, los pagos de los vecinos se reciben por transferencia, tarjeta o depósito, y alguien tiene que identificarlos uno por uno, aplicarlos a mano contra los cargos de cada unidad y conciliarlos contra el estado de cuenta. Ese trabajo manual es lento, se repite cada mes y es la fuente principal de errores: pagos aplicados a la unidad equivocada, duplicados, saldos que no cuadran y vecinos que no pueden verificar su estado de cuenta sin pedirlo por teléfono o mensajería.

Este proyecto busca eliminar esa captura y aplicación manual repetida, y darle a cada vecino la capacidad de consultar su saldo actualizado en el momento en que su pago se aplica.

## De dónde viene el diseño

El diseño de la automatización de pagos retoma la experiencia profesional de su autor en Concord Servicing (julio de 2022 – diciembre de 2025), donde los pagos se recibían y aplicaban inicialmente a mano con hojas de cálculo —más de 16,000 pagos individuales al día— hasta que se construyó la automatización completa: ingestión automática de paquetes de registros del día anterior, reglas de negocio por contrato para decidir cómo se aplica cada pago, y un CRM integral (backend y frontend) para operar y consultar el resultado. Este proyecto traslada ese mismo patrón —recepción, identificación, aplicación por reglas, conciliación y excepciones revisadas por una persona— a la escala de un condominio.

## Principios de diseño

1. **Cero captura manual repetida.** Todo dato que ya existe en un sistema (banco, archivo, padrón) se ingiere automáticamente; nadie teclea dos veces el mismo pago.
2. **Toda aplicación de pago es trazable y reversible.** Cada peso aplicado queda registrado: de qué pago vino, a qué cargo se aplicó, con qué regla y cuándo. Si algo se aplicó mal, se revierte con un movimiento compensatorio registrado en la bitácora, nunca borrando el historial.
3. **El vecino consulta su saldo en tiempo real.** En cuanto un pago se aplica, el saldo de la unidad se actualiza y el vecino puede consultarlo (cuotas, cargos, pagos y saldo a favor) sin depender de que alguien le conteste.
4. **La automatización propone; la persona decide las excepciones.** Los pagos que no casan limpiamente (sin referencia, parciales, duplicados sospechosos) no se fuerzan: van a una cola de excepciones para revisión humana.

## Estructura del repositorio

| Ruta | Contenido |
|---|---|
| `docs/diseno.md` | Estructura básica: módulos, modelo de datos propuesto y roles. |
| `docs/automatizacion-pagos.md` | Investigación de la automatización de recepción y aplicación de pagos. |
| `docs/preguntas-abiertas.md` | Preguntas por resolver antes y durante el desarrollo. |
| `sql/esquema.sql` | Esquema SQL inicial (borrador v0.1) del modelo de datos propuesto. |
| `src/modulos/` | (Planeado) Módulos base: padrón, cuotas y cargos, reportes. |
| `src/pagos/` | (Planeado) Recepción, identificación y aplicación de pagos. |
| `src/conciliacion/` | (Planeado) Conciliación bancaria y cola de excepciones. |
| `src/consultas/` | (Planeado) Consultas del vecino en tiempo real. |

## Stack planeado

Node.js · Express · SQL · React

*(Planeado, aún no instalado: el `package.json` es solo un marcador del proyecto.)*
