-- =====================================================================
-- SALUD PRO · 003_indices.sql
-- Índices para las búsquedas más frecuentes.
-- (Las PK, UNIQUE y EXCLUDE ya crean sus propios índices.)
-- =====================================================================
CREATE INDEX ix_usuario_rol            ON seguridad.usuario (id_rol);
CREATE INDEX ix_token_usuario          ON seguridad.token_recuperacion (id_usuario);
CREATE INDEX ix_bitacora_usuario_fecha ON seguridad.bitacora (id_usuario, fecha DESC);

CREATE INDEX ix_doctor_especialidad    ON personas.doctor (id_especialidad);
CREATE INDEX ix_paciente_estado        ON personas.paciente (estado_registro);       -- lista de registros pendientes
CREATE INDEX ix_paciente_apellidos     ON personas.paciente (apellidos, nombres);    -- búsqueda por nombre
CREATE INDEX ix_doctor_paciente_pac    ON personas.doctor_paciente (id_paciente);

CREATE INDEX ix_horario_doctor         ON agenda.horario_doctor (id_doctor, dia_semana);
CREATE INDEX ix_bloqueo_doctor_fecha   ON agenda.bloqueo_horario (id_doctor, fecha_hora_inicio);
CREATE INDEX ix_cita_doctor_fecha      ON agenda.cita (id_doctor, fecha_hora_inicio);   -- agenda del doctor
CREATE INDEX ix_cita_paciente_fecha    ON agenda.cita (id_paciente, fecha_hora_inicio); -- «Mis citas»
CREATE INDEX ix_cita_estado            ON agenda.cita (estado);
CREATE INDEX ix_cita_tipo              ON agenda.cita (id_tipo_consulta);
CREATE INDEX ix_cita_origen            ON agenda.cita (id_cita_origen);

CREATE INDEX ix_receta_detalle_receta  ON clinico.receta_detalle (id_receta);
