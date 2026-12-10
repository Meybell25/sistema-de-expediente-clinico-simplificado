# Módulo Agenda

Horarios, bloqueos y citas con la regla de no traslape. Catálogo de tipos de consulta. Controla cupos, llegadas, retrasos y citas perdidas.

- **Esquema en la base:** `agenda`
- **Tablas:** horario_doctor, bloqueo_horario, tipo_consulta, cita
- **Depende de:** Identidad, Personas, Telemedicina

## Capas

- `Api/`: Controladores: exponen los endpoints REST del módulo.
- `Application/`: Servicios, DTOs y validadores con FluentValidation.
- `Domain/`: Entidades y reglas de negocio del módulo.
- `Infrastructure/`: Acceso a datos con Entity Framework Core y Npgsql (solo a las tablas de su esquema).

Regla: este módulo se comunica con los demás solo mediante sus interfaces públicas; no accede directamente a las tablas de otro módulo.
