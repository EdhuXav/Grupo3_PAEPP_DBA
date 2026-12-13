-- =====================================================================
-- 06_pruebas.sql
-- Código de prueba de los 50 elementos, en el orden del informe
-- Plataforma de asignación y evaluación de prácticas preprofesionales
-- Se ejecuta en PostgreSQL (editor SQL de Supabase) después de 00_datos_prueba.sql.
-- Orden de ejecución: 01, 02, 03, 04, 05 y luego 06_pruebas.sql.
-- =====================================================================

-- Utilidad de prueba (no es uno de los 50 elementos): ejecuta una sentencia y devuelve OK o el
-- mensaje de error, para poder mostrar en una sola captura los rechazos de las reglas de negocio.
CREATE OR REPLACE FUNCTION fn_probar(p_sentencia TEXT)
RETURNS TEXT
LANGUAGE plpgsql AS $$
BEGIN
    EXECUTE p_sentencia;
    RETURN 'OK: la sentencia se ejecutó sin errores';
EXCEPTION WHEN OTHERS THEN
    RETURN 'ERROR: ' || SQLERRM;
END;
$$;

-- Utilidades de prueba: obtienen identificadores por su valor natural (CALL no admite subconsultas como argumento).
CREATE OR REPLACE FUNCTION pb_usuario_id(p_cedula TEXT) RETURNS INTEGER
LANGUAGE sql STABLE AS $$ SELECT id FROM usuario WHERE cedula = p_cedula $$;

CREATE OR REPLACE FUNCTION pb_empresa_id(p_ruc TEXT) RETURNS INTEGER
LANGUAGE sql STABLE AS $$ SELECT id FROM empresa WHERE ruc = p_ruc $$;

CREATE OR REPLACE FUNCTION pb_carrera_id(p_nombre TEXT) RETURNS INTEGER
LANGUAGE sql STABLE AS $$ SELECT id FROM carrera WHERE nombre = p_nombre $$;

CREATE OR REPLACE FUNCTION pb_periodo_id(p_nombre TEXT) RETURNS INTEGER
LANGUAGE sql STABLE AS $$ SELECT id FROM periodo WHERE nombre = p_nombre $$;

CREATE OR REPLACE FUNCTION pb_inscripcion_id(p_cedula TEXT, p_convocatoria_id INTEGER) RETURNS INTEGER
LANGUAGE sql STABLE AS $$
    SELECT id FROM inscripcion
    WHERE estudiante_id = pb_usuario_id(p_cedula) AND convocatoria_id = p_convocatoria_id
$$;

CREATE OR REPLACE FUNCTION pb_asignacion_vigente_id(p_inscripcion_id INTEGER) RETURNS INTEGER
LANGUAGE sql STABLE AS $$ SELECT id FROM asignacion WHERE inscripcion_id = p_inscripcion_id AND vigente $$;

-- IMPORTANTE: ejecute cada paso por separado, en el orden indicado, sobre la base recién cargada
-- con 00_datos_prueba.sql. Los pasos marcados 'SIN CAPTURA' solo preparan datos.

-- [F01] fn_validar_cedula - paso 1 - CON CAPTURA
SELECT c.cedula, fn_validar_cedula(c.cedula) AS es_valida
FROM (VALUES ('1201234562'), ('1234567890'), ('1260123456'),
             ('9901234567'), ('12012345'), ('12ABC45678')) AS c(cedula);

-- [F02] fn_estado_convocatoria - paso 1 - CON CAPTURA
SELECT id, nombre, apertura::date AS apertura, cierre::date AS cierre,
       fn_estado_convocatoria(apertura, cierre) AS estado
FROM convocatoria
ORDER BY id;

-- [F03] fn_convenio_vigente - paso 1 - CON CAPTURA
SELECT id, nombre,
       fn_convenio_vigente(id)                    AS vigente_hoy,
       fn_convenio_vigente(id, current_date + 30) AS vigente_en_30_dias
FROM empresa
ORDER BY id;

