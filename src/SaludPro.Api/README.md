# SaludPro.Api

Proyecto ASP.NET Core que arranca la aplicación (Program.cs) y registra los seis módulos.
Aquí va la configuración común: autenticación JWT, autorización por roles (ADMIN, RECEPCION, DOCTOR, PACIENTE),
manejo global de errores, bitácora, CORS y Swagger.

La configuración local va en `appsettings.Development.json` (no se sube; ver `src/appsettings.example.json`).
