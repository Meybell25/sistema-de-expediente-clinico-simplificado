-- =====================================================================
-- SALUD PRO · 001_esquemas.sql
-- Crea las extensiones y los cuatro esquemas de la base de datos.
-- Ejecutar conectado a la base "saludpro" (creada vacía antes).
-- =====================================================================

-- btree_gist permite la restricción que impide citas traslapadas
CREATE EXTENSION IF NOT EXISTS btree_gist;
-- pgcrypto se usa en los datos iniciales para guardar contraseñas con BCrypt
CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE SCHEMA IF NOT EXISTS seguridad;   -- usuarios, roles, tokens, bitácora
CREATE SCHEMA IF NOT EXISTS personas;    -- especialidades, doctores, pacientes
CREATE SCHEMA IF NOT EXISTS agenda;      -- horarios, bloqueos, tipos de consulta, citas
CREATE SCHEMA IF NOT EXISTS clinico;     -- consultas, recetas

COMMENT ON SCHEMA seguridad IS 'Módulo de seguridad: usuarios, roles, recuperación de contraseña y bitácora';
COMMENT ON SCHEMA personas  IS 'Módulo de personas: especialidades, doctores y pacientes';
COMMENT ON SCHEMA agenda    IS 'Módulo de agenda: horarios, bloqueos, tipos de consulta y citas';
COMMENT ON SCHEMA clinico   IS 'Módulo clínico: consultas, recetas y su detalle';
