# Base de datos · SALUD PRO

PostgreSQL 16 · 4 esquemas · 15 tablas. La base **no se sube a GitHub**: se suben los
scripts que la crean. Cada integrante tiene su propia base en su computadora y la crea
ejecutando estos scripts, así todos tenemos exactamente la misma estructura.

## Archivos

| Script | Qué hace |
|---|---|
| `001_esquemas.sql` | Extensiones (`btree_gist`, `pgcrypto`) y esquemas `seguridad`, `personas`, `agenda`, `clinico` |
| `002_tablas.sql` | Las 15 tablas con PK, FK, CHECK y la restricción que impide citas traslapadas |
| `003_indices.sql` | Índices para las búsquedas frecuentes (agenda del doctor, «Mis citas», pendientes…) |
| `004_funciones_triggers.sql` | Reglas protegidas por la base: horario del doctor, bloqueos, cupos diarios, paciente aprobado, cambios de estado válidos |
| `005_datos_iniciales.sql` | Roles, especialidades, tipos de consulta y el usuario `admin` |
| `006_datos_prueba.sql` | Doctores, pacientes y citas **inventados** para desarrollar y probar |
| `pruebas/verificar_reglas.sql` | 33 pruebas automáticas de las reglas (no cambia datos, termina en ROLLBACK) |
| `crear_base.ps1` | Borra, crea la base y ejecuta todos los scripts en orden |

## Tablas por esquema

- **seguridad**: `rol`, `usuario`, `token_recuperacion`, `bitacora`
- **personas**: `especialidad`, `doctor`, `paciente`, `doctor_paciente`
- **agenda**: `horario_doctor`, `bloqueo_horario`, `tipo_consulta`, `cita`
- **clinico**: `consulta`, `receta`, `receta_detalle`

El diagrama está en `docs/diagramas/modelo_er.drawio`.

## Crear la base en tu computadora (una sola vez)

1. Instala **PostgreSQL 16** (el instalador trae pgAdmin). Anota la contraseña de `postgres`.
2. Clona el repositorio y abre la carpeta en VS Code.
3. En la terminal de VS Code (PowerShell), desde la raíz del repo:

   ```powershell
   .\database\crear_base.ps1
   ```

   Si Windows bloquea el script: `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` y vuelve a intentarlo.

   **Sin PowerShell (con pgAdmin):** crea una base vacía llamada `saludpro`, abre el
   *Query Tool* sobre ella y ejecuta los scripts `001` → `006` en orden (abrir archivo → F5).

4. Comprueba que todo quedó bien ejecutando `pruebas/verificar_reglas.sql`: debe decir
   `pruebas_ok = total`.

### Usuarios de prueba

| Usuario | Rol | Contraseña |
|---|---|---|
| `admin` | ADMIN | `Admin123*` |
| `recepcion1` | RECEPCION | `Prueba123*` |
| `dr.mejia`, `dra.portillo` | DOCTOR | `Prueba123*` |
| `jose.lopez`, `maria.cruz`, `sofia.cruz` (menor) | PACIENTE aprobado | `Prueba123*` |
| `pedro.ayala` | PACIENTE **pendiente** | `Prueba123*` |

Las contraseñas se guardan con **BCrypt** (`$2a$`). En C# se validan con el paquete
`BCrypt.Net-Next`: `BCrypt.Net.BCrypt.Verify(contrasena, usuario.ContrasenaHash)`.

## Cómo hacer un cambio a la base (regla del equipo)

> **Nunca se edita un script que ya está en `main`.** Cada cambio es un script nuevo con el
> siguiente número.

1. Crea una rama: `git checkout -b db/agregar-campo-x`
2. Crea `database/007_agregar_campo_x.sql` con el cambio (`ALTER TABLE ...`).
3. Pruébalo en tu base y vuelve a correr `pruebas/verificar_reglas.sql`.
4. Commit + Pull Request. Lo revisa alguien del backend.
5. Cuando se une a `main`, cada integrante hace `git pull` y ejecuta **solo el script nuevo**
   (o vuelve a correr `crear_base.ps1` si no le importa perder sus datos de prueba).

## Reglas que ya protege la base

- Un doctor no puede tener dos citas que se crucen; un paciente tampoco.
- La cita debe caer dentro del horario de atención del doctor y fuera de sus bloqueos.
- No se pasa del límite diario de citas del doctor (`max_citas_dia`).
- Solo agenda un paciente con registro **APROBADO** por Recepción.
- Una cita **CANCELADA** libera su horario; una **NO_ASISTIO** (perdida) no lo libera.
- Estados válidos: `PROGRAMADA → (CONFIRMADA) → EN_ESPERA → EN_CURSO → FINALIZADA`,
  y `PROGRAMADA/CONFIRMADA → CANCELADA | NO_ASISTIO`. Al pasar a `EN_ESPERA` se guarda la hora de llegada.
- Cancelar exige motivo; máximo 2 reprogramaciones.
- Solo las citas virtuales llevan enlace (proveedor `JAAS`).
- La consulta solo se registra en una cita `EN_CURSO`; máximo una receta por consulta.
- Un paciente menor de edad exige los datos y el DUI de su responsable.

La regla de «cancelar o reprogramar solo hasta 2 horas antes» la valida el **backend**,
porque depende de la hora en que el usuario hace la acción.

## Lo que NO se sube

- Contraseñas o cadenas de conexión reales (van en `appsettings.Development.json`, que está en `.gitignore`).
- Respaldos `.backup`, `.dump` o `.sql` con datos.
- Datos reales de pacientes.
