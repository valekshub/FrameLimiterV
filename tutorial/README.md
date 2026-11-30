# Manual de usuario de FrameLimiterV

> **Índice maestro.** Todo el tutorial está organizado en dos carpetas complementarias: **`01-inicio-rapido/`** (versión simple para resolver cada tema en 1 minuto) y **`02-guias-detalladas/`** (versión detallada con reglas internas, prioridades, recetas y solución de problemas).

`FrameLimiterV.app` limita en vivo los FPS de juegos en macOS (binario Universal `arm64` + `x86_64`, Metal y OpenGL) para bajar la temperatura de tu Mac, evitar *thermal throttling* y extender la batería sin perder Steam Overlay ni logros.

---

## Estantería de guías (Simple ↔ Detallada)

| Tema | Versión Simple (1 minuto) | Versión Detallada (a fondo) |
| :--- | :--- | :--- |
| **Primeros pasos, Biblioteca y Steam** | [`01-primeros-pasos.md`](./01-inicio-rapido/01-primeros-pasos.md) — Sumar juegos, dar permiso, activar y jugar. | [`01-biblioteca-steam-y-wrapper.md`](./02-guias-detalladas/01-biblioteca-steam-y-wrapper.md) — Cómo funciona el *wrapper*, Steam Overlay, firmas y edición. |
| **FPS, Segundo plano y Metal HUD** | [`02-fps-y-segundo-plano.md`](./01-inicio-rapido/02-fps-y-segundo-plano.md) — Presets, `Custom`, Segundo plano y `Metal HUD`. | [`02-fps-fluidez-y-diagnostico.md`](./02-guias-detalladas/02-fps-fluidez-y-diagnostico.md) — Fluidez según los Hz del monitor (*judder*), `10/5/1 FPS` y lectura de `Diagnóstico`. |
| **Energía y Calor** | [`03-energia-y-calor.md`](./01-inicio-rapido/03-energia-y-calor.md) — Activar **Modo Batería Automático** y **Protección Térmica**. | [`03-energia-calor-y-prioridades.md`](./02-guias-detalladas/03-energia-calor-y-prioridades.md) — Escalones (`60→30→20→15`), jerarquía de prioridades y tabla `Si X → Y`. |
| **Atajos de teclado** | [`04-atajos.md`](./01-inicio-rapido/04-atajos.md) — Atajo nativo `⌥⌘L` y modos `A ⇄ B` / `Ciclar`. | [`04-atajos-y-perfiles-por-juego.md`](./02-guias-detalladas/04-atajos-y-perfiles-por-juego.md) — Pares propios por juego, reglas de grabación e interacción con Calor. |
| **Temas e interfaz** | [`05-temas.md`](./01-inicio-rapido/05-temas.md) — Los 5 temas base, cambiar paleta e importar/quitar `.json`. | [`05-crear-temas-e-ia.md`](./02-guias-detalladas/05-crear-temas-e-ia.md) — Estructura `.json`, prompt listo para IA y 4 formas de instalarlos. |
| **Solución de problemas** | [`06-errores-frecuentes.md`](./01-inicio-rapido/06-errores-frecuentes.md) — Tabla rápida para `Mach-O`, `OS error 259`, `Desactualizado` y permisos. | [`06-solucion-de-problemas.md`](./02-guias-detalladas/06-solucion-de-problemas.md) — Permisos TCC, `Mach-O` / `.real`, `Desactualizado`, `No encontrado`, firmas y *anti-cheat*. |

---

## Inicio rápido en 1 minuto

1. **Agrega un juego:** arrastra el `.app` a **Biblioteca**, pulsa **`+ Agregar`** o usa **Importar Steam → `Escanear`**.
2. **Activá el limitador:** entra a la ficha del juego y enciende **`FrameLimiterV`** (si macOS pide **Administración de apps**, habilítalo en *Ajustes del Sistema → Privacidad y seguridad*).
3. **Elige un tope de FPS:** **`60`**, **`30`**, **`20`**, **`15`**, **`Off`** o **`Custom`**, y deja **Segundo plano** encendido (`10 / 5 / 1 FPS`).
4. **Juega:** pulsa **`▶ Jugar`** o ábrelo desde Steam. La barra superior muestra tus FPS en vivo (o `🔥 XX FPS` si interviene la **Protección Térmica**).

---

## Recetas rápidas recomendadas

| Objetivo | Configuración recomendada |
| :--- | :--- |
| **Máxima autonomía en batería** | `60 FPS` enchufado + **`En batería`** en `30` (o `20`) + **Segundo plano** en `5` o `1 FPS` + **Modo Batería Automático** ON. |
| **Sesión larga sin calor ni *throttling*** | `30 FPS` (o `20 FPS` en juegos pesados) + **Protección Térmica** ON en **Energía y Calor**. |
| **Juegos exigentes con cambio instantáneo** | **Atajos** ON con par `A ⇄ B` en `60 ⇄ 30 FPS` (`⌥⌘L`) para bajar en zonas pesadas sin salir del juego. |

---

## Rescate rápido de errores comunes

- **`refuse: ... is not a Mach-O binary` / `OS error 259`:** binario dañado o *wrapper* viejo tras un parche de Steam → desactiva en la app, **Verificar integridad de archivos** en Steam, abre el juego limpio y recién después reactiva ([ver mini-guía](./01-inicio-rapido/06-errores-frecuentes.md)).
- **`Desactualizado`:** Steam pisó el *wrapper* al actualizar el juego → pulsa **`Reactivar`** en la ficha del juego.
- **`No encontrado`:** moviste el `.app` → pulsa **`Reubicar...`** en el banner rojo para conservar tu perfil.
- **Permiso falla tras actualizar la app:** quita `FrameLimiterV` con `−` y vuelve a agregarlo en **Administración de apps** ([ver guía completa](./02-guias-detalladas/06-solucion-de-problemas.md)).
- **Multijugador con *anti-cheat*:** no actives ni re-firmes juegos con *anti-cheat* activo.
