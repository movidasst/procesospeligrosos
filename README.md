# IPERC · La Movida de SST+

Herramienta web basada en el proyecto **COVENIN 4001:2026, 1.ª revisión (en consulta pública)**. Dominio: https://iperc.movidasst.com/

## Metodología principal: anexo C

El anexo C es informativo. La aplicación integra C.1 a C.7:

- C.1–C.3: identificación y análisis de probabilidad y consecuencias previsibles; C.4: exposición y frecuencia.
- C.5: matriz cualitativa NP × NC como consulta independiente; no se inventan cortes para convertir IP numérico en baja, media o alta.
- C.6 y C.7: índices A (personas), B (procedimientos), C (capacitación), D (exposición), S (severidad). Cada uno admite 1, 2 o 3. IP = A+B+C+D y NR = IP×S.
- Tabla C.4: trivial 4; tolerable 5–8; moderado 9–16; importante 17–24; intolerable 25–36. Clasificación de significatividad explícita de C.4: trivial no, demás sí.
- C.7: razón social, fecha, área, proceso, puesto, actividad, tarea, peligro, riesgo, requisito legal, índices, nivel, cinco jerarquías y medidas de control. Disponible como vista, hoja Excel Modelo_C7 y PDF A3.
- El riesgo residual es una extensión de seguimiento: se mantiene la prioridad inicial hasta verificar los controles.

**Discrepancia del proyecto:** la leyenda general C.7 difiere de C.4 en significatividad y acciones. La herramienta documenta la diferencia, usa la clasificación explícita de C.4 y no autoriza la ejecución de trabajos.

## Método opcional

ISO 45002:2023 como orientación de gestión, con matriz propia 5×5 de La Movida. ISO 45002 no prescribe esa fórmula. Los métodos anteriores se mantienen únicamente para compatibilidad con registros históricos; sus escalas no se mezclan.

## Modos de uso

Modo Curso (guía paso a paso) y Modo Profesional (formulario completo). La caracterización de la exposición y el análisis de barreras complementan el modelo C.7. No sustituyen mediciones higiénicas ni evaluaciones especializadas.

## Registros y exportaciones

Las evaluaciones se sincronizan por integrante mediante las RPC existentes de Supabase, que conservan el objeto JSON completo. El navegador mantiene caché individual y borradores. Excel: la hoja Matriz_IPERC permite importación; Modelo_C7 sirve para consulta y presentación. PDF: informe detallado y matriz C.7 en A3. El respaldo JSON conserva todos los métodos.

No se migran las evaluaciones históricas a COVENIN automáticamente. Se deben reevaluar con sus propios criterios.

## Pruebas

`npm install --no-save jsdom@26.1.0` y `node tests/save-matrix-dom.cjs`. Incluye comprobación de las 243 combinaciones de índices, validación de campos, conservación de datos y guardado con RPC simuladas.
