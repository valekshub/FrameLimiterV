# Guía detallada: Cómo crear temas, pedirlos a una IA e instalarlos

> **Manual complementario.** Si solo quieres un repaso rápido de cómo usar la pestaña **Temas**, mira primero [`05-temas.md`](../01-inicio-rapido/05-temas.md). En esta guía verás cómo funciona el formato `.json`, cómo pedirle temas personalizados a cualquier IA y todas las formas de instalarlos en `FrameLimiterV`.

---

## 1. Cómo funciona un tema `.json` en FrameLimiterV

Los temas adicionales viven como archivos `.json` sueltos dentro de la carpeta:

```text
~/.framelimiter/themes/
```

No necesitás tocar código ni recompilar la app: cada archivo `.json` en esa carpeta aparece automáticamente como una tarjeta nueva en la sección **Temas**.

### Estructura mínima recomendada (12 colores)

Para que crear un tema sea fácil, **no hace falta definir decenas de colores**. Con 3 campos de texto y unos 12 colores base alcanza:

```json
{
  "id": "atardecer_suave",
  "name": "Atardecer Suave",
  "subtitle": "Cálido y relajado",
  "colors": {
    "sidebar": "#19151C",
    "canvas": "#211C26",
    "card": "#2B2433",
    "cardElevated": "#352C3F",
    "border": "#463B54",
    "textPrimary": "#F7F2FA",
    "textSecondary": "#B3A6C2",
    "textMuted": "#7D708C",
    "accentBlue": "#A855F7",
    "accentGreen": "#34D399",
    "accentAmber": "#FBBF24",
    "accentRed": "#FB7185"
  }
}
```

### Qué significa cada campo

| Campo | Qué define | Notas |
| :--- | :--- | :--- |
| `id` | Identificador interno único (ej. `"mi_tema"`) | Si falta, usa el nombre del archivo. Si coincide con alguno de los 5 base (`obsidiana`, `luz_de_dia`, `bosque`, `overdrive`, `minimal`), la app le agrega `_custom` para no pisarlos. |
| `name` | Título visible en la tarjeta | Obligatorio. Mantenelo corto (1 a 3 palabras) para que no se corte. |
| `subtitle` | Descripción breve debajo del nombre | Opcional (por defecto muestra `"Tema personalizado"`). |
| `colors.sidebar` | Fondo de la barra lateral izquierda | Si no se define, se calcula desde `canvas`. |
| `colors.canvas` | Fondo principal de la ventana | Define automáticamente si la ventana usa modo claro u oscuro. |
| `colors.card` | Fondo de tarjetas y contenedores | Obligatorio al menos `canvas`, `sidebar` o `card`. |
| `colors.cardElevated` | Superficies elevadas (filas, botones secundarios) | Opcional; se calcula automáticamente si falta. |
| `colors.border` | Bordes sutiles de tarjetas y controles | Opcional; se calcula automáticamente si falta. |
| `colors.textPrimary` | Títulos y texto principal | Si falta, elige blanco o gris oscuro según el fondo. |
| `colors.textSecondary` | Subtítulos, descripciones y etiquetas | Opcional; se mezcla automáticamente desde `textPrimary`. |
| `colors.textMuted` | Textos tenues y detalles secundarios | Opcional; se mezcla automáticamente desde `textPrimary`. |
| `colors.accentBlue` | Color principal de selección, switches y presets activos | Opcional; por defecto usa azul sistema según claro/oscuro. |
| `colors.accentGreen` | Indicador de juego activo, botón `▶ Jugar` y badge `Activo` | Opcional; por defecto usa verde sistema según claro/oscuro. |
| `colors.accentAmber` | Avisos de reinicio, firma *Hardened* y estado moderado/serio | Opcional; por defecto usa ámbar sistema. |
| `colors.accentRed` | Errores, botón `Quitar` y bloqueo de 2 segundos (*cooldown*) | Opcional; por defecto usa rojo sistema. |

> **Formatos de color aceptados:** `#RRGGBB` (ej. `"#1C1C1E"`), `RRGGBB`, `0xRRGGBB` o `#RRGGBBAA` con transparencia (ej. `"#FF453A88"`).

