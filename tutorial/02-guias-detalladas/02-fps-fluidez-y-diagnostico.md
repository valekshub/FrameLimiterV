# Guía detallada: FPS, fluidez según tu monitor, Segundo plano y Diagnóstico

> **Manual complementario.** Si solo quieres elegir un límite de FPS y activar Segundo plano, mira [`02-fps-y-segundo-plano.md`](../01-inicio-rapido/02-fps-y-segundo-plano.md). En esta guía ves por qué ciertos FPS se ven más fluidos que otros según la tasa de refresco de tu pantalla, cómo ajustar Segundo plano sin romper audio o descargas, cuándo aplica `Metal HUD` y cómo leer la ventana de `Diagnóstico`.

---

## 1. Cómo funcionan los límites de FPS y la fluidez según los Hz

Cada vez que cambias un preset o confirmás un valor en `Custom`, `FrameLimiterV` guarda tu perfil en `~/.framelimiter/games.json` y `~/.framelimiter/configs/` y, si el juego está abierto, actualiza `~/.framelimiter.fps` al instante (en menos de un segundo ves el cambio reflejado).

### Por qué aparece `XX Hz Fluido` vs `Posible judder (XX Hz)`
`FrameLimiterV` consulta la frecuencia real de tu pantalla actual (por ejemplo **60 Hz**, **120 Hz** en pantallas ProMotion o la frecuencia de un monitor externo). Cuando el límite de FPS divide exactamente esa frecuencia (`refreshHz % FPS == 0`), cada cuadro dura un número exacto de refrescos y el movimiento se percibe parejo:

| Límite de FPS | En pantalla de 60 Hz | En pantalla de 120 Hz | Sensación en pantalla |
| :--- | :--- | :--- | :--- |
| **`60`, `30`, `20`, `15`, `12`, `10`** | **`60 Hz Fluido`** (verde) | **`120 Hz Fluido`** (verde) | Cada frame se repite un número exacto de veces. Ritmo uniforme. |
| **`40`, `24`, `120`** | `40` y `24` marcan **`Posible judder (60 Hz)`** (ámbar) | **`120 Hz Fluido`** (verde) | A 120 Hz, 40 FPS repite cada frame 3 veces exactas; a 60 Hz no divide exacto. |
| **Otros valores (ej. `45`, `50`)** | **`Posible judder (60 Hz)`** | **`Posible judder (120 Hz)`** | Algunos frames duran más que otros y puede notarse un leve tirón visual en paneos de cámara. |

- **Tip práctico:** si `60 FPS` calienta demasiado y quieres bajar carga en una pantalla de 60 Hz, `30 FPS` (`60 Hz Fluido`) suele verse más limpio que `45 FPS` (`Posible judder`); en paneles de **120 Hz**, `40 FPS` es un excelente punto intermedio sin *judder*.
- **Cómo pausar el límite sin cerrar el juego:** pulsa **`Off`** en **Límite de FPS** (o desde el menú de la barra superior). El juego sigue corriendo sin tope de FPS sin tener que apagar el switch `Limitador activo`.

---

## 2. Reglas de Segundo plano (`10 · 5 · 1 FPS`) y `Metal HUD`

### Cómo detecta el segundo plano
El motor inyectado dentro del juego detecta automáticamente cuando la ventana pierde el foco, se minimiza o queda oculta en otro escritorio (*Space*). En ese momento aplica el valor de **Segundo plano** vía `~/.framelimiter.bgfps` (`⚡ En vivo`) y deja respirar al procesador. Al volver a traer el juego al frente, recupera al instante tu límite normal.

### Cuándo elegir `10`, `5` o `1 FPS`

