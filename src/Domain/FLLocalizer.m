#import "FLLocalizer.h"

static NSString *s_currentLanguage = @"en";

@implementation FLLocalizer

+ (NSString *)normalizedLanguage:(nullable NSString *)lang {
    if (!lang || lang.length == 0) return @"en";
    NSString *low = [[lang lowercaseString] substringToIndex:MIN((NSUInteger)2, lang.length)];
    return [low isEqualToString:@"es"] ? @"es" : @"en";
}

+ (NSString *)currentLanguage {
    return s_currentLanguage;
}

+ (void)setCurrentLanguage:(NSString *)language {
    s_currentLanguage = [self normalizedLanguage:language];
}

+ (BOOL)isSpanish {
    return [s_currentLanguage isEqualToString:@"es"];
}

+ (NSDictionary<NSString *, NSArray<NSString *> *> *)table {
    static NSDictionary<NSString *, NSArray<NSString *> *> *dict = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        // Format: @"key": @[ @"English", @"Español Neutro" ]
        dict = @{
            // ---- First-launch Language Picker ----
            @"lang.picker.title":       @[@"Choose your language", @"Elige tu idioma"],
            @"lang.picker.subtitle":    @[@"You can switch between English and Español anytime from the sidebar.", @"Puedes cambiar entre Español e English en cualquier momento desde la barra lateral."],
            @"lang.picker.en":          @[@"English", @"English"],
            @"lang.picker.es":          @[@"Español", @"Español"],

            // ---- App Menu & Status Bar ----
            @"menu.shortcuts":          @[@"Hotkeys...", @"Atajos..."],
            @"menu.hide":               @[@"Hide FrameLimiterV", @"Ocultar FrameLimiterV"],
            @"menu.quit":               @[@"Quit FrameLimiterV", @"Salir de FrameLimiterV"],
            @"menu.edit":               @[@"Edit", @"Edición"],
            @"menu.cut":                @[@"Cut", @"Cortar"],
            @"menu.copy":               @[@"Copy", @"Copiar"],
            @"menu.paste":              @[@"Paste", @"Pegar"],
            @"menu.selectall":          @[@"Select All", @"Seleccionar todo"],
            @"menu.window":             @[@"Window", @"Ventana"],
            @"menu.minimize":           @[@"Minimize", @"Minimizar"],
            @"menu.close":              @[@"Close", @"Cerrar"],

            @"sb.no_active_game":       @[@"No active game", @"Sin juego activo"],
            @"sb.active_game_fallback": @[@"Active game", @"Juego activo"],
            @"sb.focus_game":           @[@"Focus game", @"Enfocar juego"],
            @"sb.open_game_cfg_fmt":    @[@"Open %@ Settings", @"Abrir configuración de %@"],
            @"sb.fps_preset_fmt":       @[@"%ld FPS", @"%ld FPS"],
            @"sb.fps_off":              @[@"Off (No cap)", @"Off (Sin límite)"],
            @"sb.fps_custom_fmt":       @[@"%ld FPS (custom)", @"%ld FPS (personalizado)"],
            @"sb.bg_fmt":               @[@"Background (%ld FPS)", @"Segundo plano (%ld FPS)"],
            @"sb.open_app":             @[@"Open FrameLimiterV", @"Abrir FrameLimiterV"],
            @"sb.github":               @[@"GitHub (valekshub) ↗", @"GitHub (valekshub) ↗"],
            @"sb.quit":                 @[@"Quit", @"Salir"],

            // ---- Sidebar ----
            @"sidebar.idle":            @[@"Idle", @"En reposo"],
            @"sidebar.library":         @[@"Library", @"Biblioteca"],
            @"sidebar.hotkeys":         @[@"Hotkeys", @"Atajos"],
            @"sidebar.energy":          @[@"Energy & Heat", @"Energía y Calor"],
            @"sidebar.themes":          @[@"Themes", @"Temas"],
            @"sidebar.steam":           @[@"Import Steam", @"Importar Steam"],
            @"sidebar.lang_tooltip":    @[@"Switch interface language (English / Español)", @"Cambiar idioma de la interfaz (Español / English)"],

            // ---- Common ----
            @"common.add":              @[@"+  Add", @"+  Agregar"],
            @"common.remove":           @[@"−  Remove", @"−  Quitar"],
            @"common.done":             @[@"Done", @"Listo"],
            @"common.cancel":           @[@"Cancel", @"Cancelar"],
            @"common.ok":               @[@"OK", @"Aceptar"],
            @"common.live":             @[@"⚡ Live", @"⚡ En vivo"],
            @"common.restart_req":      @[@"⚠ Restart", @"⚠ Reiniciar"],
            @"common.no_cap":           @[@"No cap", @"Sin límite"],
            @"common.game":             @[@"Game", @"Juego"],

            // ---- Library ----
            @"lib.title":               @[@"Library", @"Biblioteca"],
            @"lib.count_one":           @[@"1 game", @"1 juego"],
            @"lib.count_many":          @[@"%lu games", @"%lu juegos"],
            @"lib.empty":               @[@"Your library is empty\nDrag a game (.app or folder) here, click + Add, or import from Steam.", @"Tu biblioteca está vacía\nArrastra un juego (.app o carpeta) aquí, pulsa + Agregar o importa desde Steam."],
            @"lib.import_steam_btn":    @[@"Import Steam...", @"Importar Steam..."],
            @"lib.drop_card":           @[@"Drop .app or folder\n(or click to add)", @"Arrastra un .app o carpeta\n(o haz clic para agregar)"],
            @"lib.add_tip":             @[@"Add a game (.app), a folder, or scan your Steam library.", @"Agrega un juego (.app), una carpeta o escanea tu biblioteca de Steam."],
            @"lib.remove_tip":          @[@"Remove games from the library and uninstall their limiter (keeps your saves).", @"Quita juegos de la biblioteca y desinstala su limitador (no borra partidas)."],
            @"lib.menu_choose":         @[@"Choose file or folder...", @"Elegir archivo o carpeta..."],
            @"lib.menu_steam":          @[@"Scan Steam library...", @"Escanear biblioteca de Steam..."],
            @"lib.panel_msg":           @[@"Select one or more games (.app) or a folder containing games", @"Selecciona uno o más juegos (.app) o una carpeta con juegos"],
            @"lib.reject_title":        @[@"Some items could not be added", @"Algunos elementos no se pudieron agregar"],
            @"lib.reject_not_mac":      @[@"%@ (not a valid macOS binary)", @"%@ (no es un binario válido de macOS)"],
            @"lib.reject_restricted":   @[@"%@ (protected with __RESTRICT)", @"%@ (protegido con __RESTRICT)"],
            @"lib.reject_arch":         @[@"%@ (unsupported architecture for macOS arm64/x86_64)", @"%@ (arquitectura no compatible con macOS arm64/x86_64)"],
            @"lib.multi_title":         @[@"Multiple apps found in %@", @"Se encontraron varias apps en %@"],
            @"lib.multi_info":          @[@"Choose the main game executable:", @"Elige el ejecutable principal del juego:"],
            @"lib.add_btn":             @[@"Add", @"Agregar"],
            @"lib.skip_btn":            @[@"Skip", @"Omitir"],
            @"lib.card_missing":        @[@"Not found", @"No encontrado"],
            @"lib.card_outdated":       @[@"Outdated", @"Desactualizado"],
            @"lib.card_active_fmt":     @[@"ACTIVE · %d FPS", @"ACTIVO · %d FPS"],

            // ---- Game Detail ----
            @"detail.back":             @[@"←  Library", @"←  Biblioteca"],
            @"detail.missing_msg":      @[@"This game was not found at the saved path.", @"Este juego no se encontró en la ruta guardada."],
            @"detail.relocate":         @[@"Relocate...", @"Reubicar..."],
            @"detail.remove":           @[@"Remove", @"Quitar"],
            @"detail.relocate_msg":     @[@"Select the new location for %@", @"Selecciona la nueva ubicación de %@"],
            @"detail.limiter_active":   @[@"Limiter active", @"Limitador activo"],
            @"detail.limiter_tip":      @[@"Installs or removes the FrameLimiterV wrapper for this game (requires restart if already running).", @"Instala o quita el wrapper de FrameLimiterV en este juego (requiere reiniciar si ya está abierto)."],
            @"detail.restart_tip":      @[@"Requires restarting the game to apply changes.", @"Requiere reiniciar el juego para aplicar cambios."],
            @"detail.play":             @[@"▶  Play", @"▶  Jugar"],
            @"detail.play_preparing":   @[@"Preparing...", @"Preparando..."],
            @"detail.play_preparing_countdown": @[@"Preparing · %ds", @"Preparando · %ds"],
            @"detail.play_preparing_tip": @[@"Waiting for macOS and Steam to register executable changes.", @"Aguardando a que macOS y Steam registren los cambios del ejecutable."],
            @"detail.focus":            @[@"Focus", @"Enfocar"],
            @"detail.play_tip":         @[@"Launches the game (or brings its window to focus if already running).", @"Inicia el juego (o enfoca su ventana si ya está en ejecución)."],
            @"detail.running_fmt":      @[@"● Running · %d FPS", @"● En ejecución · %d FPS"],
            @"detail.stopped":          @[@"● Stopped", @"● Detenido"],
            @"detail.sign_missing":     @[@"Path not found on disk", @"Ruta no encontrada en disco"],
            @"detail.sign_outdated":    @[@"Wrapper outdated (Steam updated the game)", @"Wrapper desactualizado (Steam actualizó el juego)"],
            @"detail.sign_restricted":  @[@"Signature: Restricted (__RESTRICT — cannot inject)", @"Firma: Restringido (__RESTRICT — no inyectable)"],
            @"detail.sign_hardened":    @[@"Requires local re-signing when enabled (Hardened Runtime)", @"Requiere re-firma local al activar (Hardened Runtime)"],
            @"detail.sign_ok":          @[@"Limiter & signature: Ready (OK)", @"Limitador y firma: Listo (OK)"],
            @"detail.reactivate":       @[@"Reactivate", @"Reactivar"],
            @"detail.restart_notice":   @[@"↻ Will apply on game restart (to pause the limit now without closing, choose «Off» in FPS Limit).", @"↻ Se aplicará al reiniciar el juego (para pausar el límite ahora sin cerrar, elige «Off» en Límite de FPS)."],
            @"detail.fps_header":       @[@"FPS LIMIT", @"LÍMITE DE FPS"],
            @"detail.custom":           @[@"Custom", @"Custom"],
            @"detail.custom_ph":        @[@"e.g. 45", @"Ej. 45"],
            @"detail.custom_tip":       @[@"Enter a custom FPS limit and press Enter to apply live.", @"Escribe un límite personalizado y pulsa Enter para aplicarlo en vivo."],
            @"detail.stepper_tip":      @[@"Adjust the custom limit in 1 FPS steps.", @"Ajusta el límite personalizado en pasos de 1 FPS."],
            @"detail.presets_tip":      @[@"Choose a quick FPS limit or «Off» to pause limiting live.", @"Elige un límite rápido de FPS o «Off» para pausar el límite en vivo."],
            @"detail.fluid_smooth":     @[@"%ld Hz Smooth", @"%ld Hz Fluido"],
            @"detail.fluid_judder":     @[@"Possible judder (%ld Hz)", @"Posible judder (%ld Hz)"],
            @"detail.bg_title":         @[@"Background", @"Segundo plano"],
            @"detail.bg_sub":           @[@"When minimized or switching windows", @"Al minimizar o cambiar de ventana"],
            @"detail.bg_switch_tip":    @[@"Automatically lowers FPS when you minimize the game or switch spaces.", @"Reduce los FPS automáticamente cuando minimizas el juego o cambias de escritorio."],
            @"detail.bg_seg_tip":       @[@"Live FPS cap applied while the game window is hidden or inactive.", @"Tope aplicado en vivo cuando la ventana del juego no está visible."],
            @"detail.batt_title":       @[@"On battery", @"En batería"],
            @"detail.batt_sub":         @[@"Unplugged (Same = uses normal limit)", @"Al desenchufar (Igual = usa límite normal)"],
            @"detail.batt_same":        @[@"Same", @"Igual"],
            @"detail.batt_switch_tip":  @[@"Sets a lower limit for this game when running on battery.", @"Define un límite menor para este juego al usar batería."],
            @"detail.batt_seg_tip":     @[@"Choose «Same» to keep plugged-in FPS, or 30/20/15 FPS to save battery when unplugged (requires enabling global mode in Energy & Heat).", @"Elige «Igual» para mantener tus FPS de enchufado, o 30/20/15 FPS para ahorrar batería al desenchufar (requiere activar el modo global en Energía y Calor)."],
            @"detail.batt_auto_on":     @[@"Auto active · %@", @"Automático activo · %@"],
            @"detail.batt_auto_off":    @[@"Global switch off · Enable in Energy & Heat →", @"Maestro global apagado · Activa en Energía y Calor →"],
            @"detail.batt_auto_tip":    @[@"Go to Energy & Heat to enable automatic battery limiting.", @"Ir a la sección Energía y Calor para activar el perfil automático en batería."],
            @"detail.hud_metal":        @[@"Metal HUD", @"Metal HUD"],
            @"detail.hud_opengl":       @[@"Metal HUD (Unavailable in OpenGL)", @"Metal HUD (No disponible en OpenGL)"],
            @"detail.hud_tip":          @[@"Toggles Apple's native Metal performance overlay (Metal games only; requires restart).", @"Activa el overlay nativo de rendimiento Metal (solo juegos Metal; requiere reiniciar)."],
            @"detail.diag":             @[@"Diagnostics", @"Diagnóstico"],
            @"detail.diag_tip":         @[@"Shows bundle technical details and access to ~/.framelimiter.log.", @"Muestra información técnica del bundle y acceso al log ~/.framelimiter.log."],
            @"detail.diag_title":       @[@"Technical Diagnostics", @"Diagnóstico técnico"],
            @"detail.diag_open_log":    @[@"Open ~/.framelimiter.log", @"Abrir ~/.framelimiter.log"],
            @"detail.diag_no_log_t":    @[@"No log yet", @"Sin log todavía"],
            @"detail.diag_no_log_m":    @[@"~/.framelimiter.log is generated automatically when you launch a game with FrameLimiterV enabled.", @"El archivo ~/.framelimiter.log se genera automáticamente al iniciar un juego con FrameLimiterV activado."],
            @"detail.diag_stopped":     @[@"Live: Process stopped", @"En vivo: Proceso detenido"],
            @"detail.hk_chip_global":   @[@"Hotkey: %@ (Global)", @"Atajo: %@ (Global)"],
            @"detail.hk_chip_custom":   @[@"Hotkey: %@ (%@↔%@ Custom)", @"Atajo: %@ (%@↔%@ Propio)"],
            @"detail.hk_chip_tip":      @[@"Configure a per-game FPS toggle pair for the global hotkey.", @"Configura un par de FPS propio para el atajo global en este juego."],
            @"detail.hk_pop_head":      @[@"Quick hotkey: %@", @"Atajo rápido: %@"],
            @"detail.hk_pop_off":       @[@"Global hotkey disabled (enable in Hotkeys).", @"Atajo global desactivado (actívalo en Atajos)."],
            @"detail.hk_pop_ok":        @[@"Active in fullscreen (no extra permissions).", @"Activo en pantalla completa (sin permisos extra)."],
            @"detail.hk_pop_toggle":    @[@"Use custom pair (A ↔ B) for this game", @"Usar par propio (A ↔ B) para este juego"],
            @"detail.hk_pop_open":      @[@"Configure hotkeys →", @"Configurar atajos →"],

            // Alerts in Detail
            @"alert.perm_title":        @[@"App Management permission required", @"Falta el permiso Administración de apps"],
            @"alert.perm_msg":          @[@"FrameLimiterV does not have App Management permission (or lost it after a macOS or app update), so it cannot enable the limiter in games.\n\nOpen System Settings → Privacy & Security → App Management and enable FrameLimiterV (if it is already enabled, toggle it off and back on). Path based on macOS 27; on earlier macOS versions the section keeps the same name under Privacy & Security, though its exact visual placement may vary slightly.", @"FrameLimiterV no tiene permiso de Administración de apps (o lo perdió tras una actualización de macOS o de la propia aplicación) y por eso no puede activar el limitador en los juegos.\n\nAbre Ajustes del Sistema → Privacidad y seguridad → Administración de apps y activa FrameLimiterV (si ya aparece activado, desactívalo y vuélvelo a activar). Ruta basada en macOS 27; en versiones anteriores de macOS el apartado conserva el mismo nombre dentro de Privacidad y seguridad, aunque su ubicación visual puede variar ligeramente."],
            @"perm.banner_title":       @[@"App Management permission required", @"Falta el permiso Administración de apps"],
            @"perm.banner_msg":         @[@"Open System Settings → Privacy & Security → App Management and enable FrameLimiterV (if it is already enabled, toggle it off and back on). Path based on macOS 27; on earlier macOS versions the section keeps the same name under Privacy & Security, though its exact visual placement may vary slightly.", @"Abre Ajustes del Sistema → Privacidad y seguridad → Administración de apps y activa FrameLimiterV (si ya aparece activado, desactívalo y vuélvelo a activar). Ruta basada en macOS 27; en versiones anteriores de macOS el apartado conserva el mismo nombre dentro de Privacidad y seguridad, aunque su ubicación visual puede variar ligeramente."],
            @"perm.banner_btn":         @[@"Open Privacy & Security", @"Abrir Privacidad y seguridad"],
            @"alert.open_privacy":      @[@"Open Privacy Settings", @"Abrir Ajustes de Privacidad"],
            @"alert.enable_err":        @[@"Could not enable FrameLimiterV", @"No se pudo activar FrameLimiterV"],
            @"alert.hardened_t":        @[@"This game uses Hardened Runtime", @"El juego usa Hardened Runtime"],
            @"alert.hardened_m":        @[@"Injecting FrameLimiterV requires ad-hoc re-signing the game executable. Do not do this on multiplayer games with anti-cheat. Continue?", @"Para inyectar FrameLimiterV es necesario re-firmar el ejecutable ad-hoc. No hagas esto en juegos multijugador con anti-cheat. ¿Deseas continuar?"],
            @"alert.resign_btn":        @[@"Re-sign & enable", @"Re-firmar y activar"],
            @"alert.outdated_t":        @[@"Steam updated this game", @"Steam actualizó este juego"],
            @"alert.outdated_m":        @[@"The FrameLimiterV wrapper was overwritten by an update. Reactivate FrameLimiterV before launching?", @"El wrapper de FrameLimiterV fue sobrescrito por una actualización. ¿Reactivar FrameLimiterV antes de abrir?"],
            @"alert.reactivate_play":   @[@"Reactivate & Play", @"Reactivar y jugar"],
            @"alert.play_no_limit":     @[@"Launch without limit", @"Abrir sin limitar"],

            // ---- Hotkeys ----
            @"hk.title":                @[@"Keyboard Hotkeys", @"Atajos de teclado"],
            @"hk.subtitle":             @[@"Change the FPS limit instantly without leaving the game (works in fullscreen)", @"Cambia el límite de FPS al instante sin salir del juego (funciona en pantalla completa)"],
            @"hk.native_ok":            @[@"✓ Native hotkey active (no extra permissions)", @"✓ Atajo nativo activo (sin permisos extra)"],
            @"hk.reserved_t":           @[@"Shortcut reserved by macOS", @"Combinación reservada por macOS"],
            @"hk.open_ax":              @[@"Open Accessibility", @"Abrir Accesibilidad"],
            @"hk.quick_lbl":            @[@"QUICK HOTKEY", @"ATAJO RÁPIDO"],
            @"hk.change":               @[@"Change", @"Cambiar"],
            @"hk.reset":                @[@"Reset", @"Restablecer"],
            @"hk.toggle_t":             @[@"Toggle between 2 limits", @"Alternar entre 2 límites"],
            @"hk.toggle_d":             @[@"Switches back and forth between A and B on each press", @"Cambia ida y vuelta entre A y B con cada pulsación"],
            @"hk.cycle_t":              @[@"Cycle presets", @"Ciclar presets"],
            @"hk.cycle_d":              @[@"Steps through these caps in order on each press", @"Recorre estos topes en orden con cada pulsación"],
            @"hk.custom_pairs":         @[@"Custom pairs: %@", @"Pares propios: %@"],
            @"hk.all_global":           @[@"All games in your library use the global hotkey (%@).", @"Todos los juegos de la biblioteca usan el atajo global (%@)."],
            @"hk.esc_tip":              @[@"Navigation tip: press Esc in any game detail view to return to Library.", @"Consejo de navegación: pulsa Esc en cualquier vista de detalle para volver a Biblioteca."],
            @"hk.rec_prompt":           @[@"Press shortcut... (Esc)", @"Pulsa combinación... (Esc)"],
            @"hk.rec_need_mod":         @[@"Include at least ⌘, ⌥, or ⌃ (a bare key or Shift alone is not allowed).", @"Incluye al menos ⌘, ⌥ o ⌃ (no se admite una tecla sola ni solo Shift)."],
            @"hk.rec_reserved":         @[@"Combination reserved by macOS.", @"Combinación reservada por macOS."],

            // ---- Energy & Heat ----
            @"en.title":                @[@"Energy & Heat", @"Energía y Calor"],
            @"en.subtitle":             @[@"Automatic FPS control based on power source and temperature", @"Control automático de FPS según energía y temperatura"],
            @"en.batt_t":               @[@"Automatic Battery Mode", @"Modo Batería Automático"],
            @"en.batt_d":               @[@"When plugged in, games use your normal FPS. When unplugged, drops to each game's «On battery» limit and restores it when plugged back in.", @"Enchufado usa tus FPS normales. Al desenchufar, baja al límite «En batería» elegido en cada juego y lo restaura al volver a enchufar."],
            @"en.therm_t":              @[@"Thermal Protection", @"Protección Térmica"],
            @"en.therm_d":              @[@"If your Mac reaches Serious or Critical temperature, steps FPS down (60 → 30 → 20 → 15) and restores them once cooled.", @"Si tu Mac alcanza temperatura Alta o Crítica, baja los FPS por escalones (60 → 30 → 20 → 15) y los restaura al enfriarse."],
            @"en.prio_h":               @[@"PRIORITY & EFFECTIVE STATUS", @"PRIORIDAD Y ESTADO EFECTIVO"],
            @"en.prio_sub":             @[@"Order in which the final cap is decided (#1 always takes precedence):", @"Orden en que se decide el tope final (el n.º 1 manda siempre):"],
            @"en.step1":                @[@"1. Background", @"1. Segundo plano"],
            @"en.step2":                @[@"2. Manual / Hotkey", @"2. Manual / Atajo"],
            @"en.step3":                @[@"3. Battery", @"3. Batería"],
            @"en.step4":                @[@"4. Thermal Guard", @"4. Protección Térmica"],
            @"en.power_fmt":            @[@"Current power: %@", @"Estado actual: %@"],
            @"en.therm_fmt":            @[@"Current temperature: %@", @"Temperatura actual: %@"],
            @"en.eff_thermal":          @[@"🔥 Thermal Protection active (cap %ld FPS)", @"🔥 Protección Térmica interviniendo (tope %ld FPS)"],
            @"en.eff_battery":          @[@"⚡ Battery Mode active · Applying each game's battery limit", @"⚡ Modo Batería activo · Aplicará el límite en batería de cada juego"],
            @"en.eff_off":              @[@"Automations off · Only per-game manual limits apply", @"Automatizaciones apagadas · Solo aplican los límites manuales de cada juego"],
            @"en.eff_idle":             @[@"✓ No active throttling · Each game uses its normal limit", @"✓ Sin recortes activos · Cada juego usa su límite normal"],
            @"en.open_cfg":             @[@"Open config folder", @"Abrir carpeta de configuración"],
            @"hw.batt_pct":             @[@"On battery (%ld%%)", @"Con batería (%ld%%)"],
            @"hw.batt":                 @[@"On battery", @"Con batería"],
            @"hw.ac_pct":               @[@"Plugged in (%ld%%)", @"Conectado a corriente (%ld%%)"],
            @"hw.ac":                   @[@"Plugged in", @"Conectado a corriente"],
            @"hw.th_nom":               @[@"Normal", @"Normal"],
            @"hw.th_fair":              @[@"Moderate", @"Moderada"],
            @"hw.th_ser":               @[@"High", @"Alta"],
            @"hw.th_crit":              @[@"Critical", @"Crítica"],

            // ---- Themes ----
            @"th.title":                @[@"Themes", @"Temas"],
            @"th.subtitle":             @[@"Choose a palette or drag & drop .json files to add custom themes", @"Elige una paleta o arrastra archivos .json para agregar temas propios"],
            @"th.add_tip":              @[@"Import a .json file or create an example template.", @"Importa un archivo .json o crea una plantilla de ejemplo."],
            @"th.remove_tip":           @[@"Built-in themes are protected; you can only remove imported .json themes.", @"Los 5 temas base están protegidos; solo puedes quitar temas .json agregados por ti."],
            @"th.active":               @[@"Active", @"Activo"],
            @"th.menu_import":          @[@"Import .json file...", @"Importar archivo .json..."],
            @"th.menu_tpl":             @[@"Create template (mi-tema-ejemplo.json)", @"Crear plantilla (mi-tema-ejemplo.json)"],
            @"th.panel_msg":            @[@"Select one or more theme files (.json)", @"Selecciona uno o más archivos de tema (.json)"],
            @"th.tpl_err_t":            @[@"Could not create template", @"No se pudo crear la plantilla"],
            @"th.imp_err_t":            @[@"Could not import theme", @"No se pudo importar el tema"],
            @"th.only_json":            @[@"%@ (only .json files are supported)", @"%@ (solo se admiten archivos .json)"],

            // ---- Steam Import ----
            @"st.title":                @[@"Import from Steam", @"Importar desde Steam"],
            @"st.subtitle":             @[@"Scans your Steam libraries for compatible games (Apple Silicon & Intel).", @"Escanea tus bibliotecas de Steam buscando juegos compatibles (Apple Silicon e Intel)."],
            @"st.scan":                 @[@"Scan", @"Escanear"],
            @"st.select_all":           @[@"Select all", @"Marcar todos"],
            @"st.deselect_all":         @[@"Deselect all", @"Desmarcar todos"],
            @"st.import_sel":           @[@"Import selected", @"Importar seleccionados"],
            @"st.scanning":             @[@"Searching compatible games in Steam...", @"Buscando juegos compatibles en Steam..."],
            @"st.none_found":           @[@"No new compatible games found in your Steam libraries.", @"No se encontraron juegos compatibles nuevos en tus bibliotecas de Steam."],
            @"st.found_fmt":            @[@"%lu compatible game(s) found to import:", @"%lu juego(s) compatible(s) encontrado(s) para importar:"],
            @"st.sign_ok":              @[@"Signed OK", @"Firma OK"],
            @"st.sign_ok_tip":          @[@"Ready to limit without re-signing.", @"Listo para limitar sin re-firmar."],
            @"st.hardened":             @[@"Hardened", @"Hardened"],
            @"st.hardened_tip":         @[@"Uses Hardened Runtime; requires local ad-hoc re-signing confirmation when enabled.", @"Usa Hardened Runtime; requiere confirmar re-firma local ad-hoc al activarlo."]
        };
    });
    return dict;
}

+ (NSString *)stringForKey:(NSString *)key {
    NSArray<NSString *> *pair = [self table][key];
    if (!pair || pair.count < 2) return key;
    return [self isSpanish] ? pair[1] : pair[0];
}

@end
