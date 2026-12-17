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

// 2. Lógica de fecha de nacimiento, edad, menor de edad y DUI
const checkMenor = document.getElementById("es_menor");
const panelResponsable = document.getElementById("datos-responsable");
const camposResponsable = panelResponsable.querySelectorAll("input, select");
const inputDuiPaciente = document.getElementById("dui");
const inputFechaNac = document.getElementById("fecha_nacimiento");

// Establecer la fecha máxima en el selector de fecha como HOY (evita fechas futuras)
const hoy = new Date();
const fechaHoyISO = [
  hoy.getFullYear(),
  String(hoy.getMonth() + 1).padStart(2, "0"),
  String(hoy.getDate()).padStart(2, "0"),
].join("-");

if (inputFechaNac) {
  inputFechaNac.max = fechaHoyISO;
}

// Calcula la edad exacta en años (retorna null si no hay fecha válida)
function calcularEdad(fechaStr) {
  if (!fechaStr) return null;
  const [anio, mes, dia] = fechaStr.split("-").map(Number);
  const nacimiento = new Date(anio, mes - 1, dia);
  const actual = new Date();

  let edad = actual.getFullYear() - nacimiento.getFullYear();
  const diferenciaMes = actual.getMonth() - nacimiento.getMonth();

  if (
    diferenciaMes < 0 ||
    (diferenciaMes === 0 && actual.getDate() < nacimiento.getDate())
  ) {
    edad--;
  }
  return edad;
}

// Aplica los cambios visuales y de validación según si es menor o no
function aplicarEstadoMenor(esMenor) {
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
    if (esMenor) {
      inputDuiPaciente.value = "";
    }
    inputDuiPaciente.placeholder = esMenor
      ? "No aplica (menor de edad)"
      : "DUI (00000000-0)";
    inputDuiPaciente.parentElement.classList.toggle("campo-deshabilitado", esMenor);
    inputDuiPaciente.parentElement.classList.remove("campo-error");
  }
}

// Cuando cambia el checkbox manualmente
checkMenor.addEventListener("change", () => {
  // Si ya ingresó una fecha de nacimiento, respetamos lo que diga la edad real
  if (inputFechaNac && inputFechaNac.value) {
    const edad = calcularEdad(inputFechaNac.value);
    if (edad !== null && edad < 18 && !checkMenor.checked) {
      checkMenor.checked = true;
      errorMsg.textContent =
        "Según tu fecha de nacimiento eres menor de 18 años; no puedes ingresar DUI.";
      return;
    }
    if (edad !== null && edad >= 18 && checkMenor.checked) {
      checkMenor.checked = false;
      errorMsg.textContent =
        "Según tu fecha de nacimiento eres mayor de edad; debes ingresar tu DUI.";
      return;
    }
  }
  aplicarEstadoMenor(checkMenor.checked);
});

// Cuando cambia la fecha de nacimiento, sincronizar automáticamente
if (inputFechaNac) {
  inputFechaNac.addEventListener("input", () => {
    errorMsg.textContent = "";
    inputFechaNac.parentElement.classList.remove("campo-error");

    const valor = inputFechaNac.value;
    if (!valor) return;

    if (valor > fechaHoyISO) {
      inputFechaNac.parentElement.classList.add("campo-error");
      errorMsg.textContent = "La fecha de nacimiento no puede ser futura.";
      return;
    }

    const edad = calcularEdad(valor);
    if (edad !== null && edad > 120) {
      inputFechaNac.parentElement.classList.add("campo-error");
      errorMsg.textContent = "Ingresa una fecha de nacimiento válida.";
      return;
    }

    const esMenorPorEdad = edad < 18;
    checkMenor.checked = esMenorPorEdad;
    checkMenor.disabled = true; // Se bloquea para que coincida con la fecha ingresada
    aplicarEstadoMenor(esMenorPorEdad);
  });
}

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

  // Validaciones personalizadas del Paso 2 (Datos personales)
  if (indexPaso === 1 && inputFechaNac) {
    const valorFecha = inputFechaNac.value;
    if (valorFecha > fechaHoyISO) {
      errorMsg.textContent = "La fecha de nacimiento no puede ser futura.";
      inputFechaNac.parentElement.classList.add("campo-error");
      inputFechaNac.focus();
      return false;
    }

    const edad = calcularEdad(valorFecha);
    if (edad === null || edad < 0 || edad > 120) {
      errorMsg.textContent = "Ingresa una fecha de nacimiento válida.";
      inputFechaNac.parentElement.classList.add("campo-error");
      inputFechaNac.focus();
      return false;
    }

    // Validar que si es menor, tenga los datos del responsable y no DUI
    if (edad < 18) {
      checkMenor.checked = true;
      aplicarEstadoMenor(true);
    } else if (inputDuiPaciente && inputDuiPaciente.value.length !== 10) {
      errorMsg.textContent = "Ingresa un DUI válido (00000000-0).";
      inputDuiPaciente.parentElement.classList.add("campo-error");
      inputDuiPaciente.focus();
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

  // Habilitar temporalmente checkMenor si necesitas enviar su valor en FormData
  checkMenor.disabled = false;

  // Aquí se enviarían los datos al servidor
  // const datos = new FormData(formRegistro);

  formRegistro.hidden = true;
  document.querySelector(".ayuda").hidden = true;
  estadoExito.hidden = false;
});

// Inicializar vista
actualizarVistaPaso();

// 6. Términos y política de privacidad
const dlgLegal = document.getElementById("dlg-legal");

document.querySelectorAll(".enlace-legal").forEach((boton) => {
  boton.addEventListener("click", () => {
    dlgLegal.showModal();
    document.getElementById(boton.dataset.ir).scrollIntoView({ block: "start" });
  });
});

document.getElementById("legal-cerrar").addEventListener("click", () => dlgLegal.close());

document.getElementById("legal-aceptar").addEventListener("click", () => {
  document.getElementById("acepto").checked = true;
  errorMsg.textContent = "";
  dlgLegal.close();
});