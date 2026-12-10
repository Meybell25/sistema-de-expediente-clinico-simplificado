# Código fuente · SALUD PRO

Aquí va la aplicación ASP.NET Core (monolito modular). Estructura propuesta, siguiendo
el diagrama `docs/diagramas/arquitectura_monolito_modular.drawio`:

```
src/
  SaludPro.Web/                 ← proyecto ASP.NET Core (MVC o Razor Pages)
    Modules/
      Seguridad/                ← login, roles, recuperación de contraseña, bitácora
      Personas/                 ← doctores, pacientes, aprobación de registros
      Agenda/                   ← horarios, bloqueos, tipos de consulta, citas, llegadas
      Clinico/                  ← consultas, historial, recetas PDF
      Telemedicina/             ← enlaces JaaS (Jitsi) con token JWT
    Shared/                     ← conexión a BD, utilidades comunes
    wwwroot/                    ← CSS, JS, FullCalendar
    appsettings.json            ← configuración SIN contraseñas
  appsettings.example.json      ← plantilla de configuración
```

## Configuración local

1. Copia `appsettings.example.json` como `SaludPro.Web/appsettings.Development.json`
   (ese archivo está en `.gitignore`, no se sube) y pon tu contraseña de PostgreSQL.
   También puedes usar *user-secrets*:
   `dotnet user-secrets set "ConnectionStrings:SaludPro" "Host=localhost;..."`
2. La base se crea con los scripts de `database/` (ver `database/README.md`).

## Base de datos y Entity Framework

Los scripts SQL de `database/` son la **única fuente de verdad** de la estructura.
Para generar las clases a partir de la base (database-first):

```powershell
dotnet ef dbcontext scaffold "Name=ConnectionStrings:SaludPro" Npgsql.EntityFrameworkCore.PostgreSQL `
  -o Data/Entidades -c SaludProContext --schema seguridad --schema personas --schema agenda --schema clinico
```

No usar `dotnet ef migrations` para crear tablas: cualquier cambio a la base se hace con un
script nuevo en `database/` y después se vuelve a generar el scaffold.
