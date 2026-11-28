# Guía detallada: Biblioteca, Importar Steam y el wrapper

> **Manual complementario.** Si solo quieres sumar tu primer juego y empezar a jugar, mira [`01-primeros-pasos.md`](../01-inicio-rapido/01-primeros-pasos.md). En esta guía ves cómo agrega juegos `FrameLimiterV`, qué modifica exactamente al activar el switch, cómo convive con Steam Overlay y qué significan los estados de firma y bloqueo.

---

## 1. Cómo funciona la Biblioteca y el *wrapper*

`FrameLimiterV.app` guarda tu biblioteca en `~/.framelimiter/games.json` y un perfil por cada juego en `~/.framelimiter/configs/`.

### Qué pasa cuando agregas un juego
- **Escaneo compatible (`arm64` / `x86_64` / `universal`):** al agregar un `.app` (o una carpeta), la app inspecciona el binario para detectar su arquitectura (`arm64`, `x86_64` o `universal`), API gráfica (`Metal` u `OpenGL`), estado de firma y `Steam AppID`.
- **Accesos directos de Steam:** si arrastras un acceso directo de Steam desde `~/Applications` (que internamente solo abre `steam://run/<AppID>`), `FrameLimiterV` lee el manifiesto `.acf` de Steam (en la carpeta principal o en bibliotecas externas de `libraryfolders.vdf`) y resuelve automáticamente el `.app` real dentro de `steamapps/common`.
- **Tarjetas en la grilla:**
  - **Detenido:** ícono en escala de grises con píldora `Metal · ON/OFF` u `OpenGL · ON/OFF`.
  - **En ejecución:** tarjeta a color con borde verde y badge superior **`ACTIVO · XX FPS`**.

### Qué hace el switch `Limitador activo` al encenderse
Cuando activas el switch dentro de la ficha del juego:
1. Copia la librería universal del limitador a `~/.framelimiter/frame_limiter.dylib`.
2. Dentro del `.app` del juego, resguarda el ejecutable original como `<ejecutable>.real` y coloca un lanzador liviano (`fl_wrapper`) en su lugar.
3. No modifica tus partidas guardadas, recursos gráficos ni archivos de Steam.
4. Al apagar el switch (o quitar el juego en modo edición), restaura `<ejecutable>.real` a su nombre original.

> Si el juego **ya estaba abierto** cuando encendiste o apagaste el switch, la ficha muestra `↻ Se aplicará al reiniciar el juego` (conviene cerrarlo y volverlo a abrir para que cargue o descargue el *wrapper*).

---

## 2. Permisos, firmas y reglas de seguridad

### Permiso «Administración de apps»
macOS Ventura/Sonoma/Sequoia y versiones recientes protegen la carpeta interna de los `.app` contra cambios de otras aplicaciones. Si al activar el switch falta este permiso:
- Aparece el diálogo **«Falta el permiso Administración de apps»**.
- Haz clic en **`Abrir Ajustes de Privacidad`**, habilitá `FrameLimiterV` en *Ajustes del Sistema → Privacidad y seguridad → Administración de apps* y reintenta.

### Qué significa cada etiqueta de firma en la ficha

| Etiqueta en la ficha | Qué significa | Qué tienes que hacer |
| :--- | :--- | :--- |
| **`Limitador y firma: Listo (OK)`** | El juego permite inyección sin re-firmar (o ya está listo). | Nada: activas y juegas normalmente. |
| **`Requiere re-firma local al activar (Hardened Runtime)`** | El juego usa protección *Hardened Runtime* sin permiso de variables `DYLD`. | Al activar el switch, la app te pide confirmar **`Re-firmar y activar`** (*ad-hoc*). **No lo hagas en multijugador con *anti-cheat*.** |
| **`Firma: Restringido (__RESTRICT — no inyectable)`** | El ejecutable tiene segmento `__RESTRICT` y macOS bloquea la inyección. | El switch queda deshabilitado; ese título no es compatible con este método. |

> **Advertencia sobre *anti-cheat*:** no actives ni re-firmes juegos multijugador con sistemas *anti-cheat* activos (como VAC, Easy Anti-Cheat o BattlEye); modificar la firma o inyectar librerías puede disparar bloqueos o baneos.

