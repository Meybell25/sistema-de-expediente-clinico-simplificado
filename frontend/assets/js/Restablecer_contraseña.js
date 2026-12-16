  // Mostrar / ocultar cada contraseña de forma independiente
      document.querySelectorAll(".btn-ver").forEach((boton) => {
        boton.addEventListener("click", () => {
          const input = boton.previousElementSibling;
          const esOculta = input.type === "password";
          input.type = esOculta ? "text" : "password";
          boton.textContent = esOculta ? "Ocultar" : "Ver";
        });
      });

      // Validar que ambas contraseñas coincidan
      const form = document.getElementById("form-reset");
      const pass1 = document.getElementById("nueva_contrasena");
      const pass2 = document.getElementById("confirmar_contrasena");
      const errorMsg = document.getElementById("mensaje-error");

      function validarCoincidencia() {
        if (pass2.value && pass1.value !== pass2.value) {
          errorMsg.textContent = "Las contraseñas no coinciden.";
          pass2.parentElement.classList.add("campo-error");
          return false;
        } else {
          errorMsg.textContent = "";
          pass2.parentElement.classList.remove("campo-error");
          return true;
        }
      }

      pass1.addEventListener("input", validarCoincidencia);
      pass2.addEventListener("input", validarCoincidencia);

      form.addEventListener("submit", (e) => {
        if (!validarCoincidencia()) {
          e.preventDefault();
          pass2.focus();
        }
      });