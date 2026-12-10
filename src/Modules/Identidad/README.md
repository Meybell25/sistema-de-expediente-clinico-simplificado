# Módulo Identidad

Inicio de sesión, recuperación de cuenta, usuarios y roles. Aprobación y rechazo de registros de pacientes.

- **Esquema en la base:** `seguridad`
- **Tablas:** usuario, rol, token_recuperacion, bitacora
- **Depende de:** —

## Capas

- `Api/`: Controladores: exponen los endpoints REST del módulo.
- `Application/`: Servicios, DTOs y validadores con FluentValidation.
- `Domain/`: Entidades y reglas de negocio del módulo.
- `Infrastructure/`: Acceso a datos con Entity Framework Core y Npgsql (solo a las tablas de su esquema).

Regla: este módulo se comunica con los demás solo mediante sus interfaces públicas; no accede directamente a las tablas de otro módulo.
