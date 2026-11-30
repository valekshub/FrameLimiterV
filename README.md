<div align="center">

<p>
  <strong>English</strong> &nbsp;·&nbsp; <a href="./README.es.md">Español</a>
</p>

<img src="./assets/AppIcon.png" alt="FrameLimiterV Icon" width="112" height="112" />

<h1>FrameLimiterV</h1>

<p>
  <strong>Native macOS Universal FPS limiter for Metal &amp; OpenGL games.</strong><br/>
  Lower thermals, prevent thermal throttling, and extend battery life — with live pacing, fullscreen hotkeys, and full Steam Overlay support.
</p>

<p>
  <a href="https://github.com/valekshub/FrameLimiterV/releases/latest">
    <img src="https://img.shields.io/badge/Download-FrameLimiterV%20v3.9-30D158?style=for-the-badge&logo=apple&logoColor=white" alt="Download FrameLimiterV" />
  </a>
</p>

<p>
  <img src="https://img.shields.io/badge/macOS-13.0%2B-000000?style=flat-square&logo=apple&logoColor=white" alt="macOS 13.0+" />
  <img src="https://img.shields.io/badge/Arch-Universal%20(arm64%20%2B%20x86__64)-0A84FF?style=flat-square" alt="Universal arm64 + x86_64" />
  <img src="https://img.shields.io/badge/Graphics-Metal%20%26%20OpenGL-FF9F0A?style=flat-square" alt="Metal & OpenGL" />
  <img src="https://img.shields.io/badge/License-MIT-6E6E73?style=flat-square" alt="MIT License" />
</p>

<br/>

<table>
  <tr>
    <td width="50%" align="center" valign="top">
      <img src="./docs/media/en/01-hero-dark.png" alt="FrameLimiterV Library in idle state" width="100%" />
      <br/>
      <sub><strong>Idle</strong> — Grayscale cards and sidebar status <code>● Idle</code>.</sub>
    </td>
    <td width="50%" align="center" valign="top">
      <img src="./docs/media/en/01b-library-active.webp" alt="FrameLimiterV Library with Cyberpunk 2077 active" width="100%" />
      <br/>
      <sub><strong>Active game</strong> — Full-color card with live cap (<code>ACTIVE · 5 FPS</code> in background) and active sidebar status.</sub>
    </td>
  </tr>
</table>

</div>

<br/>

---

## Why FrameLimiterV?

Many macOS games ignore V-Sync, reset their frame cap on launch, or burn power rendering uncapped menus in the background. **FrameLimiterV** paces frames natively via `mach_wait_until` (zero busy-wait) and adapts automatically to your power source and thermals.

| Scenario | Without FrameLimiterV | With FrameLimiterV |
| :--- | :--- | :--- |
| **Heat & Fan Noise** | Runs uncapped; triggers thermal throttling on fanless Macs | **Thermal Protection** steps down FPS (`60 → 30 → 20 → 15`) and restores on cool-down |
| **Playing on Battery** | Drains battery at full render load | **Automatic Battery Mode** drops to your per-game battery cap when unplugged |
| **Minimized / Another Space** | Keeps rendering at full GPU load | **Live Background Cap (`10 / 5 / 1 FPS`)** while hidden or inactive |
| **Steam Overlay & Achievements** | Often broken by naive env overrides | **Preserved** (`DYLD_INSERT_LIBRARIES` appended cleanly) + external drive scan |
| **Live Tuning** | Requires restarting the game | **Instant live reload** via presets, custom FPS, menu bar, or fullscreen hotkey |

---

## Smart Energy & Thermal Automation

