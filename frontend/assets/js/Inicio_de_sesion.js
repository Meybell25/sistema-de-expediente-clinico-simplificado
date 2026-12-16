  const clave = document.getElementById("clave");
      const ver = document.getElementById("ver");
      ver.addEventListener("click", () => {
        const oculta = clave.type === "password";
        clave.type = oculta ? "text" : "password";
        ver.textContent = oculta ? "Ocultar" : "Ver";
      });