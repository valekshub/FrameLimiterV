# Changelog

Todos los cambios relevantes de **FrameLimiterV** (`valekshub`) se documentan en este archivo.

## [3.9] — 2026-11-29 · Blindaje del wrapper, permiso Administración de apps y ayuda contextual

### Mejoras
- **Verificación continua de «Administración de apps»:** prueba no destructiva al iniciar la app, al volver a primer plano y al fallar `install-lsenv.sh` por permisos (`EPERM` / `Operation not permitted`), mostrando un banner ámbar colapsable en Biblioteca y en la ficha del juego con botón directo a **Privacidad y seguridad** (ruta paso a paso basada en **macOS 27**).
- **Estabilización en `▶ Jugar` y timeout de seguridad:** cuenta regresiva visual de 2 segundos (`Preparando...` → `Preparando · 2s` → `1s`) tras activar o desactivar el switch `Limitador activo` mientras `lsregister` actualiza Launch Services, con timeout de 20 segundos en `NSTask` para evitar bloqueos si falla la instalación.
- **Blindaje en `scripts/install-lsenv.sh`:** auto-recuperación de `<Ejecutable>.real` si el binario principal falta o no es `Mach-O`, y firma selectiva únicamente sobre `frame_limiter.dylib` y el ejecutable *wrapper* (evitando `signature too large to embed` en bundles pesados).
- **Ayuda contextual y guías de rescate:** traducción humana de `not a Mach-O binary` / `OS error 259` en alertas y en el popover de **Diagnóstico**, nueva mini-guía [`06-errores-frecuentes.md`](./tutorial/01-inicio-rapido/06-errores-frecuentes.md) y sección dedicada en [`06-solucion-de-problemas.md`](./tutorial/02-guias-detalladas/06-solucion-de-problemas.md).

### Corregido
- **Switch `Limitador activo` en la ficha del juego (`FLGameDetailViewController`):** capturado el estado deseado (`shouldEnable`) antes de invocar `[self refreshUI]` en `enableSwitchChanged:`, evitando que el refresco visual revirtiera `sender.state` al valor previo y disparara la acción opuesta (desinstalar al activar o instalar al desactivar).

## [3.8] — 2026-11-28 · Lanzamiento comunitario inicial de FrameLimiterV (macOS 13.0+ Universal)

### Destacado
- **Identidad y marca `FrameLimiterV`:** empaquetado como `FrameLimiterV.app` (`com.valekshub.framelimiterv`), mantenido por Valeks (`valekshub` · `valekshub@gmail.com`), conservando licencia MIT y atribución a `Aatricks/FrameLimiter`.
- **Compilación Universal (`arm64` + `x86_64`, macOS 13.0+):** soporte para Macs Apple Silicon e Intel con `-mmacosx-version-min=13.0` y `LSMinimumSystemVersion = 13.0` en la app, el *wrapper* y la librería inyectada.
- **Interfaz bilingüe (English / Español Neutro):** selector de idioma en el primer inicio (persistido en `settings.json`) y conmutador instantáneo `EN | ES` en la barra lateral, junto con textos claros en Energía y Calor, Detalle del juego, Atajos, Temas y Biblioteca.
- **Empaquetado para Releases:** agregado `make release` para generar `build/FrameLimiterV-universal.zip` listo para distribución.
- **Soporte multi-pantalla en indicador de fluidez:** la píldora de divisibilidad detecta dinámicamente la frecuencia real del monitor (`60 Hz`, `120 Hz` ProMotion, etc.) en lugar de asumir 60 Hz fijos.
- **Bibliotecas de Steam en discos externos:** el escáner `Importar Steam` y la resolución de accesos directos leen `libraryfolders.vdf` para detectar juegos instalados en volúmenes secundarios.

### Funcionalidades incluidas
- **Motor híbrido Metal + OpenGL:** hooks en `-[CAMetalLayer nextDrawable]`, `-[NSOpenGLContext flushBuffer]` y `CGLFlushDrawable` con *pacing* mediante `mach_wait_until` y preservación de Steam Overlay.
- **Interfaz nativa modular en AppKit:** Biblioteca con drag & drop, vista de configuración por juego, barra lateral con estado en vivo y menú rápido en `NSStatusItem`.
- **Atajos globales nativos:** registro mediante `RegisterEventHotKey` sin requerir permiso de Accesibilidad.
- **Energía y Calor:** límite automático en batería (`IOKit`) y protección térmica (*Thermal Guard*).
- **Sistema de temas:** 5 temas base (`Obsidiana`, `Luz de Día`, `Bosque`, `Overdrive`, `Minimal`) y soporte para temas externos en `~/.framelimiter/themes/*.json`.