### Ajustes automáticos que hace la app por ti

No tienes que preocuparte por romper botones o dejar texto ilegible:

1. **Modo claro u oscuro automático (`Aqua` / `DarkAqua`):** `FrameLimiterV` calcula la luminancia real de `canvas` (`L < 0.42` → oscuro, `>= 0.42` → claro) y ajusta los controles nativos de macOS (popovers, menús, scrollbars y selectores) para que combinen siempre.
2. **Contraste automático en botones y badges:** el color del texto sobre el botón **`+ Agregar`** (`primaryButtonText`), el badge **`Activo`**, los presets seleccionados y el rojo del *cooldown* de 2 segundos se calculan según la luminancia de cada fondo para que sigan siendo legibles.
3. **Derivación de tonos suaves:** fondos de píldoras (`En ejecución`, `Hardened`, `60 Hz Fluido` / `120 Hz Fluido`), banners de advertencia y tarjetas activas se generan mezclando tus colores base con el fondo.

### Claves avanzadas opcionales (por si quieres control total)

Si además quieres ajustar algún elemento puntual dentro de `"colors"`, puedes agregar cualquiera de estas claves opcionales:

- **Superficies y bordes:** `sidebarBorder`, `sidebarSelectedBg`, `divider`, `controlBorder`, `livePillIdleBg`, `livePillIdleBorder`, `activeCardBg`, `infoCardBg`, `pillNeutralBg`
- **Botones y controles:** `primaryButtonBg`, `primaryButtonText`, `secondaryButtonBg`, `secondaryButtonBorder`, `secondaryButtonText`, `accentOnColor`, `activeBadgeText`, `cooldownRed`, `cooldownRedBorder`, `switchOffTrack`, `segmentOffBezel`, `presetOffBg`, `presetOffBorder`, `presetOffText`, `presetOffSelectedBg`, `presetOffSelectedBorder`

---

## 2. Cómo pedirle a una IA que te cree un tema

Puedes usar ChatGPT, Gemini, Claude o cualquier otra IA para generar temas a medida según tu gusto (por ejemplo: *"estilo consola retro"*, *"paleta cálida tipo papel para estudiar de noche"*, *"inspirado en Cyberpunk / Synthwave"*, *"estilo Nord o Catppuccin"*).

### Prompt listo para copiar y pegar

Copia este bloque completo, reemplaza la última línea con la idea que quieras, y guarda el JSON que te devuelva la IA como un archivo `.json` (por ejemplo `mi-tema.json`):

```text
Genera un tema visual para la app macOS FrameLimiterV en formato JSON válido.

Reglas estrictas:
1. Devuelve ÚNICAMENTE el objeto JSON (sin explicaciones ni texto extra fuera del bloque).
2. Usa exactamente esta estructura y estas claves en "colors":
{
  "id": "identificador_en_minusculas_con_guiones_bajos",
  "name": "Nombre corto (máx. 2-3 palabras)",
  "subtitle": "Descripción corta (máx. 3-4 palabras)",
  "colors": {
    "sidebar": "#RRGGBB",
    "canvas": "#RRGGBB",
    "card": "#RRGGBB",
    "cardElevated": "#RRGGBB",
    "border": "#RRGGBB",
    "textPrimary": "#RRGGBB",
    "textSecondary": "#RRGGBB",
    "textMuted": "#RRGGBB",
    "accentBlue": "#RRGGBB",
    "accentGreen": "#RRGGBB",
    "accentAmber": "#RRGGBB",
    "accentRed": "#RRGGBB"
  }
}
3. No uses ninguno de estos IDs reservados: obsidiana, luz_de_dia, bosque, overdrive, minimal.
4. Asegura excelente contraste entre textPrimary / textSecondary y canvas / card / sidebar.
5. Mantén sidebar ligeramente distinto de canvas, y card distinguible de canvas mediante border.
6. Todos los colores deben ser hexadecimales válidos #RRGGBB.

Idea o estilo que quiero para el tema:
[ESCRIBE AQUÍ TU IDEA — por ejemplo: "Tema claro cálido estilo papel crema con acentos terracota y verde oliva"]
```

