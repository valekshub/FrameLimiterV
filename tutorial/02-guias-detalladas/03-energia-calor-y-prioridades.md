# Guía detallada: Energía, Calor, prioridades y casos reales

> **Manual complementario.** Si solo quieres un repaso rápido para encender ambas opciones, mira [`03-energia-y-calor.md`](../01-inicio-rapido/03-energia-y-calor.md). En esta guía tienes las condiciones exactas de activación, los escalones térmicos, la jerarquía de prioridades y la tabla de escenarios reales.

---

## 1. Cómo funciona por dentro

Tanto **Modo Batería Automático** como **Protección Térmica** vienen **apagados por defecto** y se guardan en `~/.framelimiter/settings.json`.

Cuando alguna de las dos interviene, `FrameLimiterV` actualiza en vivo el archivo `~/.framelimiter.fps`, por lo que el límite cambia **sin cerrar ni reiniciar el juego** (por eso en la ficha del juego la tarjeta **En batería** lleva la píldora `⚡ En vivo`).

### Modo Batería Automático (funciona en dos niveles)
`FrameLimiterV` lee la fuente de alimentación y el porcentaje de carga directamente desde macOS (`IOKit`) y te muestra la píldora `Estado actual: Con batería (XX%)` o `Conectado a corriente` (en Macs de escritorio figura siempre conectado a corriente).

Para que reduzca los FPS de un juego se tienen que cumplir **las 3 condiciones a la vez**:
1. El interruptor global **Modo Batería Automático** está **ON** en **Energía y Calor**. *(Si está apagado, la ficha del juego muestra el enlace `Maestro global apagado · Activá en Energía y Calor →`.)*
2. La Mac está **usando batería** (cargador desenchufado).
3. El juego tiene un tope configurado distinto de `Igual` (`30`, `20` o `15 FPS`).

**Regla de tope mínimo:** si el juego ya tenía un límite más bajo que el de batería (por ejemplo, `15 FPS` normal y `30 FPS` en batería), mantiene el menor (`15 FPS`). Si el juego estaba en `Off` (sin límite), sí aplica el límite de batería.

### Protección Térmica (4 estados y bajada por escalones)
Observa en tiempo real el estado térmico de macOS y lo muestra en la píldora `Temperatura actual:` con 4 niveles:

| Estado en la píldora | Color | ¿Recorta FPS? | Qué hace |
| :--- | :--- | :--- | :--- |
| **Normal** | Verde | No | Mantiene tu límite normal (o el de batería). |
| **Moderada** | Amarillo | No | Avisa que el equipo empezó a entibiarse, sin recortar todavía. |
| **Alta** | Ámbar | **Sí** | Activa el recorte de un escalón y muestra `🔥 XX FPS` en la barra superior. |
| **Crítica** | Rojo | **Sí** | Mantiene el recorte térmico activo mientras siga en presión alta/crítica. |

**Escalones de bajada automática:** toma el límite objetivo actual (ya contando Batería si corresponde) y lo baja un escalón:

```text
Off (sin límite) o > 60 FPS  ──►  30 FPS
31 a 60 FPS                  ──►  30 FPS
21 a 30 FPS                  ──►  20 FPS
20 FPS o menos               ──►  15 FPS
```

Apenas macOS vuelve a **Moderada** o **Normal**, `FrameLimiterV` quita el `🔥` y restaura el límite que correspondía antes del calentamiento.

---

## 2. Jerarquía de prioridad y casos especiales

En la tarjeta **PRIORIDAD Y ESTADO EFECTIVO** de **Energía y Calor** ves la cadena exacta de decisión:

```text
1. Segundo plano  →  2. Manual / Atajo  →  3. Batería  →  4. Protección Térmica
```

