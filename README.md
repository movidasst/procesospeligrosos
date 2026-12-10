# IPERC 2.0 · La Movida de SST+

https://iperc.movidasst.com/

## Base metodológica exclusiva para evaluaciones nuevas

Proyecto COVENIN 4001:2026, 1.ª revisión en consulta pública; anexo C informativo (C.1–C.7). Los demás métodos se conservan para consultar los registros históricos, sin convertirlos a COVENIN ni mezclar escalas.

- C.1–C.3: análisis de probabilidad del daño y consecuencias previsibles; C.4: exposición.
- C.5: consulta cualitativa independiente, sin equivalencia inventada entre IP numérico y NP cualitativo.
- C.6–C.7: A, B, C, D y S; IP = A+B+C+D; NR = IP×S.
- Tabla C.4: trivial 4; tolerable 5–8; moderado 9–16; importante 17–24; intolerable 25–36. El proyecto presenta una diferencia entre C.4 y la leyenda C.7 sobre significatividad y acciones; se documenta y no se usa para autorizar trabajos.
- La valoración residual prevista y verificada, el seguimiento y el control documental son ampliaciones de gestión, no columnas normativas adicionales obligatorias de C.7.

## Funcionalidades

Organizaciones independientes por integrante y estructura reutilizable (sede, área, proceso, puesto, actividad y tarea); matriz filtrable, vista C.7 y vista operativa; tablero por organización; medidas individualizadas con jerarquía, responsable, plazo, criterio y verificación; seguimiento de vencimientos; registro de evaluación especializada, participación y revisión; duplicación de escenarios; copias de borradores en nube; historial de modificaciones; exportación Excel, PDF, JSON y CSV del plan de controles.

La herramienta no reemplaza mediciones higiénicas, estudios especializados, requisitos legales ni el juicio profesional.

## Supabase

Se conserva el acceso y las evaluaciones existentes. Se añadieron tres migraciones: `iperc_covenin_integridad_historial_v2`, `iperc_v2_conflictos_historial_consulta` e `iperc_v2_organizaciones_borradores`. El servidor recalcula COVENIN, valida índices y evidencia, protege versiones y conserva versiones anteriores desde la actualización. Las nuevas tablas privadas tienen RLS y no permiten lectura directa a roles públicos. Las RPC verifican la sesión y limitan los datos al integrante.

No se migran ni recalculan silenciosamente los registros históricos. Los borradores están separados de los registros definitivos. La edición desconectada conserva pendientes en caché; los conflictos se advierten y requieren revisión manual.

## Pruebas

GitHub Actions ejecuta `node tests/save-matrix-dom.cjs` con jsdom y RPC simuladas: 243 combinaciones, validaciones, guardado, doble clic, edición, sincronización, pérdida de conectividad, fallo de almacenamiento, organizaciones y borradores.

## Alcance de esta versión

El CSV permite utilizar las medidas como insumo para el PSST; no existe todavía sincronización directa con el Constructor de PSST. Los informes especializados se documentan como texto y referencias, sin almacenamiento de archivos adjuntos. Se conserva el archivo HTML principal y las funciones históricas por compatibilidad; una refactorización modular y las pruebas visuales con usuarios reales siguen siendo mejoras posteriores.


## V3 · Consolidación de COVENIN 4001

- Demo disponible **solo tras iniciar sesión**, con tres escenarios precargados, acceso directo a cada uno de los siete pasos, conservación de cambios válidos durante la práctica y regreso a las evaluaciones reales. No se usan RPC para guardar datos ficticios.
- Cinco niveles diferenciados en la interfaz; motor de cálculo y estilos separados en `assets/iperc-core.js` y `assets/iperc.css`. El resto de la lógica sigue en el HTML.
- Valoración inicial, residual previsto y residual verificado; no se presenta una reducción prevista como riesgo vigente.
- Medidas individualizadas, recursos, atajos por jerarquía y eliminación con control verificado. Los campos anteriores se conservan en un bloque de compatibilidad y se evita duplicar medidas idénticas en los listados.
- Inventario de tareas registradas, cobertura (al menos un escenario válido por tarea), reutilización de contexto y referencias legales, calendario mensual y resolución de conflictos (descargar local, recuperar remoto o conservar copia independiente).
- PDF ejecutivo, técnico, C.7, plan de controles, seguimiento y ficha individual. Excel añade las hojas Valoraciones, Plan_controles y Seguimiento. CSV de agenda y plan como insumo del PSST.
- Adjuntos privados por evaluación guardada: PDF/JPG/PNG de hasta 1 MiB, 20 por evaluación y 20 MiB por integrante. Los archivos se descargan por separado, no dentro de los respaldos Excel/JSON. Eliminar la evaluación elimina sus adjuntos asociados.
- Migraciones `sql/iperc_v3_guard.sql` y `sql/iperc_v3_evidencias.sql`: validaciones documentales, revisión especializada, fechas, rechazo de versión cero y registros DEMO, evidencia privada con RLS y autorización por token de sesión.
- Las evaluaciones históricas de otros métodos permanecen separadas. El archivo de consulta pública puede cambiar: no se afirma conformidad definitiva.

### Límites

No existe sincronización automática con el Constructor PSST (se exporta el plan para su uso como insumo). La refactorización es parcial, no se ha migrado toda la lógica a componentes. Los adjuntos requieren una evaluación guardada y una sesión válida. Las pruebas automatizadas no sustituyen una verificación visual en dispositivos reales o una auditoría de seguridad completa. No se recalculan ni migran silenciosamente registros antiguos.
