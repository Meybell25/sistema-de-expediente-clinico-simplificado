-- =====================================================================
-- SALUD PRO · pruebas/verificar_reglas.sql
-- Comprueba que las reglas de la base funcionan. Ejecutar DESPUÉS de
-- 001 a 006. Todo corre dentro de una transacción que al final se
-- deshace (ROLLBACK), así que no cambia tus datos.
-- Cada prueba imprime OK o FALLO.
-- =====================================================================

--  ===================================================================== 
-- PARA EJECUTAR EN LA POWERSHELL (Windows) CON CODIFICACIÓN UTF-8:
-- chcp 65001
-- $env:PGCLIENTENCODING = "UTF8"
-- psql -U postgres -h localhost -d saludpro -f database\pruebas\verificar_reglas.sql
--  ===================================================================== 
BEGIN;

CREATE TEMP TABLE _r (prueba TEXT, resultado TEXT);

CREATE OR REPLACE PROCEDURE pg_temp.debe_fallar(p_nombre TEXT, p_sql TEXT)
LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        EXECUTE p_sql;
        INSERT INTO _r VALUES (p_nombre, 'FALLO (se permitió)');
    EXCEPTION WHEN OTHERS THEN
        INSERT INTO _r VALUES (p_nombre, 'OK  → ' || SQLERRM);
    END;
END $$;

CREATE OR REPLACE PROCEDURE pg_temp.debe_funcionar(p_nombre TEXT, p_sql TEXT)
LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        EXECUTE p_sql;
        INSERT INTO _r VALUES (p_nombre, 'OK');
    EXCEPTION WHEN OTHERS THEN
        INSERT INTO _r VALUES (p_nombre, 'FALLO → ' || SQLERRM);
    END;
END $$;

-- atajos
CREATE TEMP VIEW _ids AS
SELECT
  (SELECT id_doctor FROM personas.doctor d JOIN seguridad.usuario u USING (id_usuario) WHERE u.nombre_usuario='dr.mejia')     AS mejia,
  (SELECT id_doctor FROM personas.doctor d JOIN seguridad.usuario u USING (id_usuario) WHERE u.nombre_usuario='dra.portillo') AS portillo,
  (SELECT id_paciente FROM personas.paciente p JOIN seguridad.usuario u USING (id_usuario) WHERE u.nombre_usuario='jose.lopez')  AS jose,
  (SELECT id_paciente FROM personas.paciente p JOIN seguridad.usuario u USING (id_usuario) WHERE u.nombre_usuario='maria.cruz')  AS maria,
  (SELECT id_paciente FROM personas.paciente p JOIN seguridad.usuario u USING (id_usuario) WHERE u.nombre_usuario='pedro.ayala') AS pedro,
  (SELECT id_tipo_consulta FROM agenda.tipo_consulta WHERE nombre='Consulta general') AS general,
  ((date_trunc('week', CURRENT_DATE) + INTERVAL '7 days')::timestamp) AS lunes;   -- lunes próximo, hora local 00:00

CREATE OR REPLACE FUNCTION pg_temp.cita_sql(p_pac TEXT, p_doc TEXT, p_dia INT, p_hora TEXT, p_mod TEXT DEFAULT 'PRESENCIAL')
RETURNS TEXT LANGUAGE sql AS $$
  SELECT format($f$INSERT INTO agenda.cita (id_paciente,id_doctor,id_tipo_consulta,fecha_hora_inicio,fecha_hora_fin,duracion_minutos,modalidad,proveedor_videollamada,enlace_reunion)
                 SELECT %s,%s,general, ((lunes + interval '%s days' + time %L) AT TIME ZONE 'America/El_Salvador'),
                        ((lunes + interval '%s days' + time %L) AT TIME ZONE 'America/El_Salvador') + interval '30 min', 30, %L,
                        %s, %s FROM _ids$f$,
                p_pac, p_doc, p_dia, p_hora, p_dia, p_hora, p_mod,
                CASE WHEN p_mod='VIRTUAL' THEN '''JAAS''' ELSE 'NULL' END,
                CASE WHEN p_mod='VIRTUAL' THEN quote_literal('https://8x8.vc/prueba/'||md5(random()::text)) ELSE 'NULL' END)
$$;