<table>
  <tr>
    <td width="52%" valign="top">
      <img src="./docs/media/en/02-energy-thermal.png" alt="Energy and Heat Automation" width="100%" />
    </td>
    <td width="48%" valign="top">
      <h3>Designed for silent, cool sessions</h3>
      <p><strong>🔥 Thermal Protection</strong><br/>
      Monitors macOS thermal pressure in real time. Under <em>Serious</em> or <em>Critical</em> heat, automatically steps FPS down (<code>60 → 30 → 20 → 15</code>) and restores your cap once cooled.</p>
      <p><strong>🔋 Automatic Battery Mode</strong><br/>
      Uses your normal FPS when plugged in via <code>IOKit</code>, switches to each game's <em>On battery</em> cap (<code>30 / 20 / 15</code>) when unplugged, and restores it on AC.</p>
      <p><strong>🪟 Live Background Cap (<code>10 / 5 / 1 FPS</code>)</strong><br/>
      Automatically throttles rendering when minimized or moved to another Space, then snaps back on focus.</p>
      <p><strong>⚡ Clear Priority Chain</strong><br/>
      <code>1. Background → 2. Manual / Hotkey → 3. Battery → 4. Thermal Guard</code></p>
    </td>
  </tr>
</table>

---

## Performance, Immersion & Steam Integration

<table>
  <tr>
    <td width="50%" valign="top">
      <img src="./docs/media/en/03-game-detail.png" alt="Per-game FPS and Display Refresh Controls" width="100%" />
      <h4>Hybrid Metal + OpenGL &amp; Display-Aware Pacing</h4>
      <ul>
        <li><strong>Live Presets &amp; Custom FPS:</strong> <code>Off · 60 · 30 · 20 · 15</code> or any custom value with real-time divisibility badge for your display's actual refresh rate (<code>60 Hz</code>, <code>120 Hz</code> ProMotion, or external monitors).</li>
        <li><strong>Metal Performance HUD:</strong> Per-game toggle for Metal titles.</li>
        <li><strong>Steam Integration:</strong> Scans main and external Steam libraries (<code>libraryfolders.vdf</code>), launches via <code>steam://run/&lt;AppID&gt;</code>, and detects Steam updates (<em>Outdated</em>).</li>
      </ul>
    </td>
    <td width="50%" valign="top">
      <img src="./docs/media/en/04-hotkeys.png" alt="Native Fullscreen Global Hotkeys" width="100%" />
      <h4>Fullscreen Hotkeys Without Accessibility Permissions</h4>
      <ul>
        <li><strong>Native <code>RegisterEventHotKey</code>:</strong> Works inside fullscreen Metal and OpenGL games out of the box (default <code>⌥⌘L</code>) without requiring macOS Accessibility permissions.</li>
        <li><strong>Toggle or Cycle Modes:</strong> Switch back and forth between two custom caps (<code>A ⇄ B</code>), set per-game pairs, or cycle presets (<code>60 → 30 → 20 → Off</code>).</li>
        <li><strong>Menu Bar &amp; Safety Cooldown:</strong> Adjust FPS from the macOS menu bar (<code>NSStatusItem</code>) with a 2-second red cooldown on disk-writing toggles to prevent accidental double-clicks.</li>
      </ul>
    </td>
  </tr>
</table>

---

## Themes & Bilingual Interface

<table>
  <tr>
    <td width="55%" valign="top">
      <img src="./docs/media/en/05-themes.png" alt="Modular Theme System" width="100%" />
    </td>
    <td width="45%" valign="top">
      <h3>Make it yours — live</h3>
      <ul>
        <li><strong>5 Built-in Themes:</strong> <em>Obsidiana</em>, <em>Luz de Día</em>, <em>Bosque</em>, <em>Overdrive</em>, and <em>Minimal</em> with automatic light/dark native AppKit appearance.</li>
        <li><strong>Custom <code>.json</code> Themes:</strong> Drag &amp; drop any <code>.json</code> file into the Themes view (or drop it in <code>~/.framelimiter/themes/</code>) with automatic contrast calculation.</li>
        <li><strong>Bilingual (English / Español):</strong> Language picker on first launch and instant <code>EN | ES</code> switcher in the sidebar.</li>
      </ul>
    </td>
  </tr>
</table>

<details>
<summary><strong>Example custom theme (<code>~/.framelimiter/themes/my-theme.json</code>)</strong></summary>

