<div align="center">

<p>
  <a href="./README.md">English</a> &nbsp;·&nbsp; <strong>Español</strong>
</p>

<img src="./assets/AppIcon.png" alt="Ícono de FrameLimiterV" width="112" height="112" />

<h1>FrameLimiterV</h1>

<p>
  <strong>Limitador de FPS nativo y Universal para juegos Metal y OpenGL en macOS.</strong><br/>
  Reduce temperatura, evita el <em>thermal throttling</em> y extiende la batería — con control en vivo, atajos en pantalla completa y compatibilidad total con Steam Overlay.
</p>

<p>
  <a href="https://github.com/valekshub/FrameLimiterV/releases/latest">
    <img src="https://img.shields.io/badge/Descargar-FrameLimiterV%20v3.9-30D158?style=for-the-badge&logo=apple&logoColor=white" alt="Descargar FrameLimiterV" />
  </a>
</p>

<p>
  <img src="https://img.shields.io/badge/macOS-13.0%2B-000000?style=flat-square&logo=apple&logoColor=white" alt="macOS 13.0+" />
  <img src="https://img.shields.io/badge/Arquitectura-Universal%20(arm64%20%2B%20x86__64)-0A84FF?style=flat-square" alt="Universal arm64 + x86_64" />
  <img src="https://img.shields.io/badge/Gráficos-Metal%20y%20OpenGL-FF9F0A?style=flat-square" alt="Metal y OpenGL" />
  <img src="https://img.shields.io/badge/Licencia-MIT-6E6E73?style=flat-square" alt="Licencia MIT" />
</p>

<br/>

<table>
  <tr>
    <td width="50%" align="center" valign="top">
      <img src="./docs/media/es/01-hero-dark.png" alt="Biblioteca de FrameLimiterV en reposo" width="100%" />
      <br/>
      <sub><strong>En reposo</strong> — Tarjetas en escala de grises e indicador lateral <code>● En reposo</code>.</sub>
    </td>
    <td width="50%" align="center" valign="top">
      <img src="./docs/media/es/01b-library-active.webp" alt="Biblioteca de FrameLimiterV con Cyberpunk 2077 activo" width="100%" />
      <br/>
      <sub><strong>Juego activo</strong> — Tarjeta a color con tope en vivo (<code>ACTIVO · 5 FPS</code> en segundo plano) y estado lateral activo.</sub>
    </td>
  </tr>
</table>

</div>

<br/>

---

## ¿Por qué FrameLimiterV?

Muchos juegos en macOS ignoran el V-Sync, reinician su tope de FPS al abrirse o siguen consumiendo GPU al máximo cuando los minimizas. **FrameLimiterV** regula el ritmo de cuadros de forma nativa mediante `mach_wait_until` (sin *busy-wait*) y se adapta automáticamente a la batería y temperatura de tu Mac.

| Escenario | Sin FrameLimiterV | Con FrameLimiterV |
| :--- | :--- | :--- |
| **Calor y ruido de ventiladores** | Corre sin tope y provoca *thermal throttling* en portátiles | **Protección Térmica** baja por escalones (`60 → 30 → 20 → 15`) y restaura al enfriarse |
| **Jugando con batería** | Agota la batería al máximo consumo gráfico | **Modo Batería Automático** aplica el límite de batería de cada juego al desenchufar |
| **Minimizado / Otro escritorio** | Sigue renderizando a plena carga | **Límite en Segundo Plano (`10 / 5 / 1 FPS`)** en vivo cuando la ventana no está visible |
| **Steam Overlay y logros** | Suele romperse al sobrescribir variables `DYLD` | **Preservado** (concatena `DYLD_INSERT_LIBRARIES`) + escaneo en discos externos |
| **Ajuste en tiempo real** | Obliga a reiniciar el juego | **Cambio en vivo** con presets, valor custom, barra de menú o atajo en pantalla completa |

---

## Automatización Inteligente de Energía y Calor

