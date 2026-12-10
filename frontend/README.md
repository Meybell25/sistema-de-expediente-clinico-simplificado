# frontend

Interfaz web (HTML, CSS y JavaScript con FullCalendar) que consume la API REST de `src/SaludPro.Api`
con token JWT. Las carpetas siguen los grupos de vistas del prototipo en Figma (25 vistas):

| Carpeta | Vistas |
|---|---|
| `publico/` | 4 vistas públicas: iniciar sesión, registrarse, recuperar cuenta, restablecer contraseña |
| `paciente/` | 7 vistas del portal del paciente (inicio, agendar cita, mis citas, mis recetas, historial…) |
| `doctor/` | 6 vistas del portal del doctor (agenda, atender, historial, emitir receta…) |
| `recepcion/` | 3 vistas del panel de recepción (aprobar registros, llegadas, agendar en nombre del paciente) |
| `admin/` | 5 vistas del panel del administrador |
| `assets/` | `css/` (paleta de colores del documento), `js/` (llamadas a la API, FullCalendar), `img/` |
