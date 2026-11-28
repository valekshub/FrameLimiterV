# Tutorial rápido: Cómo usar los Temas en FrameLimiterV

> **Vista general.** Aquí tienes lo esencial para cambiar la apariencia de `FrameLimiterV.app`, probar los temas incluidos o sumar los tuyos en segundos. Si quieres crear temas desde cero, pedirle uno a una IA o ver todas las opciones técnicas, pasa a [`05-crear-temas-e-ia.md`](../02-guias-detalladas/05-crear-temas-e-ia.md).

---

## Dónde está la sección Temas

En la barra lateral izquierda de `FrameLimiterV`, debajo de **Energía y Calor** y encima de **Importar Steam**, vas a encontrar la pestaña **Temas**.

Al abrirla ves una grilla de tarjetas con una vista previa en miniatura de cada paleta. El tema que estás usando aparece marcado con un borde verde y la etiqueta **`Activo`**.

---

## Los 5 temas base incluidos

`FrameLimiterV` trae 5 temas integrados de fábrica (siempre disponibles y protegidos para que nunca puedas quedarte sin colores):

| Tema | Estilo | Apariencia macOS | Ideal para |
| :--- | :--- | :--- | :--- |
| **Obsidiana** | Oscuro nativo (el original de la app) | Oscura | Uso general y sesiones nocturnas |
| **Luz de Día** | Claro equivalente a Obsidiana | Clara | Ambientes con mucha luz o de día |
| **Bosque** | Verde pino profundo y orgánico | Oscura | Descansar la vista con tonos naturales |
| **Overdrive** | Azul nocturno con acentos cian y neón | Oscura | Estética *gamer* de alto contraste |
| **Minimal** | Blanco y gris papel monocromático | Clara | Máxima simplicidad sin colores de adorno |

---

## Cambiar de tema

1. Entra a **Temas** en la barra lateral.
2. Haz clic sobre cualquiera de las tarjetas.
3. Toda la ventana, los popovers y el menú de la barra superior cambian al instante sin reiniciar la app.

Tu elección se guarda automáticamente en `~/.framelimiter/settings.json` para la próxima vez que abras `FrameLimiterV`.

---

## Sumar y quitar temas propios (resumen)

Además de los 5 temas base, puedes instalar temas en formato `.json` (hechos por ti, generados con IA o compartidos por la comunidad):

- **Importar un `.json`:** pulsa **`+ Agregar`** arriba a la derecha → **Importar archivo .json...** (o directamente **arrastra y suelta** el archivo `.json` encima de la ventana de **Temas**).
- **Crear uno a partir de una plantilla:** pulsa **`+ Agregar`** → **Crear plantilla (mi-tema-ejemplo.json)**. La app genera el archivo dentro de `~/.framelimiter/themes/` y lo muestra en Finder para que lo edites.
- **Quitar temas agregados:** pulsa **`− Quitar`** arriba a la derecha (se pone rojo como **`Listo`**) y haz clic en la **`×`** roja de los temas que quieras borrar.
  - Los 5 temas base no muestran `×` porque están protegidos.
  - Si borras el tema que tenías puesto, la app vuelve sola a **Obsidiana** sin romper nada.

---

## Siguientes pasos

- ¿Quieres crear tu propio tema, ver qué colores acepta el `.json`, copiar un **prompt listo para pedirle temas a una IA** o conocer todas las formas de instalarlos?
  → Lee [`05-crear-temas-e-ia.md`](../02-guias-detalladas/05-crear-temas-e-ia.md).
- ¿Quieres volver al resumen general de toda la app?
  → Vuelve a [`README.md`](../README.md).
