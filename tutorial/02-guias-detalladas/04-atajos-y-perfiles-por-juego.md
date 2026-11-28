# Guía detallada: Atajos globales y perfiles por juego

> **Manual complementario.** Si solo quieres encender el atajo rápido `⌥⌘L`, mira [`04-atajos.md`](../01-inicio-rapido/04-atajos.md). En esta guía tienes cómo grabar combinaciones válidas, cómo asignar pares `A ⇄ B` propios por juego, qué hace un atajo cuando Energía y Calor está activo y consejos de navegación rápida.

---

## 1. Cómo funcionan los Atajos por dentro

Los atajos globales vienen **apagados por defecto** y se guardan en `~/.framelimiter/settings.json`.

`FrameLimiterV` registra tu combinación mediante el sistema nativo **`RegisterEventHotKey`** de macOS (con respaldo automático `NSEvent`):
- Funciona dentro de juegos Metal y OpenGL a pantalla completa **sin exigir permiso de Accesibilidad**.
- En la parte superior de **Atajos** verás la píldora verde **`✓ Atajo nativo activo (sin permisos extra)`**.

### A qué juego afecta cuando pulsas el atajo
1. Si hay un juego activo corriendo con `FrameLimiterV`, cambia sus FPS en vivo (vía `~/.framelimiter.fps`) y además guarda ese nuevo límite en su perfil.
2. Si no hay ningún juego corriendo pero estás parado dentro de la ficha de un juego en **Biblioteca**, actualiza el límite guardado de ese juego.

---

## 2. Reglas al grabar una combinación y modos disponibles

### Cómo cambiar la combinación (`ATAJO RÁPIDO`)
1. Haz clic en **`Cambiar`** (o haz clic sobre las teclas dibujadas) y pulsa la nueva combinación.
2. Mientras estás grabando, `FrameLimiterV` pausa temporalmente la captura para que puedas elegir cualquier tecla sin disparar el atajo anterior.
3. Si quieres cancelar sin cambiar nada, pulsa **`Esc`**.
4. Para volver a **`⌥⌘L`**, pulsa **`Restablecer`**.

**Reglas de validación del grabador:**
- Debes incluir al menos un modificador principal: **`⌘` (Command)**, **`⌥` (Option)** o **`⌃` (Control)**. *(Usar una letra suelta o solo `⇧` muestra aviso y no se guarda.)*
- Por seguridad, se bloquean combinaciones reservadas de macOS con solo `⌘`: `⌘Q`, `⌘W`, `⌘H`, `⌘⇥` y `⌘Space`.
- Incluye un filtro anti-rebote (`0.28 s`) para que mantener la tecla apretada un instante no dispare dos cambios seguidos.

### Comparativa de modos globales

| Modo | Comportamiento | Valores disponibles |
| :--- | :--- | :--- |
| **`Alternar entre 2 límites`** | Si estás en `A`, pasa a `B`; si estás en otro valor, salta a `A`. | `60 FPS`, `30 FPS`, `20 FPS`, `15 FPS`, `Off` en cada selector (`A ⇄ B`). |
| **`Ciclar presets`** | Avanza al siguiente escalón en orden fijo. | `60 → 30 → 20 → Off` (vuelve a `60` después de `Off`). |

---

## 3. Cómo configurar un par `A ⇄ B` propio para un juego

Si un juego puntual necesita otro rango (por ejemplo, `30 ⇄ 20` para ahorrar calor mientras el resto usa `60 ⇄ 30`):

1. Entra a **Biblioteca → [tu juego]**.
2. En la barra inferior, pulsa el chip **`Atajo: ⌥⌘L (Global)`**.
3. En el popover que se abre:
   - Verifica el estado arriba (`Activo en pantalla completa.` o `Atajo global desactivado...`).
   - Enciende **`Usar par propio (A ↔ B) para este juego`**.
   - Elige tus dos límites en los selectores **`A ⇄ B`**.
4. El chip inferior pasa a mostrarse con borde azul y el par elegido, por ejemplo **`Atajo: ⌥⌘L (30↔20 (Propio))`**.

En la pestaña **Atajos**, la tarjeta resumen de abajo te lista automáticamente qué juegos tienen pares propios configurados (`Pares propios: Juego (30↔20)`), aunque el modo global esté en `Ciclar presets` (el par propio del juego siempre alterna entre su `A` y su `B`).

---

## 4. Interacción con Energía/Calor y consejos útiles

- **Qué pasa si pulsas el atajo mientras `Protección Térmica` está activa:** tu pulsación actúa como cambio manual (`Manual / Atajo`), aplica de inmediato el límite elegido y apaga el indicador `🔥` hasta un próximo cambio de temperatura, de cargador/batería o nuevo inicio del juego.
- **Consejo de navegación en la app:** pulsando **`Esc`** dentro de la ficha de un juego vuelves directo a **Biblioteca** (si tienes un popover abierto o estás grabando un atajo, el primer `Esc` cierra el popover o cancela la grabación).
- **Atajos de ventana estándar:** `⌘,` abre directo **Atajos**; `⌘W` oculta la ventana sin cerrar la app en segundo plano.

---

## 5. Problemas frecuentes de esta sección

- **«Aprieto `⌥⌘L` dentro del juego y no cambia nada»:** revisa 3 cosas en orden: (1) switch maestro en **Atajos** encendido, (2) que el juego tenga el switch **`Limitador activo`** activado (y el juego se haya reiniciado después de activarlo), y (3) que otra aplicación o el propio juego no tenga esa misma combinación reservada a nivel exclusivo (en ese caso prueba otra combinación como `⌥⌘F` o `⌃⌥L`).

---

## Enlaces relacionados

- [`04-atajos.md`](../01-inicio-rapido/04-atajos.md) — Resumen rápido para activar el atajo global en 1 minuto.
- [`03-energia-calor-y-prioridades.md`](./03-energia-calor-y-prioridades.md) — Cómo se ordenan los atajos frente a Batería y Protección Térmica.
- [`06-solucion-de-problemas.md`](./06-solucion-de-problemas.md) — Permisos TCC, firmas y lectura de `Diagnóstico`.
- [`README.md`](../README.md) — Índice general de `FrameLimiterV`.
