# Changelog

Todos los cambios relevantes de **FrameLimiterV** (`valekshub`) se documentan en este archivo.

## [3.9] — 2026-11-29 · Blindaje del wrapper, permiso Administración de apps y ayuda contextual

### Mejoras
- **Verificación continua de «Administración de apps»:** prueba no destructiva al iniciar la app, al volver a primer plano y al fallar `install-lsenv.sh` por permisos (`EPERM` / `Operation not permitted`), mostrando un banner ámbar colapsable en Biblioteca y en la ficha del juego con botón directo a **Privacidad y seguridad** (ruta paso a paso basada en **macOS 27**).
- **Estabilización en `▶ Jugar` y timeout de seguridad:** cuenta regresiva visual de 2 segundos (`Preparando...` → `Preparando · 2s` → `1s`) tras activar o desactivar el switch `Limitador activo` mientras `lsregister` actualiza Launch Services, con timeout de 20 segundos en `NSTask` para evitar bloqueos si falla la instalación.
- **Blindaje en `scripts/install-lsenv.sh`:** auto-recuperación de `<Ejecutable>.real` si el binario principal falta o no es `Mach-O`, y firma selectiva únicamente sobre `frame_limiter.dylib` y el ejecutable *wrapper* (evitando `signature too large to embed` en bundles pesados).
- **Ayuda contextual y guías de rescate:** traducción humana de `not a Mach-O binary` / `OS error 259` en alertas y en el popover de **Diagnóstico**, nueva mini-guía [`06-errores-frecuentes.md`](./tutorial/01-inicio-rapido/06-errores-frecuentes.md) y sección dedicada en [`06-solucion-de-problemas.md`](./tutorial/02-guias-detalladas/06-solucion-de-problemas.md).

### Corregido
- **Telemetría en vivo al cambiar de Space con gesto de tres dedos (`frame_limiter.m`, `FLModels`, UI):**
  - Al transicionar `background` en `apply_background_state()`, se reinicia la ventana de censo (`reset_census_window()`, liberando `g_census_mutex` antes de tomar `g_status_mutex`) y se emite `~/.framelimiter.status` al instante con el tope efectivo (o conservando el último `measured_fps` cuando el límite es `0` / Off para evitar parpadeos a `0 FPS`).
  - En `watcher_main()`, el heartbeat de respaldo reporta `effective_target_fps()` cuando el juego está en segundo plano con límite activo (`10`, `5` o `1` FPS), evitando caídas a `0 FPS` si macOS pausa `nextDrawable` en otro Space.
  - Añadido `-[FLLiveStatus effectiveDisplayFps]` (usado en `FLGameCardItem`, `FLSidebarView`, `FLStatusBarController` y `FLGameDetailViewController`) e incluidos `background` y `targetFps` en el fingerprint diferencial de `FLLibraryViewController`.
- **Detección de juego activo tras reposo/activación (`frame_limiter.m`, `FLGameStore`, `FLAppCoordinator`):**
  - Añadido heartbeat de respaldo protegido por mutex en `watcher_main` (umbral `>= 3 s` tras el último censo para no interferir con `1 FPS` en segundo plano) para mantener fresco `~/.framelimiter.status` cuando el juego está ocluido o pausado tras despertar.
  - Validación resiliente por proceso vivo (`kill(pid, 0) == 0` + coincidencia de bundle `.app` vía `NSRunningApplication` / `proc_pidpath`) cuando `ts` supera los `4 s`, corrigiendo el *fast-path* de `stat()` para evitar quedarse en estado inactivo.
  - Observador de `NSWorkspaceDidWakeNotification` en `FLAppCoordinator` para invalidar la caché de estado y forzar `[engine pollNow]` al despertar la Mac.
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
