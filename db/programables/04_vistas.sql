-- =====================================================================
-- 04_vistas.sql
-- 10 vistas
-- Plataforma de asignación y evaluación de prácticas preprofesionales
-- Se ejecuta en PostgreSQL (editor SQL de Supabase) después de 00_datos_prueba.sql.
-- Orden de ejecución: 01, 02, 03, 04, 05 y luego 06_pruebas.sql.
-- =====================================================================

-- ---------------------------------------------------------------------
-- V01 | Vista: v_carrera_facultad
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_carrera_facultad AS
SELECT c.id AS carrera_id,
       c.nombre AS carrera,
       c.min_asignaturas,
       f.id AS facultad_id,
       f.nombre AS facultad,
       (SELECT count(*) FROM usuario u
         WHERE u.carrera_id = c.id AND u.rol = 'estudiante') AS estudiantes
FROM carrera c
JOIN facultad f ON f.id = c.facultad_id;

-- ---------------------------------------------------------------------
-- V02 | Vista: v_vacantes_disponibles
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_vacantes_disponibles AS
SELECT v.convocatoria_id,
       c.nombre AS convocatoria,
       e.id AS empresa_id,
       e.nombre AS empresa,
       e.ciudad,
       v.cantidad AS vacantes_totales,
       fn_vacantes_ocupadas(v.convocatoria_id, e.id) AS ocupadas,
       fn_vacantes_disponibles(v.convocatoria_id, e.id) AS disponibles,
       fn_convenio_vigente(e.id) AS convenio_vigente
FROM vacante v
JOIN convocatoria c ON c.id = v.convocatoria_id
JOIN empresa e ON e.id = v.empresa_id;

-- ---------------------------------------------------------------------
-- V03 | Vista: v_inscripciones_ordenadas
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_inscripciones_ordenadas AS
SELECT i.id AS inscripcion_id,
       i.convocatoria_id,
       e.nombre AS empresa,
       row_number() OVER (PARTITION BY i.convocatoria_id, i.empresa_id
                          ORDER BY i.fecha_hora, i.id) AS posicion,
       u.cedula,
       u.apellidos || ' ' || u.nombres AS estudiante,
       ca.nombre AS carrera,
       i.fecha_hora
FROM inscripcion i
JOIN usuario u ON u.id = i.estudiante_id
JOIN carrera ca ON ca.id = u.carrera_id
JOIN empresa e ON e.id = i.empresa_id;

-- ---------------------------------------------------------------------
-- V04 | Vista: v_empresas_convenio
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_empresas_convenio AS
SELECT e.id AS empresa_id,
       e.nombre AS empresa,
       e.ciudad,
       e.sector,
       e.responsable_laboral,
       ult.fecha_fin AS convenio_hasta,
       fn_convenio_vigente(e.id) AS vigente,
       ult.fecha_fin - current_date AS dias_restantes
FROM empresa e
LEFT JOIN LATERAL (
    SELECT c.fecha_fin
    FROM convenio c
    WHERE c.empresa_id = e.id
    ORDER BY c.fecha_fin DESC
    LIMIT 1
) ult ON TRUE;

-- ---------------------------------------------------------------------
-- V05 | Vista: v_estado_estudiante
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_estado_estudiante AS
SELECT i.id AS inscripcion_id,
       i.convocatoria_id,
       u.cedula,
       u.apellidos || ' ' || u.nombres AS estudiante,
       pref.nombre AS empresa_elegida,
       ver.asignaturas_aprobadas,
       ver.cumple,
       asi.empresa AS empresa_asignada,
       CASE
           WHEN asi.empresa IS NOT NULL THEN 'ASIGNADO'
           WHEN ver.cumple IS NULL      THEN 'INSCRITO (sin verificar)'
           WHEN ver.cumple              THEN 'PENDIENTE DE ASIGNACION'
           ELSE 'NO CUMPLE'
       END AS estado
FROM inscripcion i
JOIN usuario u ON u.id = i.estudiante_id
JOIN empresa pref ON pref.id = i.empresa_id
LEFT JOIN LATERAL (
    SELECT v.asignaturas_aprobadas, v.cumple
    FROM verificacion v
    WHERE v.inscripcion_id = i.id
    ORDER BY v.verificado_en DESC, v.id DESC
    LIMIT 1
) ver ON TRUE
LEFT JOIN LATERAL (
    SELECT e.nombre AS empresa
    FROM asignacion a
    JOIN empresa e ON e.id = a.empresa_id
    WHERE a.inscripcion_id = i.id AND a.vigente
) asi ON TRUE;