### Bloqueo de seguridad de 2 segundos (*cooldown*)
Cada vez que pulsas el switch, un preset o cualquier toggle dentro de la ficha del juego, ese control pasa a color **rojo durante 2 segundos** antes de aceptar otro toque. Sirve para evitar cambios repetidos accidentales mientras se escribe la configuración en disco.

---

## 3. Flujos paso a paso

### Opción 1 · Importar varios juegos de Steam de una vez
1. Entra a **Importar Steam** en la barra lateral.
2. Pulsa **`Escanear`** para buscar ejecutables compatibles (`arm64`, `x86_64` o `universal`) en tu carpeta principal de Steam y en discos externos registrados en `libraryfolders.vdf` que todavía no estén en tu biblioteca.
3. Deja marcados los que quieras (o usa **`Marcar todos`**) y pulsa **`Importar seleccionados`**.
4. Luego entra a cada juego y activa su switch `Limitador activo` la primera vez.

### Opción 2 · Arrastrar y soltar o usar `+ Agregar`
1. En **Biblioteca**, arrastra uno o varios `.app` (o una carpeta completa que los contenga) sobre la ventana, o pulsa **`+ Agregar`**.
2. Si una carpeta tiene varios `.app`, la app te deja elegir cuáles sumar.

### Opción 3 · Lanzar juegos y usar la barra de menú
- **Desde la app (`▶ Jugar`):** prepara el perfil (incluyendo Batería/Calor si están activos), lanza el juego vía Steam si tiene `AppID` (o directo si es independiente) y oculta la ventana de `FrameLimiterV`. Si ya está corriendo, el botón cambia a **`Enfocar`**.
- **Desde Steam directo:** funciona igual y conserva **Steam Overlay (`Mayús + Tab`)** y logros, porque `fl_wrapper` concatena nuestra librería junto con `gameoverlayrenderer.dylib` de Steam.
- **Desde la barra superior (`FL` / `XX FPS`):** sin abrir la ventana principal puedes cambiar FPS al vuelo, activar/desactivar **Segundo plano**, **`Enfocar juego`** o **`Abrir configuración de <Juego>`**.

### Quitar juegos de la biblioteca
1. En **Biblioteca**, pulsa **`− Quitar`** arriba a la derecha (el botón se vuelve rojo con texto **`Listo`**).
2. Haz clic en la **`×`** de los juegos que quieras sacar. Si tenían el *wrapper* puesto, `FrameLimiterV` también lo desinstala del `.app`.
3. Haz clic en **`Listo`** para salir del modo edición.

---

## 4. Problemas frecuentes de esta sección

- **«Steam actualizó el juego y dejó de limitar»:** la tarjeta muestra **`Desactualizado`**. Entra a la ficha y pulsa **`Reactivar`** (o acepta **`Reactivar y jugar`** al pulsar `▶ Jugar`).
- **«El juego no aparece en Importar Steam»:** verifica que el ejecutable dentro del `.app` sea un binario Mach-O válido de macOS (`arm64`, `x86_64` o `universal`) y que no tenga segmento `__RESTRICT`.
- **«Quiero editar o ver un juego que ya está corriendo desde la barra»:** haz clic en la píldora inferior de la barra lateral (`● <Juego> · XX FPS`) o elige **`Abrir configuración de <Juego>`** en el menú de la barra superior.

*(Para permisos TCC revocados al actualizar la app, juegos movidos en disco o lectura de logs, mira la guía dedicada [`06-solucion-de-problemas.md`](./06-solucion-de-problemas.md).)*

---

## Enlaces relacionados

- [`01-primeros-pasos.md`](../01-inicio-rapido/01-primeros-pasos.md) — Resumen rápido en 1 minuto.
- [`02-fps-y-segundo-plano.md`](../01-inicio-rapido/02-fps-y-segundo-plano.md) — Cómo configurar presets, `Custom` y Segundo plano.
- [`06-solucion-de-problemas.md`](./06-solucion-de-problemas.md) — Permisos, firmas, `Desactualizado`, `No encontrado` y `Diagnóstico`.
- [`README.md`](../README.md) — Índice general de `FrameLimiterV`.