### Ejemplos de ideas que puedes poner al final del prompt

- *"Tema oscuro inspirado en Synthwave / Outrun de los 80, con fondo violeta muy oscuro y acentos rosa neón y turquesa."*
- *"Tema claro suave tipo papel crema (sepia ligero) para usar de día sin encandilar, con texto marrón oscuro y acentos verde salvia."*
- *"Tema gris medio neutro (ni muy oscuro ni blanco puro) estilo estudio de edición profesional, con acentos azul acero."*
- *"Tema inspirado en la paleta Catppuccin Mocha / Nord, manteniendo los acentos verde, ámbar y rojo bien diferenciados."*

---

## 3. Todas las formas de instalar un tema

Una vez que tengas tu archivo `.json`, elige la forma que te resulte más cómoda:

### Opción 1 · Desde el botón `+ Agregar` (la más guiada)
1. Abre `FrameLimiterV` y entra a **Temas** en la barra lateral.
2. Haz clic en **`+ Agregar`** arriba a la derecha y elige **Importar archivo .json...**.
3. Selecciona uno o varios archivos `.json` en Finder.
4. La app valida el archivo, lo copia a `~/.framelimiter/themes/` y lo aplica al instante.

### Opción 2 · Arrastrar y soltar (*Drag & Drop*)
1. Abre la sección **Temas** en `FrameLimiterV`.
2. Arrastra uno o varios archivos `.json` desde Finder (o desde el Escritorio / Descargas) y suéltalos en cualquier parte de la ventana de **Temas**.
3. Si el JSON es válido, se importa y queda activo de inmediato.

### Opción 3 · Partir desde la plantilla integrada (`mi-tema-ejemplo.json`)
1. En **Temas**, pulsa **`+ Agregar`** → **Crear plantilla (mi-tema-ejemplo.json)**.
2. La app crea el archivo dentro de `~/.framelimiter/themes/` y abre Finder seleccionándolo.
3. Abrilo con TextEdit, VS Code o tu editor preferido, cambia el `id`, `name`, `subtitle` y los colores hexadecimales, y guarda el archivo.
4. Vuelve a entrar a **Temas** (o cambia de pestaña y vuelve): `FrameLimiterV` detecta la modificación automáticamente y actualiza la tarjeta.

### Opción 4 · Copiar archivos manualmente por Finder o Terminal
Útil si descargaste un paquete de varios temas de la comunidad:
- **En Finder:** pulsa `⌘⇧G` (*Ir a la carpeta...*), pegá `~/.framelimiter/themes` y suelta ahí los archivos `.json`.
- **En Terminal:**
  ```bash
  mkdir -p ~/.framelimiter/themes
  cp ~/Downloads/*.json ~/.framelimiter/themes/
  open ~/.framelimiter/themes
  ```
- Al abrir o volver a la pestaña **Temas**, aparecerán listos para usar.

---

## 4. Quitar, compartir y resolver problemas

- **Cómo quitar un tema instalado:** en **Temas**, pulsa **`− Quitar`** arriba a la derecha y pulsa la **`×`** roja de la tarjeta que quieras borrar (también puedes borrar el `.json` directo en `~/.framelimiter/themes/`). Los 5 temas base están protegidos y no se borran.
- **Cómo compartir un tema que hiciste:** busca tu archivo `.json` dentro de `~/.framelimiter/themes/` y compártelo tal cual; otra persona solo tiene que arrastrarlo a su ventana de **Temas**.
- **Si aparece «No se pudo importar el tema»:**
  - Revisa que no haya una coma sobrante después del último color en `"colors"`.
  - Verifica que `name` no esté vacío y que cada color tenga 6 o 8 dígitos hexadecimales (`#RRGGBB` o `#RRGGBBAA`).
  - Comprueba que el archivo tenga extensión `.json` y use comillas dobles `"` estándar (no comillas tipográficas `“ ”` copiadas de editores de texto enriquecido).

---

## Enlaces relacionados

- [`05-temas.md`](../01-inicio-rapido/05-temas.md) — Resumen rápido para usar la pestaña **Temas** en 1 minuto.
- [`README.md`](../README.md) — Guía rápida general de `FrameLimiterV`.
