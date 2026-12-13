-- =====================================================================
-- 05_procedimientos.sql
-- 10 procedimientos almacenados
-- Plataforma de asignación y evaluación de prácticas preprofesionales
-- Se ejecuta en PostgreSQL (editor SQL de Supabase) después de 00_datos_prueba.sql.
-- Orden de ejecución: 01, 02, 03, 04, 05 y luego 06_pruebas.sql.
-- =====================================================================

-- ---------------------------------------------------------------------
-- P01 | Procedimiento almacenado: sp_registrar_estudiante
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_registrar_estudiante(
    p_cedula TEXT, p_nombres TEXT, p_apellidos TEXT, p_correo TEXT, p_password_hash TEXT,
    p_carrera_id INTEGER, p_ciudad TEXT, p_sector TEXT,
    INOUT p_usuario_id INTEGER DEFAULT NULL)
LANGUAGE plpgsql AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM carrera WHERE id = p_carrera_id) THEN
        RAISE EXCEPTION 'La carrera % no existe.', p_carrera_id;
    END IF;

    INSERT INTO usuario (cedula, nombres, apellidos, correo, password_hash, rol, carrera_id, ciudad, sector)
    VALUES (p_cedula, p_nombres, p_apellidos, p_correo, p_password_hash, 'estudiante',
            p_carrera_id, p_ciudad, p_sector)
    RETURNING id INTO p_usuario_id;

    INSERT INTO bitacora (usuario_id, accion, entidad, entidad_id, detalle)
    VALUES (p_usuario_id, 'REGISTRO', 'usuario', p_usuario_id, 'Registro de estudiante');
END;
$$;

-- ---------------------------------------------------------------------
-- P02 | Procedimiento almacenado: sp_registrar_empresa_con_convenio
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_registrar_empresa_con_convenio(
    p_nombre TEXT, p_ruc TEXT, p_ciudad TEXT, p_sector TEXT, p_responsable TEXT,
    p_inicio DATE, p_fin DATE,
    INOUT p_empresa_id INTEGER DEFAULT NULL)
LANGUAGE plpgsql AS $$
BEGIN
    IF p_fin < p_inicio THEN
        RAISE EXCEPTION 'La fecha de fin del convenio no puede ser anterior a la de inicio.';
    END IF;

    INSERT INTO empresa (nombre, ruc, ciudad, sector, responsable_laboral)
    VALUES (p_nombre, p_ruc, p_ciudad, p_sector, p_responsable)
    RETURNING id INTO p_empresa_id;

    INSERT INTO convenio (empresa_id, fecha_inicio, fecha_fin)
    VALUES (p_empresa_id, p_inicio, p_fin);

    INSERT INTO bitacora (usuario_id, accion, entidad, entidad_id, detalle)
    VALUES (NULL, 'CREAR', 'empresa', p_empresa_id, 'Empresa registrada con convenio ' || p_inicio || ' a ' || p_fin);
END;
$$;

-- ---------------------------------------------------------------------
-- P03 | Procedimiento almacenado: sp_crear_convocatoria
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_crear_convocatoria(
    p_periodo_id INTEGER, p_nombre TEXT, p_apertura TIMESTAMPTZ, p_cierre TIMESTAMPTZ,
    p_carreras INTEGER[],
    INOUT p_convocatoria_id INTEGER DEFAULT NULL)
LANGUAGE plpgsql AS $$
BEGIN
    IF p_carreras IS NULL OR cardinality(p_carreras) = 0 THEN
        RAISE EXCEPTION 'Seleccione al menos una carrera que pueda participar.';
    END IF;

    INSERT INTO convocatoria (periodo_id, nombre, apertura, cierre)
    VALUES (p_periodo_id, p_nombre, p_apertura, p_cierre)
    RETURNING id INTO p_convocatoria_id;

    INSERT INTO convocatoria_carrera (convocatoria_id, carrera_id)
    SELECT p_convocatoria_id, unnest(p_carreras);

    INSERT INTO bitacora (usuario_id, accion, entidad, entidad_id, detalle)
    VALUES (NULL, 'CREAR', 'convocatoria', p_convocatoria_id, 'Convocatoria ' || p_nombre);
END;
$$;

