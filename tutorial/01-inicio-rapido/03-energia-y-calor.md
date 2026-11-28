# Tutorial rápido: Cómo usar Energía y Calor en FrameLimiterV

> **Vista general.** Aquí tienes lo esencial para activar el ahorro de batería al desenchufar tu MacBook y proteger tu Mac cuando levanta temperatura. Si quieres ver las reglas exactas de prioridad, los escalones de FPS y los casos especiales, pasa a [`03-energia-calor-y-prioridades.md`](../02-guias-detalladas/03-energia-calor-y-prioridades.md).

---

## Dónde está en la app

- **Controles globales:** en la barra lateral izquierda, dentro de **Energía y Calor** (entre **Atajos** y **Temas**).
- **Límite por juego en batería:** dentro de **Biblioteca → [tu juego]**, en la tarjeta **En batería** (abajo a la derecha).

En **Energía y Calor** también ves una tarjeta inferior (**PRIORIDAD Y ESTADO EFECTIVO**) que te muestra en vivo si hay alguna intervención activa (`⚡ Modo Batería activo` o `🔥 Protección Térmica interviniendo`).

---

## Qué hace cada opción

| Opción | Qué hace | Requisito clave | Cuándo conviene |
| :--- | :--- | :--- | :--- |
| **Modo Batería Automático** | Baja los FPS del juego apenas desenchufas el cargador y los restaura al enchufar. | Activar el switch global **y** elegir un tope distinto de `Igual` dentro del juego (`30`, `20` o `15`). | Cuando juegas desconectado y quieres estirar la batería. |
| **Protección Térmica** | Baja un escalón de FPS si macOS detecta temperatura **`Alta`** o **`Crítica`** y muestra `🔥 XX FPS` en la barra superior. | Encender el switch en **Energía y Calor** (es global, no requiere ajuste por juego). | En sesiones largas o en portátiles sin ventilador para evitar *throttling* brusco. |

---

## Cómo activarlo en 1 minuto

### Para ahorrar batería al desenchufar
1. Entra a **Energía y Calor** y enciende **Modo Batería Automático**.
2. Abre **Biblioteca** y entra a la ficha del juego que quieras limitar.
3. En la tarjeta **En batería**, enciende el switch (o pulsa directamente **`30`**, **`20`** o **`15`**).
4. Listo: cuando desenchufes el cargador, verás que el límite baja solo.

> Si dejas la tarjeta **En batería** de un juego en **`Igual`**, ese juego no cambiará de FPS al desenchufar aunque el switch maestro esté encendido.

### Para proteger la Mac del calor
1. Entra a **Energía y Calor**.
2. Enciende **Protección Térmica**.
3. No hace falta configurar nada por juego: si el equipo se calienta (`Alta` o `Crítica`), `FrameLimiterV` baja un escalón solo y lo restaura al enfriar.

---

## Siguientes pasos

- ¿Quieres ver la tabla de escalones (`60 → 30 → 20 → 15`), el orden de prioridad con **Segundo plano** y **Atajos**, o qué pasa si cambias FPS a mano?
  → Lee [`03-energia-calor-y-prioridades.md`](../02-guias-detalladas/03-energia-calor-y-prioridades.md).
- ¿Quieres volver al índice general de toda la app?
  → Vuelve a [`README.md`](../README.md).
