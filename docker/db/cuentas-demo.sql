BEGIN;

CREATE TEMP TABLE cuentas_demo (
    cedula text PRIMARY KEY,
    login text NOT NULL,
    nombre text NOT NULL,
    rol text NOT NULL,
    carrera text
) ON COMMIT DROP;

INSERT INTO cuentas_demo VALUES
    ('DEMO000001', 'estudiante.demo',  'Estudiante uno',          'estudiante',  'DEMO-SOF'),
    ('DEMO000002', 'estudiante2.demo', 'Estudiante dos',          'estudiante',  'DEMO-SOF'),
    ('DEMO000041', 'coordinador.demo', 'Coordinador de Software', 'coordinador', 'DEMO-SOF'),
    ('DEMO000042', 'coordinador.tel',  'Coordinador de Telemática','coordinador', 'DEMO-TEL'),
    ('DEMO000043', 'coordinador.ti',   'Coordinador de TI',       'coordinador', 'DEMO-TI'),
    ('DEMO000044', 'coordinador.si',   'Coordinador de SI',       'coordinador', 'DEMO-SI'),
    ('DEMO000045', 'decano.demo',      'Decano',                  'decano',      NULL);

INSERT INTO sistema.usuarios (cedula, nombres, apellidos, correo_institucional, estado)
SELECT cedula, nombre, 'DEMO', login || '@example.test', true FROM cuentas_demo
ON CONFLICT (cedula) DO NOTHING;

INSERT INTO sistema.usuarios_roles (id_usuario, id_rol)
SELECT u.id_usuario, r.id_rol
FROM cuentas_demo c
JOIN sistema.usuarios u USING (cedula)
JOIN sistema.roles r ON r.nombre_rol = c.rol
ON CONFLICT DO NOTHING;

-- The existing login service compares the stored value directly. These are demo credentials.
INSERT INTO sistema.credenciales (id_usuario, nombre_usuario, hash_contrasena, estado)
SELECT u.id_usuario, c.login, 'SGTE-Demo-2026!', true
FROM cuentas_demo c JOIN sistema.usuarios u USING (cedula)
ON CONFLICT (id_usuario) DO NOTHING;

INSERT INTO sistema.configuraciones_usuario
    (id_usuario, notificar_sms, notificar_email, notificar_whatsapp, notificar_push, idioma, zona_horaria)
SELECT u.id_usuario, false, false, false, false, 'es', 'America/Guayaquil'
FROM cuentas_demo c JOIN sistema.usuarios u USING (cedula)
ON CONFLICT (id_usuario) DO NOTHING;

INSERT INTO academico.estudiantes
    (id_usuario, id_carrera, id_periodo, numero_matricula, estado_academico, es_externo)
SELECT u.id_usuario, ca.id_carrera, p.id_periodo, c.cedula, 'Activo', false
FROM cuentas_demo c
JOIN sistema.usuarios u USING (cedula)
JOIN academico.carreras ca ON ca.codigo_carrera = c.carrera
JOIN academico.periodos p ON p.codigo_periodo = 'DEMO-2026B'
WHERE c.rol = 'estudiante'
ON CONFLICT (id_usuario) DO NOTHING;

INSERT INTO academico.coordinadores (id_usuario, id_carrera, esta_activo)
SELECT u.id_usuario, ca.id_carrera, true
FROM cuentas_demo c
JOIN sistema.usuarios u USING (cedula)
JOIN academico.carreras ca ON ca.codigo_carrera = c.carrera
WHERE c.rol = 'coordinador'
ON CONFLICT (id_usuario) DO NOTHING;

INSERT INTO academico.decanos (id_usuario, id_facultad, esta_activo)
SELECT u.id_usuario, ca.id_facultad, true
FROM cuentas_demo c
JOIN sistema.usuarios u USING (cedula)
JOIN academico.carreras ca ON ca.codigo_carrera = 'DEMO-SOF'
WHERE c.rol = 'decano'
ON CONFLICT (id_usuario) DO NOTHING;

COMMIT;