-- [F04] fn_vacantes_ocupadas - paso 1 - CON CAPTURA
SELECT e.id, e.nombre, fn_vacantes_ocupadas(2, e.id) AS ocupadas_en_fase_2
FROM empresa e
ORDER BY e.id;

-- [F05] fn_vacantes_disponibles - paso 1 - CON CAPTURA
SELECT v.empresa_id, e.nombre, v.cantidad AS total,
       fn_vacantes_ocupadas(v.convocatoria_id, v.empresa_id)    AS ocupadas,
       fn_vacantes_disponibles(v.convocatoria_id, v.empresa_id) AS disponibles
FROM vacante v
JOIN empresa e ON e.id = v.empresa_id
WHERE v.convocatoria_id = 2
ORDER BY v.empresa_id;

-- [F06] fn_cumple_minimo - paso 1 - CON CAPTURA
SELECT p.cedula, c.nombre AS carrera, c.min_asignaturas AS minimo, p.aprobadas,
       fn_cumple_minimo(u.id, p.aprobadas) AS cumple
FROM (VALUES ('1201234562', 30), ('1201234562', 29), ('1207890128', 35),
             ('1207890128', 34), ('0000000000', 40)) AS p(cedula, aprobadas)
LEFT JOIN usuario u ON u.cedula = p.cedula
LEFT JOIN carrera c ON c.id = u.carrera_id;

-- [F07] fn_posicion_inscripcion - paso 1 - CON CAPTURA
SELECT i.id AS inscripcion, i.empresa_id, u.apellidos,
       fn_posicion_inscripcion(i.id) AS posicion
FROM inscripcion i
JOIN usuario u ON u.id = i.estudiante_id
WHERE i.convocatoria_id = 2
ORDER BY i.empresa_id, posicion;

-- [F08] fn_empresas_con_vacantes - paso 1 - CON CAPTURA
SELECT * FROM fn_empresas_con_vacantes(2);

-- [F09] fn_periodo_activo - paso 1 - CON CAPTURA
SELECT fn_periodo_activo() AS periodo_id,
       (SELECT nombre FROM periodo WHERE id = fn_periodo_activo()) AS periodo;

-- [F10] fn_promedio_evaluacion - paso 1 - CON CAPTURA
SELECT a.id AS asignacion, u.apellidos,
       (SELECT count(*) FROM evaluacion e WHERE e.asignacion_id = a.id) AS evaluaciones,
       fn_promedio_evaluacion(a.id) AS promedio
FROM asignacion a
JOIN inscripcion i ON i.id = a.inscripcion_id
JOIN usuario u ON u.id = i.estudiante_id
ORDER BY a.id;

-- [T01] trg_usuario_validar_cedula - paso 1 - CON CAPTURA
SELECT fn_probar($q$
    INSERT INTO usuario (cedula, nombres, apellidos, correo, password_hash, rol, carrera_id, ciudad, sector)
    VALUES ('1234567890', 'Prueba', 'Invalida', 'invalida@correo.example', 'x', 'estudiante',
            (SELECT id FROM carrera WHERE nombre = 'Ingeniería de Software'), 'Quevedo', 'Centro')
$q$) AS resultado,
       (SELECT count(*) FROM usuario WHERE cedula = '1234567890') AS filas_insertadas;

-- [T02] trg_usuario_normalizar - paso 1 - CON CAPTURA
INSERT INTO usuario (cedula, nombres, apellidos, correo, password_hash, rol, carrera_id, ciudad, sector)
VALUES ('1211234560', '  jUAN   carlos ', 'mendoza   LOOR', '  JCarlos@Correo.EXAMPLE ', 'x', 'estudiante',
        (SELECT id FROM carrera WHERE nombre = 'Ingeniería de Software'), 'Quevedo', 'Centro')
RETURNING cedula, nombres, apellidos, correo;

