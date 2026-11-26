# Preguntas abiertas

Preguntas que deben resolverse para pasar del diseño a la implementación. La número 1 bloquea el diseño fino de la automatización de pagos.

## Proceso actual (levantamiento)

1. **¿Cuál es la secuencia actual de aplicación de pagos?** Quién recibe los pagos, en qué orden se aplican cuando una unidad tiene varios adeudos (¿vencidos primero?, ¿recargos antes que capital?), cómo se trata un pago parcial, uno sin referencia y uno mayor al adeudo. *(Pregunta abierta #1: aún no se ha podido preguntar a la administración actual.)*
2. ¿Quién administra hoy y con qué herramientas (hojas de cálculo, sistema comercial, papel)? ¿Qué reportes entrega y a quién?
3. ¿Qué comprobante recibe hoy el vecino por su pago y en cuánto tiempo?

## Banco y canales

4. ¿En qué banco está la cuenta del condominio y qué formatos de estado de cuenta entrega (CSV, TXT, XML, PDF)? ¿Permite descarga automática o conexión (API/banca en línea) o solo descarga manual?
5. ¿La cuenta admite CLABE referenciada o referencias alfanuméricas por unidad en SPEI? ¿Qué longitud y formato de referencia acepta el banco?
6. ¿Qué canales se aceptan hoy (SPEI, tarjeta, depósito, efectivo) y cuáles se quieren mantener o eliminar?

## Reglas de negocio

7. ¿Cuál es el orden de aplicación correcto según el reglamento del condominio: adeudos vencidos, recargos, cuota vigente? ¿El orden es fijo o lo define la asamblea?
8. ¿Cómo se calculan los recargos: porcentaje fijo, por mes, desde qué día, con tope? ¿Se condonan alguna vez y quién lo autoriza?
9. ¿La cuota es igual para todas las unidades o varía (tipo, superficie, indiviso)?
10. ¿Se manejan fondos separados (operación, reserva, extraordinarios) y los pagos se reparten entre fondos?
11. ¿Qué pasa con el saldo a favor: se aplica solo al siguiente periodo o puede devolverse?

## Fiscal y comprobantes

12. **¿Se emite CFDI por las cuotas?** ¿El condominio está constituido como asociación civil con RFC y obligaciones fiscales, o los recibos son internos?
13. ¿El recibo interno requiere folio consecutivo controlado o alguna formalidad específica?

## Excepciones y gobierno

14. ¿Quién aprueba la resolución de excepciones (solo el administrador, o el comité aprueba ciertos casos, por ejemplo pagos sin respaldo bancario o condonaciones)?
15. ¿Quién puede revertir una aplicación y quién puede reabrir un periodo cerrado?
16. ¿Qué nivel de acceso tendrá el comité: solo lectura de reportes o también bitácora completa?

## Escala y datos

17. ¿Cuántas unidades tiene el condominio y cuántos pagos se reciben al mes (aproximado)? ¿Hay picos (inicio de mes)?
18. ¿Existe un padrón actual confiable de unidades y propietarios, y en qué formato está?
19. ¿Hay historial de adeudos por migrar o se arranca desde un corte limpio aprobado por la asamblea?
20. ¿Qué datos de contacto de los vecinos están disponibles y con qué consentimiento (aviso de privacidad) para enviar notificaciones?

## Técnicas (para la fase de implementación)

21. ¿Dónde se alojará el sistema y quién pagará/administrará esa infraestructura?
22. ¿La consulta del vecino será web, app móvil o ambas?
23. ¿Qué nivel de disponibilidad se espera de la consulta en «tiempo real» (el saldo se actualiza al aplicar el pago; la ingestión bancaria depende de la periodicidad que el banco permita)?