-- ---------- reglas de agenda ----------
CALL pg_temp.debe_funcionar('Agendar cita válida (martes 10:00)',            pg_temp.cita_sql('jose','mejia',1,'10:00'));
CALL pg_temp.debe_fallar  ('Cita traslapada con otra del mismo doctor',      pg_temp.cita_sql('maria','mejia',0,'08:15'));
CALL pg_temp.debe_fallar  ('Paciente con dos citas a la misma hora',         pg_temp.cita_sql('jose','portillo',0,'08:00'));
CALL pg_temp.debe_fallar  ('Cita fuera del horario (19:00)',                 pg_temp.cita_sql('jose','mejia',3,'19:00'));
CALL pg_temp.debe_fallar  ('Cita en la hora de almuerzo (12:00)',            pg_temp.cita_sql('jose','mejia',3,'12:00'));
CALL pg_temp.debe_fallar  ('Cita en sábado',                                 pg_temp.cita_sql('jose','mejia',5,'09:00'));
CALL pg_temp.debe_fallar  ('Cita en horario bloqueado del doctor',           pg_temp.cita_sql('maria','portillo',4,'09:00'));
CALL pg_temp.debe_fallar  ('Paciente con registro PENDIENTE no puede agendar', pg_temp.cita_sql('pedro','mejia',3,'09:00'));
CALL pg_temp.debe_fallar  ('Cita presencial con enlace de videollamada',
    replace(pg_temp.cita_sql('maria','mejia',3,'09:00'), 'NULL, NULL FROM', '''JAAS'', ''https://x'' FROM'));
CALL pg_temp.debe_funcionar('Cita virtual con enlace JaaS',                  pg_temp.cita_sql('maria','mejia',3,'09:00','VIRTUAL'));

-- cupos: la Dra. Portillo tiene 10 por día; se llenan el miércoles
UPDATE personas.doctor SET max_citas_dia = 2 WHERE id_doctor = (SELECT portillo FROM _ids);
CALL pg_temp.debe_funcionar('Cupo 1 de 2', pg_temp.cita_sql('jose','portillo',2,'08:00'));
CALL pg_temp.debe_funcionar('Cupo 2 de 2', pg_temp.cita_sql('maria','portillo',2,'08:30'));
CALL pg_temp.debe_fallar  ('Cupo 3 de 2 (límite diario)', pg_temp.cita_sql('jose','portillo',2,'09:00'));

-- ---------- estados ----------
CALL pg_temp.debe_fallar  ('PROGRAMADA → FINALIZADA directo',
   $$UPDATE agenda.cita SET estado='FINALIZADA' WHERE id_cita=(SELECT min(id_cita) FROM agenda.cita)$$);
CALL pg_temp.debe_fallar  ('Cancelar sin motivo',
   $$UPDATE agenda.cita SET estado='CANCELADA' WHERE id_cita=(SELECT min(id_cita) FROM agenda.cita)$$);
CALL pg_temp.debe_funcionar('PROGRAMADA → EN_ESPERA (registra hora_llegada)',
   $$UPDATE agenda.cita SET estado='EN_ESPERA' WHERE id_cita=(SELECT min(id_cita) FROM agenda.cita)$$);
CALL pg_temp.debe_fallar  ('Registrar consulta antes de EN_CURSO',
   $$INSERT INTO clinico.consulta (id_cita,sintomas,diagnostico) VALUES ((SELECT min(id_cita) FROM agenda.cita),'x','y')$$);
CALL pg_temp.debe_funcionar('EN_ESPERA → EN_CURSO',
   $$UPDATE agenda.cita SET estado='EN_CURSO' WHERE id_cita=(SELECT min(id_cita) FROM agenda.cita)$$);
CALL pg_temp.debe_funcionar('Registrar consulta y receta',
   $$WITH c AS (INSERT INTO clinico.consulta (id_cita,sintomas,diagnostico,presion_arterial,temperatura)
                VALUES ((SELECT min(id_cita) FROM agenda.cita),'Cefalea','Migraña tensional','120/80',36.8) RETURNING id_consulta),
          r AS (INSERT INTO clinico.receta (id_consulta,codigo_receta) SELECT id_consulta,'RX-PRUEBA-1' FROM c RETURNING id_receta)
     INSERT INTO clinico.receta_detalle (id_receta,medicamento,dosis,frecuencia,duracion) SELECT id_receta,'Acetaminofén 500 mg','1 tableta','cada 8 h','5 días' FROM r$$);
CALL pg_temp.debe_fallar  ('Segunda receta para la misma consulta',
   $$INSERT INTO clinico.receta (id_consulta,codigo_receta) SELECT min(id_consulta),'RX-PRUEBA-2' FROM clinico.consulta$$);
CALL pg_temp.debe_funcionar('EN_CURSO → FINALIZADA',
   $$UPDATE agenda.cita SET estado='FINALIZADA' WHERE id_cita=(SELECT min(id_cita) FROM agenda.cita)$$);
CALL pg_temp.debe_fallar  ('FINALIZADA → CANCELADA (estado final)',
   $$UPDATE agenda.cita SET estado='CANCELADA', motivo_cancelacion='x' WHERE id_cita=(SELECT min(id_cita) FROM agenda.cita)$$);

-- cita perdida (NO_ASISTIO) no libera el horario; CANCELADA sí
CALL pg_temp.debe_funcionar('Marcar cita como NO_ASISTIO',
   $$UPDATE agenda.cita SET estado='NO_ASISTIO' WHERE id_cita=(SELECT id_cita FROM agenda.cita c JOIN _ids ON c.id_paciente=_ids.maria AND c.modalidad='VIRTUAL' AND c.motivo LIKE 'Control%')$$);
CALL pg_temp.debe_fallar  ('Ocupar el horario de una cita NO_ASISTIO',       pg_temp.cita_sql('jose','mejia',0,'08:30'));
CALL pg_temp.debe_funcionar('Cancelar con motivo',
   $$UPDATE agenda.cita SET estado='CANCELADA', motivo_cancelacion='Viaje' WHERE id_cita=(SELECT id_cita FROM agenda.cita c JOIN _ids ON c.id_paciente=_ids.jose AND c.modalidad='VIRTUAL')$$);
CALL pg_temp.debe_funcionar('Ocupar el horario liberado por una CANCELADA',  pg_temp.cita_sql('maria','mejia',2,'14:00'));
CALL pg_temp.debe_fallar  ('Más de 2 reprogramaciones',
   $$UPDATE agenda.cita SET veces_reprogramada=3 WHERE id_cita=(SELECT max(id_cita) FROM agenda.cita)$$);

-- ---------- pacientes ----------
CALL pg_temp.debe_fallar  ('Menor de edad sin responsable',
   $$INSERT INTO personas.paciente (id_usuario,nombres,apellidos,fecha_nacimiento,sexo)
     VALUES ((SELECT id_usuario FROM seguridad.usuario WHERE nombre_usuario='admin'),'Niño','Prueba',CURRENT_DATE - 3650,'M')$$);
CALL pg_temp.debe_fallar  ('DUI con formato inválido',
   $$UPDATE personas.paciente SET dui='1234' WHERE id_paciente=(SELECT jose FROM _ids)$$);
CALL pg_temp.debe_fallar  ('Rechazar registro sin motivo',
   $$UPDATE personas.paciente SET estado_registro='RECHAZADO', aprobado_por=1, fecha_aprobacion=now() WHERE id_paciente=(SELECT pedro FROM _ids)$$);
CALL pg_temp.debe_funcionar('Aprobar registro pendiente',
   $$UPDATE personas.paciente SET estado_registro='APROBADO', aprobado_por=(SELECT id_usuario FROM seguridad.usuario WHERE nombre_usuario='recepcion1'), fecha_aprobacion=now() WHERE id_paciente=(SELECT pedro FROM _ids)$$);
CALL pg_temp.debe_fallar  ('Correo repetido',
   $$INSERT INTO seguridad.usuario (id_rol,nombre_usuario,correo,contrasena_hash) VALUES (1,'otro','admin@saludpro.local','x')$$);

-- ---------- contraseña BCrypt ----------
CALL pg_temp.debe_funcionar('La contraseña del admin se valida con BCrypt',
   $q$DO $d$ BEGIN IF NOT EXISTS (SELECT 1 FROM seguridad.usuario WHERE nombre_usuario='admin' AND contrasena_hash = crypt('Admin123*', contrasena_hash)) THEN RAISE EXCEPTION 'hash no coincide'; END IF; END $d$$q$);

SELECT prueba, resultado FROM _r;
SELECT count(*) FILTER (WHERE resultado LIKE 'OK%') AS pruebas_ok, count(*) AS total FROM _r;

ROLLBACK;
