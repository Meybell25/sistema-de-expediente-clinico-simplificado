-- =====================================================================
-- SALUD PRO · 004_funciones_triggers.sql
-- Reglas de negocio que la base de datos protege por sí misma,
-- aunque el backend también las valide (defensa en dos capas).
-- Zona horaria del negocio: America/El_Salvador.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. fecha_modificacion se actualiza sola en cada UPDATE de una cita
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION agenda.fn_cita_fecha_modificacion()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    NEW.fecha_modificacion := now();
    RETURN NEW;
END;
$$;

CREATE TRIGGER tr_cita_fecha_modificacion
BEFORE UPDATE ON agenda.cita
FOR EACH ROW EXECUTE FUNCTION agenda.fn_cita_fecha_modificacion();

-- ---------------------------------------------------------------------
-- 2. Validaciones al crear o mover una cita
--    · el paciente debe estar APROBADO por Recepción
--    · la cita debe caer dentro del horario de atención del doctor
--    · no puede caer en un bloqueo del doctor
--    · no se puede pasar el límite diario de citas del doctor (cupos)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION agenda.fn_cita_validar()
RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
    v_inicio_local TIMESTAMP := NEW.fecha_hora_inicio AT TIME ZONE 'America/El_Salvador';
    v_fin_local    TIMESTAMP := NEW.fecha_hora_fin    AT TIME ZONE 'America/El_Salvador';
    v_estado_pac   VARCHAR(15);
    v_max          SMALLINT;
    v_ocupadas     INT;
BEGIN
    -- solo se valida al crear, o si cambian doctor/fechas
    IF TG_OP = 'UPDATE'
       AND NEW.id_doctor = OLD.id_doctor
       AND NEW.fecha_hora_inicio = OLD.fecha_hora_inicio
       AND NEW.fecha_hora_fin = OLD.fecha_hora_fin THEN
        RETURN NEW;
    END IF;

    SELECT estado_registro INTO v_estado_pac
    FROM personas.paciente WHERE id_paciente = NEW.id_paciente;
    IF v_estado_pac IS DISTINCT FROM 'APROBADO' THEN
        RAISE EXCEPTION 'El paciente % no está aprobado (estado: %)', NEW.id_paciente, v_estado_pac
            USING ERRCODE = 'check_violation';
    END IF;

    IF v_inicio_local::date <> v_fin_local::date OR NOT EXISTS (
        SELECT 1 FROM agenda.horario_doctor h
        WHERE h.id_doctor  = NEW.id_doctor
          AND h.dia_semana = EXTRACT(ISODOW FROM v_inicio_local)
          AND h.hora_inicio <= v_inicio_local::time
          AND h.hora_fin    >= v_fin_local::time
    ) THEN
        RAISE EXCEPTION 'La cita está fuera del horario de atención del doctor'
            USING ERRCODE = 'check_violation';
    END IF;

    IF EXISTS (
        SELECT 1 FROM agenda.bloqueo_horario b
        WHERE b.id_doctor = NEW.id_doctor
          AND tstzrange(b.fecha_hora_inicio, b.fecha_hora_fin) && tstzrange(NEW.fecha_hora_inicio, NEW.fecha_hora_fin)
    ) THEN
        RAISE EXCEPTION 'El doctor tiene ese horario bloqueado'
            USING ERRCODE = 'check_violation';
    END IF;

    SELECT max_citas_dia INTO v_max FROM personas.doctor WHERE id_doctor = NEW.id_doctor;
    SELECT count(*) INTO v_ocupadas
    FROM agenda.cita c
    WHERE c.id_doctor = NEW.id_doctor
      AND c.estado <> 'CANCELADA'
      AND c.id_cita <> COALESCE(NEW.id_cita, -1)
      AND (c.fecha_hora_inicio AT TIME ZONE 'America/El_Salvador')::date = v_inicio_local::date;
    IF v_ocupadas >= v_max THEN
        RAISE EXCEPTION 'El doctor ya no tiene cupos para ese día (máximo %)', v_max
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER tr_cita_validar
BEFORE INSERT OR UPDATE ON agenda.cita
FOR EACH ROW EXECUTE FUNCTION agenda.fn_cita_validar();

-- ---------------------------------------------------------------------
-- 3. Transiciones de estado permitidas
--    PROGRAMADA → CONFIRMADA → EN_ESPERA → EN_CURSO → FINALIZADA
--    PROGRAMADA/CONFIRMADA → CANCELADA o NO_ASISTIO
--    FINALIZADA, CANCELADA y NO_ASISTIO son estados finales.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION agenda.fn_cita_transicion()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.estado = OLD.estado THEN
        RETURN NEW;
    END IF;
    IF NOT (
        (OLD.estado = 'PROGRAMADA' AND NEW.estado IN ('CONFIRMADA','EN_ESPERA','CANCELADA','NO_ASISTIO')) OR
        (OLD.estado = 'CONFIRMADA' AND NEW.estado IN ('EN_ESPERA','CANCELADA','NO_ASISTIO')) OR
        (OLD.estado = 'EN_ESPERA'  AND NEW.estado =  'EN_CURSO') OR
        (OLD.estado = 'EN_CURSO'   AND NEW.estado =  'FINALIZADA')
    ) THEN
        RAISE EXCEPTION 'No se puede pasar una cita de % a %', OLD.estado, NEW.estado
            USING ERRCODE = 'check_violation';
    END IF;
    IF NEW.estado = 'EN_ESPERA' AND NEW.hora_llegada IS NULL THEN
        NEW.hora_llegada := now();
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER tr_cita_transicion
BEFORE UPDATE OF estado ON agenda.cita
FOR EACH ROW EXECUTE FUNCTION agenda.fn_cita_transicion();

-- ---------------------------------------------------------------------
-- 4. La consulta solo se registra sobre una cita EN_CURSO o FINALIZADA
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION clinico.fn_consulta_validar()
RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_estado VARCHAR(20);
BEGIN
    SELECT estado INTO v_estado FROM agenda.cita WHERE id_cita = NEW.id_cita;
    IF v_estado NOT IN ('EN_CURSO', 'FINALIZADA') THEN
        RAISE EXCEPTION 'Solo se registra la consulta de una cita EN_CURSO (estado actual: %)', v_estado
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER tr_consulta_validar
BEFORE INSERT ON clinico.consulta
FOR EACH ROW EXECUTE FUNCTION clinico.fn_consulta_validar();
