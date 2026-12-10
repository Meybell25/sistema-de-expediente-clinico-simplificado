-- =====================================================================
-- SALUD PRO · 006_datos_prueba.sql
-- Datos INVENTADOS solo para desarrollo y pruebas.
-- NO ejecutar en la base de la presentación final con datos reales.
-- Todas las contraseñas de prueba son:  Prueba123*
-- Las citas se crean a partir del lunes de la próxima semana,
-- así el script sirve sin importar el día en que se ejecute.
-- =====================================================================

-- ---------- usuarios ----------
INSERT INTO seguridad.usuario (id_rol, nombre_usuario, correo, contrasena_hash)
SELECT r.id_rol, u.usuario, u.correo, crypt('Prueba123*', gen_salt('bf', 11))
FROM (VALUES
    ('RECEPCION', 'recepcion1', 'recepcion1@saludpro.local'),
    ('DOCTOR',    'dr.mejia',   'carlos.mejia@saludpro.local'),
    ('DOCTOR',    'dra.portillo','ana.portillo@saludpro.local'),
    ('PACIENTE',  'jose.lopez', 'jose.lopez@correo.test'),
    ('PACIENTE',  'maria.cruz', 'maria.cruz@correo.test'),
    ('PACIENTE',  'sofia.cruz', 'sofia.cruz@correo.test'),
    ('PACIENTE',  'pedro.ayala','pedro.ayala@correo.test')
) AS u(rol, usuario, correo)
JOIN seguridad.rol r ON r.nombre = u.rol;

-- ---------- doctores ----------
INSERT INTO personas.doctor (id_usuario, id_especialidad, nombres, apellidos, numero_jvpm, telefono, duracion_cita_predeterminada, max_citas_dia)
SELECT u.id_usuario, e.id_especialidad, d.nombres, d.apellidos, d.jvpm, d.tel, 30, d.cupos
FROM (VALUES
    ('dr.mejia',    'Medicina general', 'Carlos Ernesto', 'Mejía Rivas',     'JVPM-10234', '7000-1111', 12),
    ('dra.portillo','Pediatría',        'Ana Lucía',      'Portillo Gómez',  'JVPM-20871', '7000-2222', 10)
) AS d(usuario, especialidad, nombres, apellidos, jvpm, tel, cupos)
JOIN seguridad.usuario u ON u.nombre_usuario = d.usuario
JOIN personas.especialidad e ON e.nombre = d.especialidad;

-- ---------- horarios: lunes a viernes 08:00-12:00 y 13:00-17:00 ----------
INSERT INTO agenda.horario_doctor (id_doctor, dia_semana, hora_inicio, hora_fin)
SELECT d.id_doctor, dia, b.ini, b.fin
FROM personas.doctor d
CROSS JOIN generate_series(1, 5) AS dia
CROSS JOIN (VALUES (TIME '08:00', TIME '12:00'), (TIME '13:00', TIME '17:00')) AS b(ini, fin);

-- ---------- pacientes ----------
-- José y María: adultos aprobados · Sofía: menor (hija de María) aprobada · Pedro: registro PENDIENTE
INSERT INTO personas.paciente (id_usuario, nombres, apellidos, dui, fecha_nacimiento, sexo, telefono, direccion, tipo_sangre, alergias,
                               contacto_emergencia_nombre, contacto_emergencia_telefono,
                               responsable_nombre, responsable_dui, responsable_parentesco,
                               estado_registro, aprobado_por, fecha_aprobacion)
SELECT u.id_usuario, p.nombres, p.apellidos, p.dui, p.nac::date, p.sexo, p.tel, 'Usulután, El Salvador', p.sangre, p.alergias,
       p.contacto, p.tel_contacto, p.resp_nombre, p.resp_dui, p.resp_par,
       p.estado,
       CASE WHEN p.estado = 'APROBADO' THEN rec.id_usuario END,
       CASE WHEN p.estado = 'APROBADO' THEN now() END
