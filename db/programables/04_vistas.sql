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

