// 1. Mostrar / ocultar contraseña
const clave = document.getElementById("clave");
const ver = document.getElementById("ver");

if (clave && ver) {
  ver.addEventListener("click", () => {
    const oculta = clave.type === "password";
    clave.type = oculta ? "text" : "password";
    ver.textContent = oculta ? "Ocultar" : "Ver";
  });
}

// 2. Desplegar datos del responsable y bloquear DUI del paciente si es menor de edad
const checkMenor = document.getElementById("es_menor");
const panelResponsable = document.getElementById("datos-responsable");
const camposResponsable = panelResponsable.querySelectorAll("input, select");
const inputDuiPaciente = document.getElementById("dui");

checkMenor.addEventListener("change", () => {
  const esMenor = checkMenor.checked;
  panelResponsable.hidden = !esMenor;

  camposResponsable.forEach((campo) => {
    campo.required = esMenor;
    if (!esMenor) {
      campo.value = "";
      campo.parentElement.classList.remove("campo-error");
    }
  });

  if (inputDuiPaciente) {
    inputDuiPaciente.disabled = esMenor;
    inputDuiPaciente.required = !esMenor;
    inputDuiPaciente.value = "";
    inputDuiPaciente.placeholder = esMenor
      ? "No aplica (menor de edad)"
      : "DUI (00000000-0)";
    inputDuiPaciente.parentElement.classList.toggle("campo-deshabilitado", esMenor);
    inputDuiPaciente.parentElement.classList.remove("campo-error");
  }
});

// 3. Autoformato para DUI (00000000-0) y Teléfono (0000-0000)
document.querySelectorAll('input[name*="dui"]').forEach((input) => {
  input.addEventListener("input", () => {
    const nums = input.value.replace(/\D/g, "").slice(0, 9);
    input.value = nums.length > 8 ? `${nums.slice(0, 8)}-${nums.slice(8)}` : nums;
  });
});

document.querySelectorAll('input[type="tel"]').forEach((input) => {
  input.addEventListener("input", () => {
    const nums = input.value.replace(/\D/g, "").slice(0, 8);
    input.value = nums.length > 4 ? `${nums.slice(0, 4)}-${nums.slice(4)}` : nums;
  });
});

// 4. Lógica de navegación por pasos (Wizard)
const formRegistro = document.getElementById("form-registro");
const pasos = Array.from(document.querySelectorAll(".paso"));
const indicadores = Array.from(document.querySelectorAll(".paso-indicador"));
const barraRelleno = document.getElementById("progreso-relleno");
const btnAnterior = document.getElementById("btn-anterior");
const btnSiguiente = document.getElementById("btn-siguiente");
const btnEnviar = document.getElementById("btn-enviar");
const errorMsg = document.getElementById("mensaje-error");
const estadoExito = document.getElementById("estado-exito");
const inputUsuario = document.querySelector('input[name="usuario"]');

let pasoActual = 0;

function actualizarVistaPaso() {
  pasos.forEach((paso, index) => {
    paso.classList.toggle("activo", index === pasoActual);
  });

  indicadores.forEach((ind, index) => {
    ind.classList.toggle("activo", index === pasoActual);
    ind.classList.toggle("completado", index < pasoActual);
  });

  const porcentaje = ((pasoActual + 1) / pasos.length) * 100;
  barraRelleno.style.width = `${porcentaje}%`;

  btnAnterior.hidden = pasoActual === 0;
  const esUltimo = pasoActual === pasos.length - 1;
  btnSiguiente.hidden = esUltimo;
  btnEnviar.hidden = !esUltimo;

  errorMsg.textContent = "";
}

function validarPaso(indexPaso) {
  const contenedor = pasos[indexPaso];
  const campos = contenedor.querySelectorAll("input, select");
  let valido = true;

  // Limpiar errores previos en este paso
  contenedor.querySelectorAll(".campo-error").forEach((el) => {
    el.classList.remove("campo-error");
  });

  for (const campo of campos) {
    if (campo.disabled) continue;

    if (!campo.checkValidity()) {
      valido = false;
      if (campo.parentElement.classList.contains("campo")) {
        campo.parentElement.classList.add("campo-error");
      }
      errorMsg.textContent =
        campo.type === "checkbox"
          ? "Debes aceptar los términos de uso para continuar."
          : "Por favor completa todos los campos obligatorios correctamente.";
      campo.focus();
      return false;
    }
  }

  // Validaciones personalizadas del Paso 1 (Acceso)
  if (indexPaso === 0) {
    if (inputUsuario.value.includes(" ")) {
      errorMsg.textContent = "El nombre de usuario no puede contener espacios.";
      inputUsuario.parentElement.classList.add("campo-error");
      inputUsuario.focus();
      return false;
    }
    if (clave.value.length < 8) {
      errorMsg.textContent = "La contraseña debe tener al menos 8 caracteres.";
      clave.parentElement.classList.add("campo-error");
      clave.focus();
      return false;
    }
  }

  errorMsg.textContent = "";
  return valido;
}

function avanzarPaso() {
  if (pasoActual >= pasos.length - 1) return;
  if (validarPaso(pasoActual)) {
    pasoActual++;
    actualizarVistaPaso();
  }
}

function retrocederPaso() {
  if (pasoActual <= 0) return;
  pasoActual--;
  actualizarVistaPaso();
}

btnSiguiente.addEventListener("click", avanzarPaso);
btnAnterior.addEventListener("click", retrocederPaso);

// Permitir navegar con las flechas izquierda/derecha del teclado
document.addEventListener("keydown", (e) => {
  // No interferir si el usuario está escribiendo dentro de un input o usando un select
  const tag = document.activeElement.tagName;
  if (tag === "INPUT" || tag === "SELECT" || tag === "TEXTAREA") return;

  if (e.key === "ArrowRight") {
    avanzarPaso();
  } else if (e.key === "ArrowLeft") {
    retrocederPaso();
  }
});

// 5. Envío final del formulario
formRegistro.addEventListener("submit", (e) => {
  e.preventDefault();

  if (!validarPaso(pasoActual)) return;

  // Aquí se enviarían los datos al servidor
  // const datos = new FormData(formRegistro);

  formRegistro.hidden = true;
  document.querySelector(".ayuda").hidden = true;
  estadoExito.hidden = false;
});

// Inicializar vista
actualizarVistaPaso();