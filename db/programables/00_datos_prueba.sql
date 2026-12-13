-- =====================================================================
-- 00_datos_prueba.sql
-- Registros de prueba para comprobar los elementos programables.
-- Se ejecuta DESPUÉS de db/01_schema.sql y db/02_datos_demo.sql y ANTES de
-- crear los elementos programables (01 a 05).
-- Las contraseñas de estos usuarios son marcadores (no permiten iniciar sesión).
-- Las pruebas del archivo 06_pruebas.sql suponen la base recién inicializada.
-- =====================================================================

-- Personal (si ya existen por npm run db:seed-usuarios, se conservan)
INSERT INTO usuario (cedula, nombres, apellidos, correo, password_hash, rol)
VALUES ('1200000014', 'Administrador', 'Sistema',  'admin@practicas.example',        'hash-de-prueba-no-valido', 'administrador'),
       ('1200000022', 'Coordinador',   'Prácticas', 'coordinacion@practicas.example', 'hash-de-prueba-no-valido', 'coordinador')
ON CONFLICT DO NOTHING;

-- Estudiantes (cédulas con dígito verificador válido)
INSERT INTO usuario (cedula, nombres, apellidos, correo, password_hash, rol, carrera_id, ciudad, sector)
SELECT e.cedula, e.nombres, e.apellidos, e.correo, 'hash-de-prueba-no-valido', 'estudiante',
       (SELECT id FROM carrera WHERE nombre = e.carrera), e.ciudad, e.sector
FROM (VALUES
    ('1201234562', 'Andrea Sofía',       'Mora Vera',       'andrea.mora@correo.example',     'Ingeniería de Software', 'Quevedo',   'Centro'),
    ('1202345672', 'Luis Mateo',         'Cedeño Rivas',    'luis.cedeno@correo.example',     'Ingeniería de Software', 'Quevedo',   'La Primavera'),
    ('1203456783', 'Camila Estefanía',   'Torres Loor',     'camila.torres@correo.example',   'Ingeniería de Software', 'Quevedo',   'Centro'),
    ('1204567893', 'Josué David',        'Pazmiño Haro',    'josue.pazmino@correo.example',   'Ingeniería de Software', 'Quevedo',   'San Camilo'),
    ('1205678905', 'Valeria Nicole',     'Zambrano Lema',   'valeria.zambrano@correo.example','Ingeniería de Software', 'Quevedo',   'Centro'),
    ('1206789016', 'Kevin Andrés',       'Intriago Solís',  'kevin.intriago@correo.example',  'Ingeniería de Software', 'Quevedo',   'La Esperanza'),
    ('1207890128', 'Daniela Alejandra',  'Mendoza Párraga', 'daniela.mendoza@correo.example', 'Arquitectura',           'Guayaquil', 'Urdesa'),
    ('1208901239', 'Marcelo Javier',     'Ortiz Baque',     'marcelo.ortiz@correo.example',   'Arquitectura',           'Guayaquil', 'Kennedy'),
    ('1209012341', 'Paula Gabriela',     'Villacís Neira',  'paula.villacis@correo.example',  'Ingeniería de Software', 'Quevedo',   'Centro'),
    ('1210123459', 'Diego Fernando',     'Alcívar Rendón',  'diego.alcivar@correo.example',   'Arquitectura',           'Guayaquil', 'Alborada')
) AS e(cedula, nombres, apellidos, correo, carrera, ciudad, sector);

-- Empresas adicionales (las tres primeras vienen de 02_datos_demo.sql)
INSERT INTO empresa (nombre, ruc, ciudad, sector, telefono, correo_contacto, responsable_laboral) VALUES
    ('AgroTech Los Ríos S.A.',       '1790055555001', 'Quevedo',   'Agroindustria', '052752222', 'rrhh@agrotech.example',  'Elena Cruz'),
    ('Constructora del Litoral S.A.','0991122334001', 'Guayaquil', 'Construcción',  '042301111', 'talento@litoral.example','Jorge Plaza');

