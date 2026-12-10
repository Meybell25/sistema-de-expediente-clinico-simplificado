-- =====================================================================
-- SALUD PRO · 002_tablas.sql
-- Crea las 15 tablas con llaves primarias, foráneas y restricciones.
-- =====================================================================

-- ---------------------------------------------------------------------
-- ESQUEMA seguridad
-- ---------------------------------------------------------------------
CREATE TABLE seguridad.rol (
    id_rol      SERIAL       PRIMARY KEY,
    nombre      VARCHAR(20)  NOT NULL UNIQUE,
    descripcion VARCHAR(150),
    CONSTRAINT ck_rol_nombre CHECK (nombre IN ('ADMIN', 'RECEPCION', 'DOCTOR', 'PACIENTE'))
);

CREATE TABLE seguridad.usuario (
    id_usuario      SERIAL       PRIMARY KEY,
    id_rol          INT          NOT NULL REFERENCES seguridad.rol (id_rol),
    nombre_usuario  VARCHAR(50)  NOT NULL UNIQUE,
    correo          VARCHAR(120) NOT NULL UNIQUE,
    contrasena_hash VARCHAR(255) NOT NULL,              -- nunca se guarda la contraseña en texto plano
    activo          BOOLEAN      NOT NULL DEFAULT TRUE,
    fecha_creacion  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    ultimo_acceso   TIMESTAMPTZ,
    CONSTRAINT ck_usuario_correo CHECK (correo ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$')
);

CREATE TABLE seguridad.token_recuperacion (
    id_token         SERIAL       PRIMARY KEY,
    id_usuario       INT          NOT NULL REFERENCES seguridad.usuario (id_usuario) ON DELETE CASCADE,
    token_hash       VARCHAR(255) NOT NULL UNIQUE,
    fecha_expiracion TIMESTAMPTZ  NOT NULL,
    usado            BOOLEAN      NOT NULL DEFAULT FALSE,
    fecha_creacion   TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT ck_token_expira CHECK (fecha_expiracion > fecha_creacion)
);

CREATE TABLE seguridad.bitacora (
    id_bitacora    BIGSERIAL    PRIMARY KEY,
    id_usuario     INT          REFERENCES seguridad.usuario (id_usuario) ON DELETE SET NULL,
    accion         VARCHAR(50)  NOT NULL,               -- LOGIN, CREAR, EDITAR, CANCELAR, APROBAR...
    tabla_afectada VARCHAR(50),
    id_registro    INT,
    detalle        VARCHAR(255),
    fecha          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    ip             VARCHAR(45)
);

-- ---------------------------------------------------------------------
-- ESQUEMA personas
-- ---------------------------------------------------------------------
CREATE TABLE personas.especialidad (
    id_especialidad SERIAL      PRIMARY KEY,
    nombre          VARCHAR(80) NOT NULL UNIQUE,
    activo          BOOLEAN     NOT NULL DEFAULT TRUE
);

CREATE TABLE personas.doctor (
    id_doctor                    SERIAL      PRIMARY KEY,
    id_usuario                   INT         NOT NULL UNIQUE REFERENCES seguridad.usuario (id_usuario),
    id_especialidad              INT         NOT NULL REFERENCES personas.especialidad (id_especialidad),
    nombres                      VARCHAR(80) NOT NULL,
    apellidos                    VARCHAR(80) NOT NULL,
    numero_jvpm                  VARCHAR(20) NOT NULL UNIQUE,   -- número de la Junta de Vigilancia
    telefono                     VARCHAR(15),
    duracion_cita_predeterminada SMALLINT    NOT NULL DEFAULT 30,
    max_citas_dia                SMALLINT    NOT NULL DEFAULT 16,
    activo                       BOOLEAN     NOT NULL DEFAULT TRUE,
    CONSTRAINT ck_doctor_duracion CHECK (duracion_cita_predeterminada BETWEEN 10 AND 120),
    CONSTRAINT ck_doctor_max_citas CHECK (max_citas_dia BETWEEN 1 AND 60)
);

CREATE TABLE personas.paciente (
    id_paciente                  SERIAL       PRIMARY KEY,
    id_usuario                   INT          NOT NULL UNIQUE REFERENCES seguridad.usuario (id_usuario),
    nombres                      VARCHAR(80)  NOT NULL,
    apellidos                    VARCHAR(80)  NOT NULL,
    dui                          VARCHAR(10)  UNIQUE,           -- NULL si es menor de edad
    fecha_nacimiento             DATE         NOT NULL,
    sexo                         CHAR(1)      NOT NULL,
    telefono                     VARCHAR(15),
    direccion                    VARCHAR(150),
    tipo_sangre                  VARCHAR(3),
    alergias                     TEXT,
    contacto_emergencia_nombre   VARCHAR(100),
    contacto_emergencia_telefono VARCHAR(15),
    -- datos del responsable (obligatorios cuando el paciente es menor de edad)
    responsable_nombre           VARCHAR(100),
    responsable_dui              VARCHAR(10),
    responsable_parentesco       VARCHAR(30),
    -- aprobación del registro por Recepción
    estado_registro              VARCHAR(15)  NOT NULL DEFAULT 'PENDIENTE',
    aprobado_por                 INT          REFERENCES seguridad.usuario (id_usuario),
    fecha_aprobacion             TIMESTAMPTZ,
    motivo_rechazo               VARCHAR(255),
    fecha_registro               TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT ck_paciente_sexo        CHECK (sexo IN ('F', 'M')),
    CONSTRAINT ck_paciente_dui         CHECK (dui IS NULL OR dui ~ '^[0-9]{8}-[0-9]$'),
    CONSTRAINT ck_paciente_resp_dui    CHECK (responsable_dui IS NULL OR responsable_dui ~ '^[0-9]{8}-[0-9]$'),
    CONSTRAINT ck_paciente_tipo_sangre CHECK (tipo_sangre IS NULL OR tipo_sangre IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')),
    CONSTRAINT ck_paciente_nacimiento  CHECK (fecha_nacimiento <= CURRENT_DATE),
    CONSTRAINT ck_paciente_estado      CHECK (estado_registro IN ('PENDIENTE', 'APROBADO', 'RECHAZADO')),
    CONSTRAINT ck_paciente_rechazo     CHECK (estado_registro <> 'RECHAZADO' OR motivo_rechazo IS NOT NULL),
    CONSTRAINT ck_paciente_aprobacion  CHECK (estado_registro = 'PENDIENTE' OR (aprobado_por IS NOT NULL AND fecha_aprobacion IS NOT NULL)),
    -- un adulto necesita DUI propio; un menor necesita los datos de su responsable
    CONSTRAINT ck_paciente_menor CHECK (
        (fecha_nacimiento <= CURRENT_DATE - INTERVAL '18 years' AND dui IS NOT NULL)
        OR (responsable_nombre IS NOT NULL AND responsable_dui IS NOT NULL AND responsable_parentesco IS NOT NULL)
    )
);

CREATE TABLE personas.doctor_paciente (
    id_doctor        INT     NOT NULL REFERENCES personas.doctor (id_doctor),
    id_paciente      INT     NOT NULL REFERENCES personas.paciente (id_paciente),
    fecha_asignacion DATE    NOT NULL DEFAULT CURRENT_DATE,
    activo           BOOLEAN NOT NULL DEFAULT TRUE,
    PRIMARY KEY (id_doctor, id_paciente)
);

-- ---------------------------------------------------------------------
-- ESQUEMA agenda
-- ---------------------------------------------------------------------
CREATE TABLE agenda.horario_doctor (
    id_horario  SERIAL   PRIMARY KEY,
    id_doctor   INT      NOT NULL REFERENCES personas.doctor (id_doctor) ON DELETE CASCADE,
    dia_semana  SMALLINT NOT NULL,                       -- 1 = lunes ... 7 = domingo
    hora_inicio TIME     NOT NULL,
    hora_fin    TIME     NOT NULL,
    CONSTRAINT ck_horario_dia   CHECK (dia_semana BETWEEN 1 AND 7),
    CONSTRAINT ck_horario_horas CHECK (hora_fin > hora_inicio),
    -- un doctor no puede tener dos bloques de horario que se crucen el mismo día
    CONSTRAINT ex_horario_traslape EXCLUDE USING gist (
        id_doctor WITH =, dia_semana WITH =,
        tsrange(DATE '2000-01-01' + hora_inicio, DATE '2000-01-01' + hora_fin) WITH &&
    )
);

CREATE TABLE agenda.bloqueo_horario (
    id_bloqueo        SERIAL       PRIMARY KEY,
    id_doctor         INT          NOT NULL REFERENCES personas.doctor (id_doctor) ON DELETE CASCADE,
    fecha_hora_inicio TIMESTAMPTZ  NOT NULL,
    fecha_hora_fin    TIMESTAMPTZ  NOT NULL,
    motivo            VARCHAR(150) NOT NULL,
    CONSTRAINT ck_bloqueo_fechas CHECK (fecha_hora_fin > fecha_hora_inicio)
);

CREATE TABLE agenda.tipo_consulta (
    id_tipo_consulta SERIAL       PRIMARY KEY,
    nombre           VARCHAR(60)  NOT NULL UNIQUE,
    duracion_minutos SMALLINT     NOT NULL,
    descripcion      VARCHAR(150),
    activo           BOOLEAN      NOT NULL DEFAULT TRUE,
    CONSTRAINT ck_tipo_duracion CHECK (duracion_minutos BETWEEN 10 AND 120)
);

CREATE TABLE agenda.cita (
    id_cita                SERIAL       PRIMARY KEY,
    id_paciente            INT          NOT NULL REFERENCES personas.paciente (id_paciente),
    id_doctor              INT          NOT NULL REFERENCES personas.doctor (id_doctor),
    id_tipo_consulta       INT          NOT NULL REFERENCES agenda.tipo_consulta (id_tipo_consulta),
    fecha_hora_inicio      TIMESTAMPTZ  NOT NULL,
    fecha_hora_fin         TIMESTAMPTZ  NOT NULL,
    duracion_minutos       SMALLINT     NOT NULL,        -- copiada del tipo de consulta al agendar
    motivo                 VARCHAR(255),
    estado                 VARCHAR(20)  NOT NULL DEFAULT 'PROGRAMADA',
    modalidad              VARCHAR(10)  NOT NULL,
    proveedor_videollamada VARCHAR(20),
    enlace_reunion         VARCHAR(255) UNIQUE,
    motivo_cancelacion     VARCHAR(255),
    hora_llegada           TIMESTAMPTZ,                  -- la registra Recepción o el botón «Unirse»
    veces_reprogramada     SMALLINT     NOT NULL DEFAULT 0,
    id_cita_origen         INT          REFERENCES agenda.cita (id_cita),   -- cita anterior si fue reprogramada
    creada_por             INT          REFERENCES seguridad.usuario (id_usuario),
    fecha_creacion         TIMESTAMPTZ  NOT NULL DEFAULT now(),
    fecha_modificacion     TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT ck_cita_estado CHECK (estado IN ('PROGRAMADA','CONFIRMADA','EN_ESPERA','EN_CURSO','FINALIZADA','CANCELADA','NO_ASISTIO')),
    CONSTRAINT ck_cita_modalidad CHECK (modalidad IN ('PRESENCIAL', 'VIRTUAL')),
    CONSTRAINT ck_cita_fechas CHECK (fecha_hora_fin > fecha_hora_inicio),
    CONSTRAINT ck_cita_duracion CHECK (fecha_hora_fin = fecha_hora_inicio + make_interval(mins => duracion_minutos)),
    CONSTRAINT ck_cita_reprogramaciones CHECK (veces_reprogramada BETWEEN 0 AND 2),
    CONSTRAINT ck_cita_cancelacion CHECK (estado <> 'CANCELADA' OR motivo_cancelacion IS NOT NULL),
    -- solo las citas virtuales llevan proveedor y enlace
    CONSTRAINT ck_cita_virtual CHECK (
        (modalidad = 'VIRTUAL'    AND proveedor_videollamada = 'JAAS')
        OR (modalidad = 'PRESENCIAL' AND proveedor_videollamada IS NULL AND enlace_reunion IS NULL)
    ),
    -- un doctor no puede tener dos citas en el mismo horario;
    -- las CANCELADAS liberan el horario, las NO_ASISTIO no (regla de cita perdida)
    CONSTRAINT ex_cita_traslape_doctor EXCLUDE USING gist (
        id_doctor WITH =, tstzrange(fecha_hora_inicio, fecha_hora_fin) WITH &&
    ) WHERE (estado <> 'CANCELADA'),
    -- un paciente tampoco puede tener dos citas al mismo tiempo
    CONSTRAINT ex_cita_traslape_paciente EXCLUDE USING gist (
        id_paciente WITH =, tstzrange(fecha_hora_inicio, fecha_hora_fin) WITH &&
    ) WHERE (estado <> 'CANCELADA')
);

-- ---------------------------------------------------------------------
-- ESQUEMA clinico
-- ---------------------------------------------------------------------
CREATE TABLE clinico.consulta (
    id_consulta      SERIAL        PRIMARY KEY,
    id_cita          INT           NOT NULL UNIQUE REFERENCES agenda.cita (id_cita),  -- una consulta por cita
    sintomas         TEXT          NOT NULL,
    diagnostico      TEXT          NOT NULL,
    observaciones    TEXT,
    peso_kg          NUMERIC(5,2),
    talla_cm         NUMERIC(5,1),
    presion_arterial VARCHAR(10),
    temperatura      NUMERIC(4,1),
    fecha_registro   TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT ck_consulta_peso  CHECK (peso_kg IS NULL OR peso_kg BETWEEN 0.5 AND 400),
    CONSTRAINT ck_consulta_talla CHECK (talla_cm IS NULL OR talla_cm BETWEEN 20 AND 250),
    CONSTRAINT ck_consulta_temp  CHECK (temperatura IS NULL OR temperatura BETWEEN 30 AND 45),
    CONSTRAINT ck_consulta_presion CHECK (presion_arterial IS NULL OR presion_arterial ~ '^[0-9]{2,3}/[0-9]{2,3}$')
);

CREATE TABLE clinico.receta (
    id_receta              SERIAL       PRIMARY KEY,
    id_consulta            INT          NOT NULL UNIQUE REFERENCES clinico.consulta (id_consulta),  -- 0 o 1 receta por consulta
    codigo_receta          VARCHAR(20)  NOT NULL UNIQUE,
    indicaciones_generales TEXT,
    ruta_pdf               VARCHAR(255),
    fecha_emision          TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE TABLE clinico.receta_detalle (
    id_detalle         SERIAL       PRIMARY KEY,
    id_receta          INT          NOT NULL REFERENCES clinico.receta (id_receta) ON DELETE CASCADE,
    medicamento        VARCHAR(120) NOT NULL,
    dosis              VARCHAR(50)  NOT NULL,
    frecuencia         VARCHAR(50)  NOT NULL,
    duracion           VARCHAR(50)  NOT NULL,
    via_administracion VARCHAR(30),
    indicaciones       TEXT
);
