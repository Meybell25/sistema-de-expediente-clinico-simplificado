# Módulo Telemedicina

Enlace único de videollamada para las citas virtuales con Jitsi Meet (JaaS); el backend firma un token JWT para abrir cada sala.

- **Esquema en la base:** `agenda`
- **Tablas:** cita (campos proveedor_videollamada y enlace_reunion)
- **Depende de:** Identidad

## Capas

- `Api/`: Controladores: exponen los endpoints REST del módulo.
- `Application/`: Servicios, DTOs y validadores con FluentValidation.
- `Domain/`: Entidades y reglas de negocio del módulo.
- `Infrastructure/`: Acceso a datos con Entity Framework Core y Npgsql (solo a las tablas de su esquema).

Regla: este módulo se comunica con los demás solo mediante sus interfaces públicas; no accede directamente a las tablas de otro módulo.