-- [T03] trg_inscripcion_validar - paso 1 - CON CAPTURA
SELECT caso, fn_probar(sentencia) AS resultado
FROM (VALUES
 ('1 Convocatoria cerrada', $q$INSERT INTO inscripcion (convocatoria_id, estudiante_id, empresa_id)
      VALUES (1, (SELECT id FROM usuario WHERE cedula = '1211234560'), 1)$q$),
 ('2 Carrera que no participa', $q$INSERT INTO inscripcion (convocatoria_id, estudiante_id, empresa_id)
      VALUES (3, (SELECT id FROM usuario WHERE cedula = '1210123459'), 1)$q$),
 ('3 Empresa sin convenio vigente', $q$INSERT INTO inscripcion (convocatoria_id, estudiante_id, empresa_id)
      VALUES (2, (SELECT id FROM usuario WHERE cedula = '1211234560'), 4)$q$),
 ('4 Empresa sin vacantes en la convocatoria', $q$INSERT INTO inscripcion (convocatoria_id, estudiante_id, empresa_id)
      VALUES (3, (SELECT id FROM usuario WHERE cedula = '1211234560'), 2)$q$)
) AS t(caso, sentencia);

-- [T03] trg_inscripcion_validar - paso 2 - CON CAPTURA
INSERT INTO inscripcion (convocatoria_id, estudiante_id, empresa_id)
VALUES (2, (SELECT id FROM usuario WHERE cedula = '1211234560'), 1)
RETURNING id, convocatoria_id, estudiante_id, empresa_id, fecha_hora::timestamp(0) AS fecha_hora;

-- [T04] trg_asignacion_hay_vacante - paso 1 - CON CAPTURA
SELECT fn_vacantes_disponibles(2, 3) AS disponibles_estudio_habitar,
       fn_probar($q$INSERT INTO asignacion (inscripcion_id, empresa_id, tipo, asignado_por)
                   VALUES (9, 3, 'asignacion', (SELECT id FROM usuario WHERE cedula = '1200000022'))$q$) AS resultado,
       (SELECT count(*) FROM asignacion WHERE inscripcion_id = 9) AS asignaciones_de_la_inscripcion_9;

-- [T05] trg_asignacion_requiere_cumple - paso 1 - CON CAPTURA
SELECT caso, fn_probar(sentencia) AS resultado
FROM (VALUES
 ('1 Estudiante que no cumple el mínimo', $q$INSERT INTO asignacion (inscripcion_id, empresa_id, tipo, asignado_por)
      VALUES (3, 1, 'asignacion', (SELECT id FROM usuario WHERE cedula = '1200000022'))$q$),
 ('2 Inscripción sin verificación', $q$INSERT INTO asignacion (inscripcion_id, empresa_id, tipo, asignado_por)
      VALUES ((SELECT id FROM inscripcion WHERE estudiante_id = (SELECT id FROM usuario WHERE cedula = '1211234560') AND convocatoria_id = 2), 1, 'asignacion', (SELECT id FROM usuario WHERE cedula = '1200000022'))$q$)
) AS t(caso, sentencia);

-- [T06] trg_verificacion_calcular - paso 1 - CON CAPTURA
INSERT INTO verificacion (inscripcion_id, asignaturas_aprobadas, verificado_por, observaciones)
VALUES ((SELECT id FROM inscripcion WHERE estudiante_id = (SELECT id FROM usuario WHERE cedula = '1211234560') AND convocatoria_id = 2), 33, (SELECT id FROM usuario WHERE cedula = '1200000022'), 'Récord revisado'),
       (3, 24, (SELECT id FROM usuario WHERE cedula = '1200000022'), 'Nueva revisión del récord')
RETURNING id, inscripcion_id, asignaturas_aprobadas, minimo_requerido, cumple;

-- [T07] trg_asignacion_reubicar - paso 1 - SIN CAPTURA
INSERT INTO asignacion (inscripcion_id, empresa_id, tipo, motivo, asignado_por)
VALUES (7, 5, 'reubicacion', 'Cambio solicitado por cercanía al domicilio', (SELECT id FROM usuario WHERE cedula = '1200000022'));

