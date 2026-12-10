# SALUD PRO · Sistema de Expediente Clínico Simplificado (Telemedicina Lite)

Proyecto del curso **JavaScript y C#** — Universidad Gerardo Barrios, Usulután.

Sistema para gestionar citas presenciales y virtuales, el expediente clínico y las recetas
de una clínica. Roles: **Administrador, Recepción, Doctor y Paciente**.

**Tecnologías:** ASP.NET Core (C#) · PostgreSQL 16 · JavaScript + FullCalendar ·
Jitsi Meet (JaaS) · FluentValidation.

Link de requerimientos: https://docs.google.com/document/d/1oOsfpLIzyJpFCO8hG5MlH0vrBwEVVOMbii8DiwN8mss/edit?usp=sharing

## Estructura del repositorio

```
database/              Scripts SQL que crean la base (ver database/README.md)
  pruebas/             Pruebas automáticas de las reglas de la base
docs/                  Documentación y diagramas draw.io
src/                   Backend ASP.NET Core, monolito modular (sección 12.5 del documento)
  SaludPro.Api/        Arranque, JWT, roles, manejo de errores
  Modules/             Identidad, Personas, Agenda, Clinico, Recetas, Telemedicina
                       (cada uno con Api, Application, Domain, Infrastructure)
  Shared/              Núcleo compartido
frontend/              Vistas HTML/CSS/JS por portal (público, paciente, doctor, recepción, admin)
storage/recetas/       PDF de recetas generados (no se suben)
docker-compose.yml     (opcional) PostgreSQL en Docker con la base ya creada
```

## Empezar a trabajar

1. Clona el repo y abre la carpeta en VS Code.
2. Crea la base: `.\database\crear_base.ps1` (detalles en `database/README.md`).
3. Configura tu conexión: copia `src/appsettings.example.json` como `src/SaludPro.Api/appsettings.Development.json` (ver `src/README.md`).

## Forma de trabajo con Git

- `main` solo recibe cambios por **Pull Request** revisado por otro integrante.
- Cada quien trabaja en su rama (`Meybell`, …) o en ramas por tarea (`db/...`, `backend/...`, `frontend/...`).
- Antes de empezar el día: `git pull origin main` para traer lo último.
- **Nunca** subir contraseñas, `appsettings.Development.json`, respaldos de la base ni datos reales de pacientes.
