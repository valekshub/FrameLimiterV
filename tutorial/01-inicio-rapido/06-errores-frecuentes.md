# Inicio rápido: Errores frecuentes

> **Lectura de 1 minuto.** Si algo falla al activar el limitador o al abrir un juego, busca el síntoma en la tabla y sigue los 3 pasos. Para el detalle técnico completo, entra en el enlace de cada fila.

---

## Tabla de rescate rápido

| Síntoma | Qué pasa | Solución en 3 pasos | Guía a fondo |
| :--- | :--- | :--- | :--- |
| **`refuse: ... is not a Mach-O binary`** y/o **`OS error 259`** al abrir el juego | El ejecutable del `.app` quedó dañado, incompleto o con un *wrapper* viejo tras una actualización de Steam. *(Nota: al activar o desactivar el limitador, `▶ Jugar` hace una pausa automática de 2 segundos —`Preparando · 2s`— para que macOS y Steam registren el cambio; además, si existe un `.real` válido, `install-lsenv.sh` intenta auto-recuperarlo).* | 1. Desactiva el switch en la app (o pulsa **Desinstalar** si aparece).<br>2. En **Steam**: clic derecho en el juego → **Propiedades → Archivos instalados → Verificar integridad de los archivos del juego**.<br>3. Abre el juego **sin** el limitador para confirmar que inicia bien, y recién después vuelve a activarlo. | [Sección 5 · Mach-O y OS error 259](../02-guias-detalladas/06-solucion-de-problemas.md#5-errores-del-ejecutable-y-del-wrapper-mach-o-os-error-259-y-archivos-real-huérfanos) |
| Juego marcado como **`Desactualizado`** | Steam actualizó el juego y pisó el *wrapper* de `FrameLimiterV`. | 1. Entra a la ficha del juego.<br>2. Pulsa **`Reactivar`** (o **`Reactivar y jugar`** al pulsar `▶ Jugar`).<br>3. Tus FPS y perfiles siguen intactos. | [Sección 3 · Juego Desactualizado](../02-guias-detalladas/06-solucion-de-problemas.md#3-juego-desactualizado-steam-actualizó-el-juego) |
| **`Operation not permitted`** al activar el switch | macOS bloqueó la modificación del `.app` porque falta o caducó el permiso **Administración de apps** (frecuente tras actualizar macOS o la app). | 1. Abre **Ajustes del Sistema → Privacidad y seguridad → Administración de apps** (ruta basada en **macOS 27**; en versiones anteriores conserva el mismo nombre dentro de Privacidad y seguridad).<br>2. Activa **`FrameLimiterV`** (si ya aparece activado, desactívalo y vuélvelo a activar).<br>3. Vuelve a la app: el banner ámbar desaparecerá automáticamente y ya podrás encender **`Limitador activo`**. | [Sección 2 · Permisos TCC](../02-guias-detalladas/06-solucion-de-problemas.md#2-permisos-de-macos-revocados-tras-actualizar-o-recompilar) |
| **`Hardened Runtime`** al activar | El juego bloquea variables `DYLD` por defecto. | 1. Enciende el switch **`Limitador activo`**.<br>2. En la alerta, confirma **`Re-firmar y activar`** (firma *ad-hoc* local).<br>3. *Nota:* no lo uses en juegos multijugador con *anti-cheat*. | [Sección 6 · Firmas y anti-cheat](../02-guias-detalladas/06-solucion-de-problemas.md#6-firmas-ok--hardened-runtime--__restrict-y-anti-cheat) |
| **`__RESTRICT`** (switch deshabilitado) | El binario tiene protección `__RESTRICT` y macOS impide toda inyección. | 1. No es compatible con `FrameLimiterV`.<br>2. No intentes forzar la firma si tiene *anti-cheat*.<br>3. Usa el limitador de FPS propio del juego si lo incluye. | [Sección 6 · Firmas y anti-cheat](../02-guias-detalladas/06-solucion-de-problemas.md#6-firmas-ok--hardened-runtime--__restrict-y-anti-cheat) |
| **`No encontrado`** (banner rojo) | Moviste el `.app` de carpeta o cambiaste el disco de Steam. | 1. Pulsa **`Reubicar...`** en el banner rojo.<br>2. Elige el `.app` en su nueva ubicación.<br>3. Si lo desinstalaste, pulsa **`Quitar`**. | [Sección 4 · Juego No encontrado](../02-guias-detalladas/06-solucion-de-problemas.md#4-juego-no-encontrado-se-movió-o-se-desinstaló) |

---

## Siguiente paso

- **Guía completa:** [`06-solucion-de-problemas.md`](../02-guias-detalladas/06-solucion-de-problemas.md) — Comandos de Terminal para revisar `Contents/MacOS/`, lectura de `Diagnóstico` y checklist completo.
- **Índice:** [`README.md`](../README.md).
