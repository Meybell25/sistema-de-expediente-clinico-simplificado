# src · Backend ASP.NET Core (monolito modular)

Estructura según la sección **12.5 Estructura de carpetas** del documento:

```
src/
  SaludPro.Api/          ← proyecto que arranca la app: Program.cs, JWT, roles, errores, Swagger
  Modules/
    Identidad/           (Api, Application, Domain, Infrastructure)  → esquema seguridad
    Personas/            (Api, Application, Domain, Infrastructure)  → esquema personas
    Agenda/              (Api, Application, Domain, Infrastructure)  → esquema agenda
    Clinico/             (Api, Application, Domain, Infrastructure)  → esquema clinico
    Recetas/             (Api, Application, Domain, Infrastructure)  → esquema clinico
    Telemedicina/        (Api, Application, Domain, Infrastructure)  → esquema agenda
  Shared/                ← núcleo compartido: clases base, enums (estados de cita, roles), resultados
  appsettings.example.json
```

Capas de cada módulo (sección 12.3):
1. **Api**: controladores que exponen los endpoints REST.
2. **Application**: servicios, DTOs y validadores con FluentValidation.
3. **Domain**: entidades y reglas de negocio.
4. **Infrastructure**: acceso a datos con Entity Framework Core y Npgsql.

Cada módulo tiene un README con su responsabilidad, tablas y dependencias. Un módulo solo usa
las tablas de su esquema; para datos de otro módulo usa sus interfaces públicas.

## Configuración local

1. Copia `appsettings.example.json` como `SaludPro.Api/appsettings.Development.json`
   (está en `.gitignore`, no se sube) y pon tu contraseña de PostgreSQL. También sirve *user-secrets*:
   `dotnet user-secrets set "ConnectionStrings:SaludPro" "Host=localhost;..."`
2. La base se crea con los scripts de `database/` (ver `database/README.md`).

## Base de datos y Entity Framework

Los scripts SQL de `database/` son la **única fuente de verdad** de la estructura. Cada módulo
genera sus entidades desde su propio esquema (database-first), por ejemplo Agenda:

```powershell
dotnet ef dbcontext scaffold "Name=ConnectionStrings:SaludPro" Npgsql.EntityFrameworkCore.PostgreSQL `
  -o Modules/Agenda/Infrastructure/Entidades -c AgendaDbContext --schema agenda
```

No usar `dotnet ef migrations` para crear tablas: cualquier cambio a la base se hace con un
script nuevo en `database/` y después se vuelve a generar el scaffold.