### Cómo se combinan en la práctica
- **Segundo plano manda sobre todo:** si minimizas el juego o cambias de escritorio (y tienes **Segundo plano** encendido), el motor del juego aplica `10`, `5` o `1 FPS` sin importar el resto. Al volver al juego, recupera el límite de primer plano calculado por los pasos 2, 3 y 4.
- **Batería + Calor se acumulan:** si juegas a `60 FPS`, con **En batería** en `30 FPS` y desenchufas la Mac, baja a `30 FPS`. Si además sube a temperatura **`Alta`**, la **Protección Térmica** parte desde esos `30 FPS` y baja un escalón más a **`20 FPS`**.
- **Cambio manual o con atajo durante la partida:** si pulsas un preset, escribes en `Custom`, eliges FPS desde la barra superior o pulsas tu atajo (`⌥⌘L`), tu elección manual **pasa a mandar de inmediato** y apaga el recorte térmico actual (`🔥` desaparece). Las automatizaciones vuelven a reevaluar si más adelante desenchufas/enchufas, cambia la temperatura o relanzas el juego.

### Tabla rápida: «Si ocurre X → pasa Y»

| Situación | Qué hace `FrameLimiterV` |
| :--- | :--- |
| Desenchufas el cargador con un juego abierto (maestro ON + juego en `30`) | Baja en vivo a `30 FPS` al instante. |
| Volvés a enchufar el cargador | Restaura los FPS normales del juego (salvo que siga en temperatura `Alta`/`Crítica`). |
| Tienes `Modo Batería Automático` ON, pero el juego está en `Igual` | No cambia los FPS al desenchufar para ese juego. |
| Estés a `60 FPS` y la temperatura pasa de `Moderada` a `Alta` | Baja a `30 FPS` y aparece `🔥` en la barra superior y en `PRIORIDAD Y ESTADO EFECTIVO`. |
| Estés en `🔥 30 FPS` y pulsas `60` con el atajo global o el menú | Sube a `60 FPS` en el acto y quita el `🔥` hasta un próximo cambio térmico/de energía. |
| Cierras y abres el juego ya estando con batería o caliente | Aplica directamente el tope reducido desde el arranque. |

---

## 3. Recetas recomendadas

### Opción 1 · Máxima autonomía en MacBook con batería
- En la ficha del juego: **Límite de FPS** en `60`, **Segundo plano** en `5` o `1 FPS`, **En batería** en `30` (o `20` en juegos 3D exigentes).
- En **Energía y Calor**: enciende **Modo Batería Automático** y **Protección Térmica**.

### Opción 2 · Sesiones largas enchufado sin ruido de ventiladores ni *throttling*
- En la ficha del juego: **Límite de FPS** en `30 FPS` (o `20 FPS` si es un título muy pesado).
- En **Energía y Calor**: enciende **Protección Térmica** como red de seguridad por si sube la temperatura ambiente.

---

## 4. Problemas frecuentes de esta sección

- **«Desenchufé la Mac y los FPS no bajaron»:** revisa dos cosas: que **Modo Batería Automático** esté encendido en **Energía y Calor** (la ficha muestra `Automático activo · ...` en verde) y que en la tarjeta **En batería** del juego no haya quedado marcado **`Igual`**.
- **«La píldora dice Moderada y todavía no recorta»:** es el comportamiento esperado; macOS reserva el recorte para **`Alta`** y **`Crítica`**, donde empieza la presión térmica real.
- **«Me aparece `🔥` en la barra de menú pero quiero forzar 60 FPS un momento»:** pulsa tu atajo o elige `60 FPS` en el menú de la barra superior; tu cambio manual toma prioridad al instante.

---

## Enlaces relacionados

- [`03-energia-y-calor.md`](../01-inicio-rapido/03-energia-y-calor.md) — Resumen rápido para activar Energía y Calor en 1 minuto.
- [`02-fps-y-segundo-plano.md`](../01-inicio-rapido/02-fps-y-segundo-plano.md) — Cómo se combinan los límites base y el modo Segundo plano.
- [`README.md`](../README.md) — Índice general de `FrameLimiterV`.
