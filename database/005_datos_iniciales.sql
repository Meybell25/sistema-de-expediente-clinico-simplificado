-- =====================================================================
-- SALUD PRO · 005_datos_iniciales.sql
-- Catálogos que el sistema necesita para funcionar y el primer
-- usuario Administrador. Se ejecuta en TODAS las bases (desarrollo y final).
-- =====================================================================

INSERT INTO seguridad.rol (nombre, descripcion) VALUES
    ('ADMIN',     'Administrador (SuperUsuario): acceso total al sistema'),
    ('RECEPCION', 'Recepción (FrontDesk): aprueba registros, agenda y registra llegadas'),
    ('DOCTOR',    'Doctor: atiende citas y registra consultas y recetas'),
    ('PACIENTE',  'Paciente: agenda sus citas y consulta su historial');

INSERT INTO personas.especialidad (nombre) VALUES
    ('Medicina general'),
    ('Pediatría'),
    ('Ginecología'),
    ('Medicina interna'),
    ('Psicología');

INSERT INTO agenda.tipo_consulta (nombre, duracion_minutos, descripcion) VALUES
    ('Consulta general',     30, 'Primera consulta o malestar común'),
    ('Control / seguimiento', 20, 'Revisión de un tratamiento o resultado'),
    ('Consulta especializada', 45, 'Evaluación detallada por especialista'),
    ('Entrega de resultados', 15, 'Lectura de exámenes de laboratorio');

-- Administrador inicial.  Contraseña: Admin123*   ← CAMBIARLA al primer inicio de sesión.
-- La contraseña se guarda con BCrypt ($2a$), compatible con BCrypt.Net-Next en C#.
INSERT INTO seguridad.usuario (id_rol, nombre_usuario, correo, contrasena_hash)
SELECT id_rol, 'admin', 'admin@saludpro.local', crypt('Admin123*', gen_salt('bf', 11))
FROM seguridad.rol WHERE nombre = 'ADMIN';