-- Convenios (fechas relativas al día de ejecución)
INSERT INTO convenio (empresa_id, fecha_inicio, fecha_fin)
SELECT e.id, current_date + c.ini, current_date + c.fin
FROM (VALUES
    ('1790012345001', -300,  365),   -- Constructora Andina: vigente
    ('1790098765001', -700, -400),   -- Soluciones Digitales: convenio anterior vencido
    ('1790098765001', -200,  200),   -- Soluciones Digitales: convenio actual vigente
    ('0991234567001', -340,   20),   -- Estudio Habitar: vence en 20 días
    ('1790055555001', -400,  -40),   -- AgroTech: vencido
    ('0991122334001', -100,  265)    -- Constructora del Litoral: vigente
) AS c(ruc, ini, fin)
JOIN empresa e ON e.ruc = c.ruc;

-- Convocatorias del período 2026-2 (activo)
INSERT INTO convocatoria (periodo_id, nombre, descripcion, apertura, cierre)
SELECT p.id, c.nombre, c.descripcion, c.apertura::timestamptz, c.cierre::timestamptz
FROM periodo p,
     (VALUES
        ('Fase 1 - Ejecutada',               'Primera apertura del período',        '2026-11-02 08:00-05', '2026-11-27 18:00-05'),
        ('Fase 2 - Inscripciones abiertas',  'Apertura para todas las carreras',    '2026-12-01 08:00-05', '2027-03-31 18:00-05'),
        ('Fase 3 - Ingeniería de Software',  'Apertura solo para Software',         '2026-12-01 08:00-05', '2027-03-31 18:00-05'),
        ('Fase 4 - Cierre de período',       'Apertura final del período',          '2027-04-01 08:00-05', '2027-04-25 18:00-05')
     ) AS c(nombre, descripcion, apertura, cierre)
WHERE p.nombre = '2026-2';

INSERT INTO convocatoria_carrera (convocatoria_id, carrera_id)
SELECT c.id, ca.id
FROM convocatoria c
JOIN carrera ca ON (c.nombre LIKE 'Fase 3%' AND ca.nombre = 'Ingeniería de Software')
                OR (c.nombre NOT LIKE 'Fase 3%');

-- Vacantes (convocatoria, empresa, cantidad)
INSERT INTO vacante (convocatoria_id, empresa_id, cantidad)
SELECT c.id, e.id, v.cantidad
FROM (VALUES
    ('Fase 1%', '1790012345001', 1), ('Fase 1%', '1790098765001', 1),
    ('Fase 2%', '1790012345001', 3), ('Fase 2%', '1790098765001', 4),
    ('Fase 2%', '0991234567001', 1), ('Fase 2%', '0991122334001', 2),
    ('Fase 3%', '1790012345001', 2), ('Fase 4%', '1790012345001', 1)
) AS v(conv, ruc, cantidad)
JOIN convocatoria c ON c.nombre LIKE v.conv
JOIN empresa e ON e.ruc = v.ruc;

-- Inscripciones en la convocatoria "Fase 2" (fechas relativas al día de ejecución)
INSERT INTO inscripcion (convocatoria_id, estudiante_id, empresa_id, fecha_hora)
SELECT (SELECT id FROM convocatoria WHERE nombre LIKE 'Fase 2%'),
       (SELECT id FROM usuario WHERE cedula = i.cedula),
       (SELECT id FROM empresa WHERE ruc = i.ruc),
       now() - i.antes
FROM (VALUES
    ('1201234562', '1790098765001', interval '9 days 5 hours'),
    ('1202345672', '1790098765001', interval '9 days 4 hours 55 minutes'),
    ('1203456783', '1790098765001', interval '9 days 4 hours 50 minutes'),
    ('1204567893', '1790098765001', interval '9 days 4 hours 45 minutes'),
    ('1207890128', '0991234567001', interval '8 days 3 hours'),
    ('1208901239', '0991234567001', interval '8 days 2 hours 55 minutes'),
    ('1205678905', '1790012345001', interval '7 days'),
    ('1206789016', '1790012345001', interval '6 days 6 hours'),
    ('1209012341', '1790012345001', interval '3 days'),
    ('1210123459', '0991234567001', interval '5 days')
) AS i(cedula, ruc, antes);

-- Verificaciones académicas (la inscripción de Kevin Intriago y la de Paula Villacís quedan sin verificar)
INSERT INTO verificacion (inscripcion_id, asignaturas_aprobadas, minimo_requerido, cumple, observaciones, verificado_por, verificado_en)
SELECT v.insc, v.aprobadas, v.minimo, v.aprobadas >= v.minimo, v.obs,
       (SELECT id FROM usuario WHERE cedula = '1200000022'), now() - interval '2 days'