-- [T07] trg_asignacion_reubicar - paso 2 - CON CAPTURA
SELECT id, inscripcion_id, empresa_id, tipo, vigente, motivo
FROM asignacion
WHERE inscripcion_id = 7
ORDER BY id;

-- [T08] trg_evaluacion_validar - paso 1 - CON CAPTURA
SELECT caso, fn_probar(sentencia) AS resultado
FROM (VALUES
 ('1 Asignación que ya no está vigente', $q$INSERT INTO evaluacion (asignacion_id, valoracion, fecha, registrada_por)
      VALUES ((SELECT id FROM asignacion WHERE inscripcion_id = 7 AND NOT vigente), 'bueno', current_date, (SELECT id FROM usuario WHERE cedula = '1200000022'))$q$),
 ('2 Fecha futura', $q$INSERT INTO evaluacion (asignacion_id, valoracion, fecha, registrada_por)
      VALUES ((SELECT id FROM asignacion WHERE inscripcion_id = 1 AND vigente), 'bueno', current_date + 5, (SELECT id FROM usuario WHERE cedula = '1200000022'))$q$)
) AS t(caso, sentencia);

-- [T08] trg_evaluacion_validar - paso 2 - CON CAPTURA
INSERT INTO evaluacion (asignacion_id, valoracion, fecha, observaciones, registrada_por)
VALUES ((SELECT id FROM asignacion WHERE inscripcion_id = 2 AND vigente), 'bueno', current_date,
        'Mejoró la puntualidad', (SELECT id FROM usuario WHERE cedula = '1200000022'))
RETURNING id, asignacion_id, valoracion, fecha, observaciones;

-- [T09] trg_asignacion_bitacora - paso 1 - SIN CAPTURA
INSERT INTO asignacion (inscripcion_id, empresa_id, tipo, asignado_por)
VALUES (4, 2, 'asignacion', (SELECT id FROM usuario WHERE cedula = '1200000022'));

-- [T09] trg_asignacion_bitacora - paso 2 - CON CAPTURA
SELECT id, accion, entidad, entidad_id, detalle
FROM bitacora
ORDER BY id DESC
LIMIT 4;

-- [T10] trg_solicitud_resolver - paso 1 - SIN CAPTURA
UPDATE solicitud_correccion SET estado = 'aprobada',  resuelta_por = (SELECT id FROM usuario WHERE cedula = '1200000022') WHERE id = 1;
UPDATE solicitud_correccion SET estado = 'rechazada', resuelta_por = (SELECT id FROM usuario WHERE cedula = '1200000022') WHERE id = 3;

-- [T10] trg_solicitud_resolver - paso 2 - CON CAPTURA
SELECT fn_probar($q$UPDATE solicitud_correccion
                      SET estado = 'aprobada',
                          resuelta_por = (SELECT id FROM usuario WHERE cedula = '1201234562')
                    WHERE id = 4$q$) AS resultado;

-- [T10] trg_solicitud_resolver - paso 3 - CON CAPTURA
SELECT s.id, s.campo, s.estado, s.resuelta_en IS NOT NULL AS con_fecha_resolucion,
       s.valor_anterior, s.valor_nuevo, u.nombres, u.apellidos
FROM solicitud_correccion s
JOIN usuario u ON u.id = s.estudiante_id
ORDER BY s.id;

-- [C01] cur_sugerir_asignaciones - paso 1 - CON CAPTURA
SELECT 'Soluciones Digitales' AS empresa, * FROM cur_sugerir_asignaciones(2, 2)
UNION ALL
SELECT 'Estudio Habitar', * FROM cur_sugerir_asignaciones(2, 3);

-- [C02] cur_inscritos_sin_verificar - paso 1 - CON CAPTURA
SELECT * FROM cur_inscritos_sin_verificar(2);

-- [C03] cur_proponer_reubicacion - paso 1 - CON CAPTURA
SELECT * FROM cur_proponer_reubicacion(2);

