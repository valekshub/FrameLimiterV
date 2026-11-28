# Guía detallada: Solución de problemas frecuentes

> **Manual de rescate.** Aquí tienes resueltos los problemas transversales de `FrameLimiterV.app`: Gatekeeper al descargar de internet, permisos de macOS tras actualizar o recompilar la app, juegos movidos o actualizados por Steam, firmas de seguridad, *anti-cheat* y lectura de `Diagnóstico`. Para fallos puntuales de una sola pestaña, mira también la sección 4 de cada guía.

---

## 1. Gatekeeper al descargar desde GitHub Releases

Como `FrameLimiterV.app` se distribuye con firma *ad-hoc* (sin cuenta de pago de Apple Developer), macOS puede bloquear el primer arranque mostrando *"Apple no puede verificar..."* o *"está dañado"*.

1. Mové `FrameLimiterV.app` a `/Applications/`.
2. Ejecutá en Terminal:
   ```bash
   xattr -dr com.apple.quarantine /Applications/FrameLimiterV.app
   ```
   *(Alternativamente, abre **Ajustes del Sistema → Privacidad y seguridad** y pulsa **Abrir de todas formas**.)*

---

## 2. Permisos de macOS revocados tras actualizar o recompilar

Cuando actualizás o recompilás `FrameLimiterV.app` con firma *ad-hoc*, macOS puede invalidar el permiso de privacidad (**TCC**) aunque en *Ajustes del Sistema* siga figurando tildado.

### Síntoma · «Falta el permiso Administración de apps» al activar un juego
1. Haz clic en **`Abrir Ajustes de Privacidad`** en la alerta (o abre *Ajustes del Sistema → Privacidad y seguridad → Administración de apps*).
2. Si `FrameLimiterV` **no aparece**, agregalo o activa su interruptor.
3. Si **ya aparecía activado** pero sigue fallando, **desactívalo y vuelve a activarlo** (o quítalo con **`−`** y vuélvelo a sumar con **`+`** desde `/Applications/FrameLimiterV.app`).
4. Vuelve a la ficha del juego y enciende el switch **`Limitador activo`**.

*(Los atajos globales usan `RegisterEventHotKey` nativo de macOS, por lo que no dependen de Accesibilidad al actualizar la app.)*

---

## 3. Juego `Desactualizado` (Steam actualizó el juego)

Cuando Steam descarga un parche para un juego, reemplaza el ejecutable del `.app` y pisa el *wrapper* de `FrameLimiterV`.

- **Cómo lo ves:**
  - En **Biblioteca**, la tarjeta muestra la píldora ámbar **`Desactualizado`**.
  - En la ficha del juego, aparece **`Wrapper desactualizado (Steam actualizó el juego)`** junto al botón **`Reactivar`**.
- **Cómo resolverlo en un clic:**
  - Haz clic en **`Reactivar`** en la ficha del juego, **o**
  - Pulsa **`▶ Jugar`** y elige **`Reactivar y jugar`** en la alerta *«Steam actualizó este juego»*.

Tu límite de FPS, Segundo plano, En batería y Atajo propio **no se pierden**: siguen guardados en `~/.framelimiter/games.json`.

---

## 4. Juego `No encontrado` (se movió o se desinstaló)

Si moviste un `.app` de carpeta, cambiaste el disco de instalación de Steam o desinstalaste el juego:

- **Cómo lo ves:**
  - En **Biblioteca**, la tarjeta muestra **`No encontrado`**.
  - En la ficha aparece el banner rojo **`Este juego no se encontró en la ruta guardada.`** con los botones **`Reubicar...`** y **`Quitar`**, y `▶ Jugar` queda deshabilitado.
- **Cómo resolverlo:**
  - **Si lo moviste de lugar:** pulsa **`Reubicar...`** y elige el `.app` (o la carpeta que lo contiene) en su ubicación nueva. Se conserva toda tu configuración.
  - **Si lo desinstalaste:** pulsa **`Quitar`** para sacarlo de la biblioteca.