FROM (VALUES
    (1, 34, 30, 'Récord revisado'), (2, 32, 30, 'Récord revisado'), (3, 28, 30, 'Faltan asignaturas'),
    (4, 31, 30, 'Récord revisado'), (5, 36, 35, 'Récord revisado'), (6, 33, 35, 'Faltan asignaturas'),
    (7, 30, 30, 'Cumple justo el mínimo'), (10, 38, 35, 'Récord revisado')
) AS v(insc, aprobadas, minimo, obs);

-- Asignaciones iniciales
INSERT INTO asignacion (inscripcion_id, empresa_id, tipo, asignado_por)
SELECT a.insc, (SELECT id FROM empresa WHERE ruc = a.ruc), 'asignacion',
       (SELECT id FROM usuario WHERE cedula = '1200000022')
FROM (VALUES (1, '1790098765001'), (2, '1790098765001'), (5, '0991234567001'), (7, '1790012345001')) AS a(insc, ruc);

-- Evaluaciones del jefe laboral
INSERT INTO evaluacion (asignacion_id, valoracion, fecha, observaciones, registrada_por)
SELECT a.id, e.valoracion, current_date - e.dias, e.obs, (SELECT id FROM usuario WHERE cedula = '1200000022')
FROM (VALUES (1, 'muy bueno', 10, 'Excelente inicio'), (1, 'bueno', 3, 'Mantiene buen ritmo'),
             (2, 'regular', 5, 'Debe mejorar la puntualidad'), (5, 'muy bueno', 4, 'Desempeño sobresaliente')
     ) AS e(insc, valoracion, dias, obs)
JOIN asignacion a ON a.inscripcion_id = e.insc;

-- Solicitudes de corrección de datos
INSERT INTO solicitud_correccion (estudiante_id, campo, valor_anterior, valor_nuevo, creada_en)
SELECT (SELECT id FROM usuario WHERE cedula = s.cedula), s.campo, s.anterior, s.nuevo, now() - s.antes
FROM (VALUES
    ('1203456783', 'apellidos', 'Torres Loor',  'Torres López',   interval '4 days'),
    ('1208901239', 'cedula',    '1208901239',   '1201234562',     interval '3 days'),
    ('1206789016', 'nombres',   'Kevin Andrés', 'Kevin André',    interval '2 days'),
    ('1210123459', 'nombres',   'Diego Fernando', 'Diego Fernando José', interval '1 day')
) AS s(cedula, campo, anterior, nuevo, antes);

-- Récords académicos (contenido mínimo de prueba)
INSERT INTO record_academico (estudiante_id, periodo_id, nombre_archivo, contenido, tamano_bytes)
SELECT (SELECT id FROM usuario WHERE cedula = r.cedula), (SELECT id FROM periodo WHERE nombre = '2026-2'),
       r.archivo, '\x255044462d312e34'::bytea, 8
FROM (VALUES ('1201234562', 'record_mora.pdf'), ('1202345672', 'record_cedeno.pdf')) AS r(cedula, archivo);

-- Sesiones: tres vencidas y una vigente
INSERT INTO sesion (token, usuario_id, creada_en, expira_en)
SELECT md5(s.n) || md5(s.n || 'x'), (SELECT id FROM usuario WHERE cedula = '1200000022'),
       now() - interval '3 days', now() + s.vence
FROM (VALUES ('sesion-1', interval '-2 days'), ('sesion-2', interval '-1 day'),
             ('sesion-3', interval '-3 hours'), ('sesion-4', interval '1 day')) AS s(n, vence);

-- Bitácora inicial
INSERT INTO bitacora (usuario_id, accion, entidad, entidad_id, detalle)
SELECT (SELECT id FROM usuario WHERE cedula = '1200000022'), b.accion, b.entidad, b.eid, b.detalle
FROM (VALUES ('CREAR', 'convocatoria', 2, 'Convocatoria Fase 2 creada'),
             ('CREAR', 'vacante',      1, 'Vacantes registradas para la Fase 2')) AS b(accion, entidad, eid, detalle);