```json
{
  "id": "sunset_soft",
  "name": "Sunset Soft",
  "subtitle": "Warm & relaxed",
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

## Compatibility & Installation

- **Platform:** **macOS 13.0 Ventura or later** (macOS only; no Windows or Linux support).
- **Architectures (Universal Binary):** **Apple Silicon (`arm64`)** (M1–M5) and **Intel (`x86_64`)** Macs, supporting `arm64`, `x86_64` (including Rosetta 2), and universal games.
  > *Testing note:* Compiled as Universal (`arm64` + `x86_64`) and validated primarily on Apple Silicon. Reports from Intel Mac users are welcome in Issues.
- **Graphics APIs:** **Metal** (`CAMetalLayer`, including **MoltenVK** when presenting via `CAMetalLayer`) and **OpenGL** (`NSOpenGLContext` / `CGLFlushDrawable`).
- **Not supported:** Legacy 32-bit apps, backends outside `CAMetalLayer` / `NSOpenGLContext` / `CGLFlushDrawable`, and binaries with the `__RESTRICT` segment.

> [!CAUTION]
> **Do not use FrameLimiterV on multiplayer games with anti-cheat** (VAC, Easy Anti-Cheat, BattlEye, etc.). It injects a dynamic library (`DYLD_INSERT_LIBRARIES`) and ad-hoc re-signs Hardened Runtime executables when authorized by the user, which anti-cheat systems may flag as binary tampering.

### Download & First Launch

1. Download **`FrameLimiterV-universal.zip`** from [**Releases**](https://github.com/valekshub/FrameLimiterV/releases/latest), unzip it, and move `FrameLimiterV.app` to `/Applications/`.
2. Clear the macOS download quarantine attribute (required because the app is ad-hoc signed without a paid Apple Developer notarization):

```bash
xattr -dr com.apple.quarantine /Applications/FrameLimiterV.app
```

> [!IMPORTANT]
> **Required macOS Permission:** When enabling the limiter on a game for the first time, grant **App Management** (*System Settings → Privacy & Security → App Management*) so FrameLimiterV can safely install and restore the wrapper inside the `.app` bundle. **Accessibility permission is not required.**

<details>
<summary><strong>Build from Source (Xcode Command Line Tools)</strong></summary>

```bash
# Install Command Line Tools if needed
xcode-select --install

# Build Universal binary (build/FrameLimiterV.app)
make build

# Build and install to /Applications/FrameLimiterV.app
make install-app

# Package release archive (build/FrameLimiterV-universal.zip)
make release
```

</details>

<details>
<summary><strong>Project Structure &amp; User Guides</strong></summary>

```text
├── Makefile
├── assets/                  # App icon (.icns / .png)
├── docs/media/              # README screenshots (en / es)
├── minimal_metal_app/       # Minimal Metal regression harness
├── scripts/
│   ├── build.sh             # Universal (arm64 + x86_64, macOS 13.0+) build script
│   └── install-lsenv.sh     # Safe wrapper installer/uninstaller with rollback
├── src/
│   ├── Engine/              # frame_limiter.m (dylib) & wrapper.c
│   ├── System/              # Bundle inspector, IOKit, hotkeys, launcher
│   ├── Domain/              # Models, persistence, localizer, icon cache, policy engine
│   └── UI/                  # Modular AppKit UI (Shell, Components, Modules)
└── tutorial/                # Step-by-step guides (Neutral Spanish)
```

- Full step-by-step guides (Neutral Spanish): [`tutorial/README.md`](./tutorial/README.md)
- Release history: [`CHANGELOG.md`](./CHANGELOG.md)

</details>

---

## Credits & License

- **Author & Maintainer:** **Valeks** — [github.com/valekshub](https://github.com/valekshub) · `valekshub@gmail.com`
- **Original Project:** Based on **[Aatricks/FrameLimiter](https://github.com/Aatricks/FrameLimiter)**, expanded with a modular AppKit UI, hybrid Metal + OpenGL engine, Steam Overlay preservation, per-game profiles, battery & thermal automation, native fullscreen hotkeys, bilingual UI, and custom themes.
- **License:** **MIT License** — see [`LICENSE`](./LICENSE).
