# Tutorial rápido: Primeros pasos en FrameLimiterV

> **Vista general.** Aquí tienes lo mínimo para sumar tu primer juego, darle permiso a macOS y empezar a limitar FPS en 1 minuto. Si quieres entender cómo funciona el *wrapper*, las firmas de seguridad, Steam Overlay o el modo edición de la biblioteca, pasa a [`01-biblioteca-steam-y-wrapper.md`](../02-guias-detalladas/01-biblioteca-steam-y-wrapper.md).

---

## Dónde está en la app

- **Biblioteca:** primera pestaña de la barra lateral izquierda. Muestra tus juegos en grilla (en gris cuando están detenidos; a color y con borde verde `ACTIVO · XX FPS` cuando están corriendo).
- **Importar Steam:** última pestaña de la barra lateral. Escanea automáticamente tus carpetas de Steam (incluida la lectura de `libraryfolders.vdf` para discos externos) buscando juegos compatibles (`arm64`, `x86_64` y universales).

---

## Opciones principales

| Botón / Control | Qué hace | Cuándo usarlo |
| :--- | :--- | :--- |
| **`+ Agregar`** o arrastrar `.app` | Suma un juego (o una carpeta con juegos) a **Biblioteca**. | Para juegos de Steam o apps sueltas en `/Applications`. |
| **Importar Steam** → **`Escanear`** | Lista todos los juegos compatibles que tienes en Steam. | La primera vez para importar varios juegos de golpe. |
| **Switch `Limitador activo`** (en la ficha) | Instala o quita el limitador dentro del juego. | Una sola vez por juego (y si Steam lo actualiza). |
| **`▶ Jugar` / `Enfocar`** | Abre el juego (o lo trae al frente si ya corre) y oculta la ventana. | Para lanzar directo desde `FrameLimiterV` (también puedes abrirlo desde Steam). |
| **`− Quitar`** (arriba a la derecha) | Activa la **`×`** en cada tarjeta para quitarla de la lista. | Para limpiar juegos de tu biblioteca y desinstalar su *wrapper*. |

---

## Cómo empezar en 1 minuto

1. **Agrega tu juego:** arrastra el `.app` sobre **Biblioteca**, usa **`+ Agregar`**, o entra a **Importar Steam → `Escanear` → `Importar seleccionados`**.
2. **Entra al juego y actívalo:** haz clic en la tarjeta del juego y enciende el switch **`Limitador activo`** arriba a la derecha.
3. **Acepta el permiso si macOS lo pide:** si aparece el banner ámbar o una alerta de **`Administración de apps`**, haz clic en **`Abrir Privacidad y seguridad`**, abre **Ajustes del Sistema → Privacidad y seguridad → Administración de apps** y activa **`FrameLimiterV`** (si ya aparece activado, desactívalo y vuélvelo a activar). *Ruta basada en **macOS 27**; en versiones anteriores conserva el mismo nombre dentro de Privacidad y seguridad.* Luego vuelve a encender el switch.
4. **Juega:** pulsa **`▶ Jugar`** (o ábrelo normal desde Steam). En la barra superior de macOS verás los FPS en tiempo real mientras juegas.

> Si acabas de cambiar un ajuste en la ficha del juego, el control se pone **rojo durante 2 segundos** para evitar toques accidentales repetidos.

---

## Siguientes pasos

- ¿Quieres saber qué hace exactamente el *wrapper*, qué significa `Hardened Runtime`, cómo funciona con Steam Overlay o cómo quitar juegos?
  → Lee [`01-biblioteca-steam-y-wrapper.md`](../02-guias-detalladas/01-biblioteca-steam-y-wrapper.md).
- ¿Ya tienes el juego funcionando y quieres ajustar FPS y Segundo plano?
  → Sigue con [`02-fps-y-segundo-plano.md`](./02-fps-y-segundo-plano.md).
- Volver al índice general → [`README.md`](../README.md).