FROM (VALUES
    ('jose.lopez', 'José Antonio', 'López Hernández', '01234567-8', '1990-04-12', 'M', '7100-0001', 'O+', NULL,
     'Rosa López', '7100-0009', NULL, NULL, NULL, 'APROBADO'),
    ('maria.cruz', 'María Elena', 'Cruz Benítez', '02345678-9', '1985-09-30', 'F', '7100-0002', 'A+', 'Penicilina',
     'Luis Cruz', '7100-0008', NULL, NULL, NULL, 'APROBADO'),
    ('sofia.cruz', 'Sofía Alejandra', 'Cruz Benítez', NULL, '2016-06-05', 'F', '7100-0002', 'A+', NULL,
     'María Elena Cruz', '7100-0002', 'María Elena Cruz Benítez', '02345678-9', 'Madre', 'APROBADO'),
    ('pedro.ayala', 'Pedro José', 'Ayala Martínez', '03456789-0', '2000-01-20', 'M', '7100-0004', NULL, NULL,
     NULL, NULL, NULL, NULL, NULL, 'PENDIENTE')
) AS p(usuario, nombres, apellidos, dui, nac, sexo, tel, sangre, alergias, contacto, tel_contacto, resp_nombre, resp_dui, resp_par, estado)
JOIN seguridad.usuario u ON u.nombre_usuario = p.usuario
CROSS JOIN (SELECT id_usuario FROM seguridad.usuario WHERE nombre_usuario = 'recepcion1') rec;

-- ---------- relación doctor-paciente ----------
INSERT INTO personas.doctor_paciente (id_doctor, id_paciente)
SELECT d.id_doctor, p.id_paciente
FROM personas.doctor d
JOIN seguridad.usuario du ON du.id_usuario = d.id_usuario
JOIN personas.paciente p ON p.estado_registro = 'APROBADO'
JOIN seguridad.usuario pu ON pu.id_usuario = p.id_usuario
WHERE (du.nombre_usuario = 'dr.mejia'     AND pu.nombre_usuario IN ('jose.lopez', 'maria.cruz'))
   OR (du.nombre_usuario = 'dra.portillo' AND pu.nombre_usuario = 'sofia.cruz');

-- ---------- bloqueo: la Dra. Portillo no atiende el viernes de la próxima semana por la mañana ----------
INSERT INTO agenda.bloqueo_horario (id_doctor, fecha_hora_inicio, fecha_hora_fin, motivo)
SELECT d.id_doctor,
       ((date_trunc('week', CURRENT_DATE) + INTERVAL '11 days 08:00')::timestamp) AT TIME ZONE 'America/El_Salvador',
       ((date_trunc('week', CURRENT_DATE) + INTERVAL '11 days 12:00')::timestamp) AT TIME ZONE 'America/El_Salvador',
       'Capacitación'
FROM personas.doctor d JOIN seguridad.usuario u ON u.id_usuario = d.id_usuario
WHERE u.nombre_usuario = 'dra.portillo';

-- ---------- citas de la próxima semana ----------
-- dia: 0 = lunes de la próxima semana; hora en horario local de El Salvador
INSERT INTO agenda.cita (id_paciente, id_doctor, id_tipo_consulta, fecha_hora_inicio, fecha_hora_fin, duracion_minutos,
                         motivo, modalidad, proveedor_videollamada, enlace_reunion, creada_por)
SELECT p.id_paciente, d.id_doctor, t.id_tipo_consulta,
       inicio, inicio + make_interval(mins => t.duracion_minutos), t.duracion_minutos,
       c.motivo, c.modalidad,
       CASE WHEN c.modalidad = 'VIRTUAL' THEN 'JAAS' END,
       CASE WHEN c.modalidad = 'VIRTUAL' THEN 'https://8x8.vc/saludpro-demo/cita-' || md5(c.paciente || c.dia || c.hora) END,
       pu.id_usuario
FROM (VALUES
    ('jose.lopez', 'dr.mejia',     'Consulta general',       0, '08:00', 'Dolor de cabeza frecuente', 'PRESENCIAL'),
    ('maria.cruz', 'dr.mejia',     'Control / seguimiento',  0, '08:30', 'Control de presión arterial', 'VIRTUAL'),
    ('sofia.cruz', 'dra.portillo', 'Consulta general',       1, '09:00', 'Fiebre y tos', 'PRESENCIAL'),
    ('jose.lopez', 'dr.mejia',     'Entrega de resultados',  2, '14:00', 'Resultados de hemograma', 'VIRTUAL')
) AS c(paciente, doctor, tipo, dia, hora, motivo, modalidad)
JOIN seguridad.usuario pu ON pu.nombre_usuario = c.paciente
JOIN personas.paciente p  ON p.id_usuario = pu.id_usuario
JOIN seguridad.usuario du ON du.nombre_usuario = c.doctor
JOIN personas.doctor d    ON d.id_usuario = du.id_usuario
JOIN agenda.tipo_consulta t ON t.nombre = c.tipo
CROSS JOIN LATERAL (
    SELECT ((date_trunc('week', CURRENT_DATE) + INTERVAL '7 days' + make_interval(days => c.dia) + c.hora::time)::timestamp)
           AT TIME ZONE 'America/El_Salvador' AS inicio
) f;