| Valor | Cuándo conviene | Precaución |
| :--- | :--- | :--- |
| **`10 FPS`** *(por defecto)* | Juegos con menús animados, música o transiciones donde cambias rápido de ventana (`⌘⇥`). | Consumo mínimo con respuesta casi instantánea al volver. |
| **`5 FPS`** | Pausas largas mientras miras guías, Discord o navegador al lado. | Balance ideal entre ahorro extremo y UI responsiva al regresar. |
| **`1 FPS`** | Dejar un juego abierto en otro escritorio para no perder sesión o cola de espera. | Algunos motores muy sensibles pueden tardar 1 segundo extra en reaccionar al volver o pausar timers internos. |

> Si apagas el switch **Segundo plano**, el juego mantiene su límite normal incluso minimizado (`bgfps=0`).

### Reglas de `Metal HUD`
- Solo funciona en juegos cuyo motor gráfico es **`Metal`** (`Metal · arm64` / `x86_64` / `universal`). En títulos `OpenGL`, el control queda deshabilitado con la etiqueta **`Metal HUD (No disponible en OpenGL)`**.
- Lleva la píldora **`⚠ Reiniciar`** porque macOS lee la variable `MTL_HUD_ENABLED` al arrancar el proceso: si activas o desactivas **Metal HUD** con el juego ya abierto, aparece el aviso ámbar `↻ Se aplicará al reiniciar el juego...`.

---

## 3. Cómo usar e interpretar `Diagnóstico`

El botón **`Diagnóstico`** (abajo a la derecha en la ficha del juego) abre un resumen técnico en tiempo real útil para confirmar que todo está funcionando bien:

| Línea en `Diagnóstico` | Qué te confirma |
| :--- | :--- |
| **`Bundle:`** | Ruta exacta del `.app` registrado en tu biblioteca. |
| **`API / Arch:`** | Motor detectado (`Metal` u `OpenGL`) y arquitectura (`arm64`, `x86_64` o `universal`). |
| **`Steam AppID:`** | ID de Steam detectado para lanzar con Overlay, o `N/A (independiente)`. |
| **`Firma / Wrapper:`** | Estado de firma (`ok`, `hardened`, `restricted`) y si el *wrapper* está `Instalado` o `No instalado`. |
| **`Perfil .conf:`** | Nombre del archivo `<hash>.conf` en `~/.framelimiter/configs/`. |
| **`En vivo:`** | Si el juego corre: `PID`, backend activo (`metal`/`opengl`), FPS medidos, objetivo actual y `bg`. Si está cerrado: `Proceso detenido`. |

Desde ese mismo popover puedes tocar **`Abrir ~/.framelimiter.log`** para ver el historial de carga de la librería, la arquitectura cargada, la superficie gráfica principal elegida y los cambios de FPS en vivo.

---

## 4. Problemas frecuentes de esta sección

- **«Cambié `Custom` y no se aplicó»:** después de escribir el número, pulsa `Enter` o haz clic fuera del campo; el cambio solo se guarda al confirmar (y mientras esté en **rojo durante 2 segundos**, espera a que termine el cooldown).
- **«Encendí Metal HUD y no aparece en el juego»:** verifica que el juego sea `Metal` y ciérralo y vuélvelo a abrir (no aplica en caliente).
- **«En el juego tengo menos FPS que el límite que puse»:** `FrameLimiterV` pone un *techo máximo*, no fuerza al juego a rendir más si el hardware no llega; además, revisa en **Energía y Calor** si no está interviniendo **Modo Batería** o **Protección Térmica**.

---

## Enlaces relacionados

- [`02-fps-y-segundo-plano.md`](../01-inicio-rapido/02-fps-y-segundo-plano.md) — Resumen rápido de presets, Segundo plano y Metal HUD.
- [`03-energia-calor-y-prioridades.md`](./03-energia-calor-y-prioridades.md) — Cómo interactúan Segundo plano, Batería y Calor.
- [`06-solucion-de-problemas.md`](./06-solucion-de-problemas.md) — Permisos, firmas y lectura avanzada de errores.
- [`README.md`](../README.md) — Índice general de `FrameLimiterV`.
