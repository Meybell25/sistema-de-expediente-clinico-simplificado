# Módulo Clinico

Historial clínico: consultas, síntomas, diagnósticos y signos vitales.

- **Esquema en la base:** `clinico`
- **Tablas:** consulta
- **Depende de:** Identidad, Agenda

## Capas

- `Api/`: Controladores: exponen los endpoints REST del módulo.
- `Application/`: Servicios, DTOs y validadores con FluentValidation.
- `Domain/`: Entidades y reglas de negocio del módulo.
- `Infrastructure/`: Acceso a datos con Entity Framework Core y Npgsql (solo a las tablas de su esquema).

Regla: este módulo se comunica con los demás solo mediante sus interfaces públicas; no accede directamente a las tablas de otro módulo.