<table>
  <tr>
    <td width="52%" valign="top">
      <img src="./docs/media/es/02-energy-thermal.png" alt="Automatizaciones de Energía y Calor" width="100%" />
    </td>
    <td width="48%" valign="top">
      <h3>Pensado para sesiones silenciosas y frescas</h3>
      <p><strong>🔥 Protección Térmica</strong><br/>
      Supervisa el estado térmico de macOS en tiempo real. Si alcanza temperatura <em>Alta</em> o <em>Crítica</em>, baja los FPS por escalones (<code>60 → 30 → 20 → 15</code>) y los restaura al enfriarse.</p>
      <p><strong>🔋 Modo Batería Automático</strong><br/>
      Enchufado usa tus FPS normales (vía <code>IOKit</code>). Al desenchufar, baja al límite <em>En batería</em> elegido en cada juego (<code>30 / 20 / 15</code>) y lo restaura al conectar el cargador.</p>
      <p><strong>🪟 Segundo Plano en Vivo (<code>10 / 5 / 1 FPS</code>)</strong><br/>
      Reduce los FPS automáticamente al minimizar o cambiar de escritorio y recupera tu límite al volver.</p>
      <p><strong>⚡ Jerarquía de Prioridad</strong><br/>
      <code>1. Segundo plano → 2. Manual / Atajo → 3. Batería → 4. Protección Térmica</code></p>
    </td>
  </tr>
</table>

---

## Rendimiento, Inmersión e Integración con Steam

<table>
  <tr>
    <td width="50%" valign="top">
      <img src="./docs/media/es/03-game-detail.png" alt="Configuración por juego y detección de Hz" width="100%" />
      <h4>Motor Híbrido Metal + OpenGL y Hz Dinámicos</h4>
      <ul>
        <li><strong>Presets y FPS Custom:</strong> <code>Off · 60 · 30 · 20 · 15</code> o cualquier valor personalizado con indicador de fluidez según la frecuencia real de tu pantalla (<code>60 Hz</code>, <code>120 Hz</code> ProMotion o monitores externos).</li>
        <li><strong>Metal Performance HUD:</strong> interruptor opcional por juego en títulos Metal.</li>
        <li><strong>Integración con Steam:</strong> escanea la carpeta principal y discos externos (<code>libraryfolders.vdf</code>), lanza por <code>steam://run/&lt;AppID&gt;</code> y detecta actualizaciones (<em>Desactualizado</em>).</li>
      </ul>
    </td>
    <td width="50%" valign="top">
      <img src="./docs/media/es/04-hotkeys.png" alt="Atajos globales nativos en pantalla completa" width="100%" />
      <h4>Atajos en Pantalla Completa sin Permisos de Accesibilidad</h4>
      <ul>
        <li><strong>Registro nativo <code>RegisterEventHotKey</code>:</strong> funciona dentro de juegos Metal y OpenGL en pantalla completa (por defecto <code>⌥⌘L</code>) sin exigir permisos de Accesibilidad.</li>
        <li><strong>Modo Alternar o Ciclar:</strong> alterna entre dos límites (<code>A ⇄ B</code>), define pares propios por juego o recorre presets en orden (<code>60 → 30 → 20 → Off</code>).</li>
        <li><strong>Barra de menú y protección:</strong> cambia FPS desde la barra superior de macOS (<code>NSStatusItem</code>) con bloqueo de seguridad de 2 s en rojo ante toques accidentales.</li>
      </ul>
    </td>
  </tr>
</table>

---

## Temas e Interfaz Bilingüe

<table>
  <tr>
    <td width="55%" valign="top">
      <img src="./docs/media/es/05-themes.png" alt="Sistema modular de temas" width="100%" />
    </td>
    <td width="45%" valign="top">
      <h3>Personalizable al instante</h3>
      <ul>
        <li><strong>5 Temas Base:</strong> <em>Obsidiana</em>, <em>Luz de Día</em>, <em>Bosque</em>, <em>Overdrive</em> y <em>Minimal</em> con adaptación automática de apariencia clara/oscura en AppKit.</li>
        <li><strong>Temas Externos <code>.json</code>:</strong> arrastra archivos <code>.json</code> directamente sobre la pestaña Temas (o guárdalos en <code>~/.framelimiter/themes/</code>) con ajuste automático de contraste.</li>
        <li><strong>Interfaz Bilingüe (English / Español):</strong> selector en el primer inicio y cambio instantáneo <code>EN | ES</code> desde la barra lateral.</li>
      </ul>
    </td>
  </tr>
</table>

<details>
<summary><strong>Ejemplo de tema personalizado (<code>~/.framelimiter/themes/mi-tema.json</code>)</strong></summary>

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

</details>

---

## Compatibilidad e Instalación