-- [C04] cur_convenios_por_vencer - paso 1 - CON CAPTURA
SELECT * FROM cur_convenios_por_vencer(30);

-- [C05] cur_resumen_periodo - paso 1 - CON CAPTURA
SELECT * FROM cur_resumen_periodo(2);

-- [C06] cur_recordatorio_inscripcion - paso 1 - CON CAPTURA
SELECT * FROM cur_recordatorio_inscripcion(3);

-- [C07] cur_ranking_empresas_evaluacion - paso 1 - CON CAPTURA
SELECT * FROM cur_ranking_empresas_evaluacion();

-- [C08] cur_revisar_solicitudes - paso 1 - CON CAPTURA
SELECT * FROM cur_revisar_solicitudes();

-- [C09] cur_empresas_de_ciudad - paso 1 - CON CAPTURA
SELECT 'Quevedo' AS ciudad, * FROM cur_empresas_de_ciudad('Quevedo')
UNION ALL
SELECT 'Guayaquil', * FROM cur_empresas_de_ciudad('Guayaquil');

-- [C10] cur_depurar_sesiones - paso 1 - CON CAPTURA
SELECT count(*) AS total_sesiones, count(*) FILTER (WHERE expira_en < now()) AS vencidas FROM sesion;

-- [C10] cur_depurar_sesiones - paso 2 - CON CAPTURA
SELECT cur_depurar_sesiones() AS sesiones_eliminadas;

-- [C10] cur_depurar_sesiones - paso 3 - CON CAPTURA
SELECT count(*) AS total_sesiones, count(*) FILTER (WHERE expira_en < now()) AS vencidas FROM sesion;

-- [V01] v_carrera_facultad - paso 1 - CON CAPTURA
SELECT * FROM v_carrera_facultad ORDER BY facultad, carrera;

-- [V02] v_vacantes_disponibles - paso 1 - CON CAPTURA
SELECT convocatoria_id, empresa, vacantes_totales, ocupadas, disponibles, convenio_vigente
FROM v_vacantes_disponibles
WHERE convocatoria_id = 2
ORDER BY empresa;

-- [V03] v_inscripciones_ordenadas - paso 1 - CON CAPTURA
SELECT inscripcion_id, empresa, posicion, estudiante, carrera
FROM v_inscripciones_ordenadas
WHERE convocatoria_id = 2
ORDER BY empresa, posicion;

-- [V04] v_empresas_convenio - paso 1 - CON CAPTURA
SELECT empresa_id, empresa, ciudad, convenio_hasta, vigente, dias_restantes
FROM v_empresas_convenio
ORDER BY empresa_id;

-- [V05] v_estado_estudiante - paso 1 - CON CAPTURA
SELECT inscripcion_id, estudiante, empresa_elegida, asignaturas_aprobadas, cumple,
       empresa_asignada, estado
FROM v_estado_estudiante
WHERE convocatoria_id = 2
ORDER BY inscripcion_id;

-- [V06] v_asignaciones_vigentes - paso 1 - CON CAPTURA
SELECT asignacion_id, estudiante, carrera, empresa, tipo, motivo, registrado_por
FROM v_asignaciones_vigentes
ORDER BY asignacion_id;

-- [V07] v_pendientes_reubicar - paso 1 - CON CAPTURA
SELECT inscripcion_id, estudiante, ciudad, sector, empresa_elegida
FROM v_pendientes_reubicar
ORDER BY fecha_hora;

-- [V08] v_evaluaciones_detalle - paso 1 - CON CAPTURA
SELECT evaluacion_id, periodo, estudiante, empresa, valoracion, puntaje, fecha
FROM v_evaluaciones_detalle
ORDER BY evaluacion_id;

-- [V09] v_resumen_convocatoria - paso 1 - CON CAPTURA
SELECT * FROM v_resumen_convocatoria ORDER BY convocatoria_id;

-- [V10] v_bitacora_detalle - paso 1 - CON CAPTURA
SELECT bitacora_id, usuario, rol, accion, entidad, entidad_id, detalle
FROM v_bitacora_detalle
ORDER BY bitacora_id DESC
LIMIT 8;