---

## 5. Firmas (`OK` / `Hardened Runtime` / `__RESTRICT`) y *anti-cheat*

Al inspeccionar cada juego, la ficha muestra su estado de firma debajo de `Metal · <arch>` / `OpenGL · <arch>` (`arm64`, `x86_64` o `universal`):

| Etiqueta en la ficha | Significado | Qué hacer |
| :--- | :--- | :--- |
| **`Limitador y firma: Listo (OK)`** | Compatible directo (sin *Hardened Runtime* bloqueante o con entitlements compatibles). | Activas y juegas normalmente. |
| **`Requiere re-firma local al activar (Hardened Runtime)`** | El juego usa *Hardened Runtime* sin permitir variables `DYLD` por defecto. | Al activar el switch, puedes confirmar **`Re-firmar y activar`** (re-firma *ad-hoc* el binario). |
| **`Firma: Restringido (__RESTRICT — no inyectable)`** | El binario tiene el segmento protegido `__RESTRICT` y macOS impide toda inyección. | El switch queda deshabilitado; no es compatible con `FrameLimiterV`. |

> **Regla de oro con *anti-cheat*:** **NO** actives el *wrapper* ni aceptes re-firmar en juegos multijugador con sistemas *anti-cheat* activos (VAC, Easy Anti-Cheat, BattlEye u otros). Inyectar librerías o alterar la firma de un juego protegido puede provocar desconexiones o baneos.

---

## 6. Cómo leer `Diagnóstico`, `.status` y `~/.framelimiter.log`

Si un juego abre pero sientes que no limita los FPS, abre la ficha del juego y pulsa **`Diagnóstico`** (abajo a la derecha):

1. **Verifica `Firma / Wrapper`:** debe decir `Instalado`. Si dice `No instalado`, activa el switch **`Limitador activo`** y reiniciá el juego.
2. **Verifica `En vivo` mientras el juego corre:**
   - Si muestra `PID ... · metal/opengl · XX.X FPS (objetivo YY, bg ZZ)`, la librería está cargada y midiendo cuadros correctamente (el estado viene de `~/.framelimiter.status`).
   - Si dice `Proceso detenido` con el juego abierto, cerrá el juego, reactivá el switch (si se actualizó) y vuelve a abrirlo.
3. **Revisa el registro completo:** pulsa **`Abrir ~/.framelimiter.log`** dentro del popover.
   - Si aparece *«Sin log todavía»*, el juego todavía no arrancó con el *wrapper* activo.
   - Dentro del log puedes ver la arquitectura cargada (`arm64` o `x86_64`), qué backend eligió (`metal` u `opengl`), cuál fue la superficie gráfica principal y cada cambio en vivo de FPS.

---

## 7. Checklist rápida ante cualquier fallo

- [ ] ¿El juego es compatible (`arm64`, `x86_64` o `universal` de 64 bits, Metal u OpenGL, sin `__RESTRICT`)?
- [ ] ¿Activaste el switch **`Limitador activo`** y **reiniciaste el juego** si ya estaba abierto?
- [ ] ¿Tienes habilitado **Administración de apps** en *Privacidad y seguridad*?
- [ ] ¿Revisaste en **Energía y Calor** si **Modo Batería** o **Protección Térmica** están recortando tu límite?
- [ ] ¿Abriste **`Diagnóstico`** para confirmar que `En vivo` muestra `PID` y `objetivo`?

---

## Enlaces relacionados

- [`01-biblioteca-steam-y-wrapper.md`](./01-biblioteca-steam-y-wrapper.md) — Detalles de Biblioteca, Importar Steam y cómo funciona el *wrapper*.
- [`02-fps-fluidez-y-diagnostico.md`](./02-fps-fluidez-y-diagnostico.md) — Interpretación de `Diagnóstico`, Segundo plano y `Metal HUD`.
- [`README.md`](../README.md) — Índice maestro de tutoriales y guías de `FrameLimiterV`.
