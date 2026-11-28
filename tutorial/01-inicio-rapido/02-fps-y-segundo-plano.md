# Tutorial rápido: Límites de FPS, Segundo plano y Metal HUD

> **Vista general.** Aquí tienes lo esencial para fijar los FPS de un juego, ahorrar energía cuando cambias de ventana y activar el indicador de Metal. Si quieres entender qué valores evitan tirones (*judder*), cuándo elegir `5` vs `1 FPS` en segundo plano o cómo leer `Diagnóstico`, pasa a [`02-fps-fluidez-y-diagnostico.md`](../02-guias-detalladas/02-fps-fluidez-y-diagnostico.md).

---

## Dónde está en la app

Entra a **Biblioteca** y haz clic sobre cualquier juego para abrir su **ficha de detalle**. Ahí verás:
- **Límite de FPS:** botonera `Off · 60 · 30 · 20 · 15` y campo `Custom`.
- **Tarjetas paralelas:** **Segundo plano** (con la píldora `⚡ En vivo`) y **En batería**.
- **Barra inferior:** chip de **Atajo**, switch **Metal HUD** (con píldora `⚠ Reiniciar`) y botón **Diagnóstico**.

---

## Opciones principales

| Opción | Qué hace | ¿Aplica en vivo? | Cuándo usarla |
| :--- | :--- | :--- | :--- |
| **`Off · 60 · 30 · 20 · 15`** | Fija el tope de FPS mientras juegas. `Off` quita el límite sin desinstalar el *wrapper*. | **Sí** | Para elegir al instante entre fluidez o menos calor. |
| **`Custom` + flechas** | Permite escribir un valor puntual (ej. `40`, `45` o `120`) y muestra si es fluido para los Hz de tu pantalla. | **Sí** | Si quieres un punto intermedio fuera de los presets. |
| **Segundo plano (`10 · 5 · 1 FPS`)** | Baja los FPS automáticamente al minimizar el juego o cambiar de escritorio. | **Sí (`⚡ En vivo`)** | Dejalo encendido siempre para que la Mac no trabaje de más en pausa. |
| **Metal HUD** | Muestra el contador oficial de rendimiento de Apple sobre juegos `Metal`. | **Al reiniciar (`⚠ Reiniciar`)** | Cuando quieres medir FPS reales, frametime y uso de GPU. |

---

## Cómo configurarlo en 1 minuto

1. Abre la ficha del juego en **Biblioteca** y elige un preset (**`60`**, **`30`**, **`20`** o **`15`**).
   - Si usas `Custom`, escribe el número y pulsa `Enter` (o haz clic afuera) para aplicarlo.
   - Si aparece la píldora verde **`XX Hz Fluido`** (`60 Hz Fluido`, `120 Hz Fluido`, etc.), el ritmo de cuadros divide exactamente la frecuencia de tu pantalla.
2. Deja activado **Segundo plano** en **`10`** (o bajalo a **`5`** / **`1 FPS`** si sueles dejar el juego minimizado mucho rato).
3. Si quieres ver métricas de rendimiento en juegos `Metal`, activa **Metal HUD** antes de tocar **`▶ Jugar`** (en juegos `OpenGL` figura deshabilitado como `Metal HUD (No disponible en OpenGL)`).

---

## Siguientes pasos

- ¿Quieres saber por qué ciertos valores marcan `Posible judder (XX Hz)`, cuándo conviene `5` vs `1 FPS` en segundo plano o cómo leer `Diagnóstico`?
  → Lee [`02-fps-fluidez-y-diagnostico.md`](../02-guias-detalladas/02-fps-fluidez-y-diagnostico.md).
- ¿Quieres automatizar límites según batería o calor?
  → Sigue con [`03-energia-y-calor.md`](./03-energia-y-calor.md).
- Volver al índice general → [`README.md`](../README.md).