-- [P01] sp_registrar_estudiante - paso 1 - SIN CAPTURA
CALL sp_registrar_estudiante('1212345670', 'ana lucía', 'párraga cobo', 'Ana.Parraga@Correo.example',
                             'hash-de-prueba-no-valido', pb_carrera_id('Ingeniería de Software'),
                             'Quevedo', 'Centro', NULL);

-- [P01] sp_registrar_estudiante - paso 2 - CON CAPTURA
SELECT id, cedula, nombres, apellidos, correo, rol FROM usuario WHERE cedula = '1212345670';

-- [P02] sp_registrar_empresa_con_convenio - paso 1 - SIN CAPTURA
CALL sp_registrar_empresa_con_convenio('Agroindustrial Delta S.A.', '1790777888001', 'Quevedo',
                                       'Agroindustria', 'Pedro Salazar',
                                       current_date, current_date + 365, NULL);

-- [P02] sp_registrar_empresa_con_convenio - paso 2 - CON CAPTURA
SELECT e.id, e.nombre, e.ciudad, c.fecha_inicio, c.fecha_fin, fn_convenio_vigente(e.id) AS vigente
FROM empresa e
JOIN convenio c ON c.empresa_id = e.id
WHERE e.ruc = '1790777888001';

-- [P03] sp_crear_convocatoria - paso 1 - CON CAPTURA
SELECT caso, fn_probar(sentencia) AS resultado
FROM (VALUES
 ('1 Convocatoria dentro del período', $q$CALL sp_crear_convocatoria(
      pb_periodo_id('2026-2'), 'Fase 5 - Reposición', '2027-04-26 08:00-05', '2027-04-29 18:00-05',
      ARRAY[pb_carrera_id('Ingeniería de Software'), pb_carrera_id('Arquitectura')], NULL)$q$),
 ('2 Convocatoria fuera del período', $q$CALL sp_crear_convocatoria(
      pb_periodo_id('2026-2'), 'Fase 6 - Fuera de período', '2027-06-01 08:00-05', '2027-06-10 18:00-05',
      ARRAY[pb_carrera_id('Ingeniería de Software'), pb_carrera_id('Arquitectura')], NULL)$q$)
) AS t(caso, sentencia);

-- [P03] sp_crear_convocatoria - paso 2 - CON CAPTURA
SELECT c.id, c.nombre, fn_estado_convocatoria(c.apertura, c.cierre) AS estado,
       count(cc.carrera_id) AS carreras_participantes
FROM convocatoria c
LEFT JOIN convocatoria_carrera cc ON cc.convocatoria_id = c.id
WHERE c.nombre LIKE 'Fase 5%' OR c.nombre LIKE 'Fase 6%'
GROUP BY c.id, c.nombre, c.apertura, c.cierre;

-- [P04] sp_registrar_vacante - paso 1 - CON CAPTURA
SELECT caso, fn_probar(sentencia) AS resultado
FROM (VALUES
 ('1 Actualizar Soluciones Digitales a 6 vacantes', $q$CALL sp_registrar_vacante(2, 2, 6)$q$),
 ('2 Registrar 2 vacantes a la empresa nueva', $q$CALL sp_registrar_vacante(2, pb_empresa_id('1790777888001'), 2)$q$),
 ('3 Bajar a 2 vacantes con 3 ocupadas', $q$CALL sp_registrar_vacante(2, 2, 2)$q$)
) AS t(caso, sentencia);

-- [P04] sp_registrar_vacante - paso 2 - CON CAPTURA
SELECT empresa, vacantes_totales, ocupadas, disponibles
FROM v_vacantes_disponibles
WHERE convocatoria_id = 2
ORDER BY empresa;

-- [P05] sp_inscribir_estudiante - paso 1 - SIN CAPTURA
CALL sp_inscribir_estudiante(pb_usuario_id('1212345670'), 2, pb_empresa_id('1790777888001'), NULL);