- **Plataforma:** **macOS 13.0 Ventura o superior** (exclusivo para macOS; sin soporte para Windows ni Linux).
- **Arquitecturas (Binario Universal):** Macs **Apple Silicon (`arm64`)** (M1–M5) e **Intel (`x86_64`)**, compatible con juegos `arm64`, `x86_64` (incluidos bajo Rosetta 2) y universales.
  > *Nota de pruebas:* compilado como binario Universal (`arm64` + `x86_64`) y validado principalmente en Apple Silicon. Los reportes en Macs Intel son bienvenidos en Issues.
- **Motores gráficos:** **Metal** (`CAMetalLayer`, incluido **MoltenVK** cuando presenta mediante `CAMetalLayer`) y **OpenGL** (`NSOpenGLContext` / `CGLFlushDrawable`).
- **No compatible con:** juegos antiguos de 32 bits, motores que no presenten mediante `CAMetalLayer` / `NSOpenGLContext` / `CGLFlushDrawable` y binarios con segmento `__RESTRICT`.

> [!CAUTION]
> **No utilices FrameLimiterV en juegos multijugador con sistemas anti-cheat** (VAC, Easy Anti-Cheat, BattlEye, etc.). Funciona inyectando una librería dinámica (`DYLD_INSERT_LIBRARIES`) y re-firmando *ad-hoc* ejecutables con Hardened Runtime cuando el usuario lo autoriza, lo que puede detectarse como alteración del binario.

### Descarga y Primer Arranque

1. Descarga **`FrameLimiterV-universal.zip`** desde [**Releases**](https://github.com/valekshub/FrameLimiterV/releases/latest), descomprímelo y mueve `FrameLimiterV.app` a `/Applications/`.
2. Quita el atributo de cuarentena de descarga (necesario porque la app lleva firma *ad-hoc* sin notarización de pago de Apple Developer):

```bash
xattr -dr com.apple.quarantine /Applications/FrameLimiterV.app
```

> [!IMPORTANT]
> **Permiso necesario en macOS:** Al activar el limitador en un juego por primera vez, habilita **Administración de apps** (*Ajustes del Sistema → Privacidad y seguridad → Administración de apps*) para que FrameLimiterV pueda instalar y restaurar el *wrapper* dentro del paquete `.app`. **No requiere permiso de Accesibilidad.**

<details>
<summary><strong>Compilar desde código fuente (Xcode Command Line Tools)</strong></summary>

```bash
# Instalar herramientas de línea de comandos si faltan
xcode-select --install

# Compilar binario Universal (build/FrameLimiterV.app)
make build

# Compilar e instalar en /Applications/FrameLimiterV.app
make install-app

# Generar paquete comprimido (build/FrameLimiterV-universal.zip)
make release
```

</details>

<details>
<summary><strong>Estructura del proyecto y Guías de usuario</strong></summary>

```text
├── Makefile
├── assets/                  # Ícono de la aplicación (.icns / .png)
├── docs/media/              # Capturas de pantalla del README (en / es)
├── minimal_metal_app/       # App Metal mínima para pruebas de regresión
├── scripts/
│   ├── build.sh             # Compilación Universal (arm64 + x86_64, macOS 13.0+)
│   └── install-lsenv.sh     # Instalador/desinstalador seguro con rollback
├── src/
│   ├── Engine/              # frame_limiter.m (dylib) y wrapper.c
│   ├── System/              # Inspector de bundles, IOKit, atajos, lanzador
│   ├── Domain/              # Modelos, persistencia, localizador, caché, políticas
│   └── UI/                  # Interfaz modular AppKit (Shell, Components, Modules)
└── tutorial/                # Guías paso a paso en Español Neutro
```

- Manual completo de usuario (Español Neutro): [`tutorial/README.md`](./tutorial/README.md)
- Historial de versiones: [`CHANGELOG.md`](./CHANGELOG.md)

</details>

---

## Créditos y Licencia

- **Autor y Mantenimiento:** **Valeks** — [github.com/valekshub](https://github.com/valekshub) · `valekshub@gmail.com`
- **Proyecto original:** Basado en **[Aatricks/FrameLimiter](https://github.com/Aatricks/FrameLimiter)**, expandido con interfaz modular en AppKit, motor híbrido Metal + OpenGL, preservación de Steam Overlay, perfiles por juego, automatizaciones de batería y temperatura, atajos globales nativos, interfaz bilingüe y sistema de temas.
- **Licencia:** **MIT License** — consulta [`LICENSE`](./LICENSE).
