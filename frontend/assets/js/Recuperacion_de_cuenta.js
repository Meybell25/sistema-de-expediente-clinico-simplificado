const form = document.getElementById("form-recuperar");
const inputCorreo = document.getElementById("correo");
const btnEnviar = document.getElementById("btn-enviar");
const mensaje = document.getElementById("mensaje-confirmacion");

form.addEventListener("submit", async (e) => {
  e.preventDefault();

  const correo = inputCorreo.value.trim();
  if (!correo) return;

  btnEnviar.disabled = true;
  btnEnviar.textContent = "Enviando...";

  try {
    //cuando se tenga la logica del backend, se puede descomentar el fetch para enviar la solicitud de recuperación de cuenta al servidor
    /*
    await fetch("/api/recuperar-cuenta", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ correo }),
    });
    */

    // Por seguridad, siempre se muestra el mismo mensaje exista o no el correo
    mensaje.hidden = false;
    form.reset();
  } catch (error) {
    // Aunque falle la consulta o el correo no exista, no se revela si está registrado
    mensaje.hidden = false;
  } finally {
    btnEnviar.disabled = false;
    btnEnviar.textContent = "Enviar enlace";
  }
});