-- [P05] sp_inscribir_estudiante - paso 2 - CON CAPTURA
SELECT inscripcion_id, empresa, posicion, estudiante, carrera
FROM v_inscripciones_ordenadas
WHERE inscripcion_id = pb_inscripcion_id('1212345670', 2);

-- [P06] sp_verificar_inscripcion - paso 1 - SIN CAPTURA
CALL sp_verificar_inscripcion(pb_inscripcion_id('1212345670', 2), 36, pb_usuario_id('1200000022'),
                             'Récord revisado en el PDF');

-- [P06] sp_verificar_inscripcion - paso 2 - CON CAPTURA
SELECT inscripcion_id, estudiante, asignaturas_aprobadas, cumple, estado
FROM v_estado_estudiante
WHERE inscripcion_id = pb_inscripcion_id('1212345670', 2);

-- [P07] sp_asignar_estudiante - paso 1 - SIN CAPTURA
CALL sp_asignar_estudiante(pb_inscripcion_id('1212345670', 2), pb_empresa_id('1790777888001'),
                            pb_usuario_id('1200000022'));

-- [P07] sp_asignar_estudiante - paso 2 - CON CAPTURA
SELECT a.asignacion_id, a.estudiante, a.empresa, a.tipo,
       (SELECT v.disponibles FROM v_vacantes_disponibles v
         WHERE v.convocatoria_id = 2 AND v.empresa_id = pb_empresa_id('1790777888001')) AS vacantes_disponibles_empresa
FROM v_asignaciones_vigentes a
WHERE a.estudiante LIKE 'Párraga%';

-- [P08] sp_reubicar_estudiante - paso 1 - CON CAPTURA
SELECT caso, fn_probar(sentencia) AS resultado
FROM (VALUES
 ('1 Reubicación sin motivo', $q$CALL sp_reubicar_estudiante(
      pb_inscripcion_id('1212345670', 2), 5, '', pb_usuario_id('1200000022'))$q$),
 ('2 Reubicación con motivo', $q$CALL sp_reubicar_estudiante(
      pb_inscripcion_id('1212345670', 2), 5, 'Ajuste por cercanía al domicilio', pb_usuario_id('1200000022'))$q$)
) AS t(caso, sentencia);

-- [P08] sp_reubicar_estudiante - paso 2 - CON CAPTURA
SELECT id, empresa_id, tipo, vigente, motivo
FROM asignacion
WHERE inscripcion_id = pb_inscripcion_id('1212345670', 2)
ORDER BY id;

-- [P09] sp_registrar_evaluacion - paso 1 - SIN CAPTURA
CALL sp_registrar_evaluacion(pb_asignacion_vigente_id(pb_inscripcion_id('1212345670', 2)),
                             'bueno', current_date, 'Buen desempeño inicial', pb_usuario_id('1200000022'));

-- [P09] sp_registrar_evaluacion - paso 2 - CON CAPTURA
SELECT evaluacion_id, periodo, estudiante, empresa, valoracion, puntaje
FROM v_evaluaciones_detalle
WHERE estudiante LIKE 'Párraga%';

-- [P10] sp_activar_periodo - paso 1 - SIN CAPTURA
INSERT INTO periodo (nombre, fecha_inicio, fecha_fin) VALUES ('2027-1', '2027-05-01', '2027-10-31');

-- [P10] sp_activar_periodo - paso 2 - CON CAPTURA
SELECT caso, fn_probar(sentencia) AS resultado
FROM (VALUES
 ('1 Reactivar el período cerrado 2026-1', $q$CALL sp_activar_periodo(pb_periodo_id('2026-1'))$q$),
 ('2 Activar el período 2027-1', $q$CALL sp_activar_periodo(pb_periodo_id('2027-1'))$q$)
) AS t(caso, sentencia);

-- [P10] sp_activar_periodo - paso 3 - CON CAPTURA
SELECT id, nombre, fecha_inicio, fecha_fin, estado FROM periodo ORDER BY id;

