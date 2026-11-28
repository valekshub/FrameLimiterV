# Changelog

Todos los cambios relevantes de **FrameLimiterV** (`valekshub`) se documentan en este archivo.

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
