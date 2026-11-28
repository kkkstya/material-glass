# Plasma M3

A **KDE Plasma 6** desktop shell and theme inspired by **Material Design 3 Expressive**, combined with Liquid Glass surfaces and iridescent Google / Gemini accents.

Target environment: Ubuntu 26.04, Plasma 6.6, Qt 6.10, **Wayland only**. X11 sessions are not supported as Plasma is phasing X11 out.

> Status: Stages 1–4 are implemented and verified with linters, SVG rendering checks, and `plasmoidviewer`. See [Progress](#progress) for details.

---

## Design Principles

1. **Strict M3 minimalism.** Every number, token, and color role is taken from the Material 3 / M3 Expressive specification — no ad-hoc eyeballing.
2. **Explicit departures.** M3 does not define glass surfaces, desktop window titlebars, or iridescent gradients. Every extension beyond the spec is explicitly marked as **Project decision (not M3)**.
3. **Color and glass guide attention, not decoration.** Vivid accents and the Gemini gradient are reserved for hero surfaces and focus/active indicators.
4. **Legibility over effects.** Text contrast is at least **4.5:1** and large UI elements at least **3:1**. Disabling glass or motion leaves a clean, fully functional M3 interface.

---

## Color

### Neutral Base

All surfaces use **neutral M3 tonal roles** (`surface`, `surface container lowest … highest`) with zero hue tint. Following M3 rules, the main content area is `surface` and navigation chrome is `surface container`. Primary text uses `on surface`, secondary text uses `on surface variant`.

### Multi-Accent Google Palette

*Project decision (not M3):* instead of a single seed color, accents are split across the four Google brand colors. Each seed generates its own HCT tonal palette (via Material Color Utilities), preserving M3 contrast guarantees for every role pair.

| Color | Seed | M3 Role | Usage |
|---|---|---|---|
| Blue | `#4285F4` | `primary` | primary actions, selection, links, focus |
| Red | `#EA4335` | `tertiary` | subtle secondary emphasis |
| Yellow | `#FBBC04` | custom (`warning`) | warnings, category icons |
| Green | `#34A853` | custom (`success`) | success states, active states, category icons |

`error` remains the standard M3 error role.

### Iridescent Gemini Gradient

*Project decision (not M3):* an animated gradient built from the same four colors sits on top of the palette.

- **Where:** hero details only — glass rims and highlights, focus outlines, active indicators, and the launcher button. Never used on text or large surface fills.
- **Motion:** drifts slowly at rest (tens of seconds per cycle). On hover, focus, or open, it speeds up and pulls toward the pointer.
- **Reduced motion:** freezes completely when system animations are disabled.

### Themes

Both **Plasma M3 Dark** and **Plasma M3 Light** are generated from the same token pipeline. Dark mode is tuned first, as glass and iridescent rims stand out best on dark surfaces.

---

## Liquid Glass

*Project decision (not M3):* M3 differentiates surfaces by tone rather than transparency. Glass is our main deliberate departure from the specification.

### Scope

- **Shell chrome:** both floating panel islands, applet popups, quick settings, launcher, notifications, and volume/brightness OSDs.
- **Application windows remain opaque** M3 tonal surfaces so text stays crisp on any wallpaper.

### Layer Stack

Glass is composed of five layers split between KWin and QML. Because Wayland clients cannot read pixels behind their windows, everything touching the background lives in KWin while the rest is drawn directly in QML.

| # | Layer (bottom to top) | Where | Implementation |
|---|---|---|---|
| 1 | **Background blur** behind the rounded shape | KWin | stock KWin blur, later replaced by our effect |
| 2 | **Refraction (lens):** background bends near edges like thick glass | KWin | custom C++/GLSL effect (`kwin/glass`) |
| 3 | **Tonal tint:** semi-transparent `surface container` for legibility | QML / SVG | Plasma desktop theme / QML |
| 4 | **Iridescent rim:** Gemini colors with drift and pointer tracking | QML | `QtQuick.Shapes` / shader |
| 5 | **Top highlight** and subtle specular edge | QML / SVG | `QtQuick.Shapes` / SVG |

**Implementation order:** layers 3–5 ship with the islands on top of stock KWin blur so a complete, live shell works immediately. The custom KWin effect follows to add refraction (layers 1–2) and bottom window corner rounding.

### Fallbacks

- **Custom KWin effect unavailable** (not built for current Plasma version or weak GPU): stock KWin blur + QML layers 3–5.
- **Transparency / compositing disabled:** opaque `surface container` (pure M3).

---

## Desktop Layout

```
┌─────────────────────────────────────────────────────────┐
│                                    ╭──────────────────╮ │
│                                    │ ▤ ◔ ⌁   12:45   │ │  ← status island
│                                    ╰──────────────────╯ │
│                                                         │
│                                                         │
│                                                         │
│              ╭────────────────────────────╮             │
│              │ ✦  ▢  ▢  ▢  ▢  ▢  ▢       │             │  ← app island
│              ╰────────────────────────────╯             │
└─────────────────────────────────────────────────────────┘
```

- **App island** — floating glass pill at the bottom center: launcher button, pinned apps, and running tasks. The launcher opens upward from the island.
- **Status island** — floating glass pill at the top right: system tray, status icons, and clock. Clicking opens **Quick Settings**.
- Neither island touches screen edges or spans the full width.

### Islands and Maximized Windows

Because window control buttons also sit in the top-right corner, the status island must never cover them:

- **The status island stays visible** and reserves a narrow strip at the top (~44 px), like an Android status bar. Maximized windows start below it, so close/maximize buttons are never obscured.
- **The app island dodges windows** (`dodgewindows`): hides when a window overlaps it and reappears on hover at the bottom edge.

> **Note:** On Wayland, a reserved panel strut spans the full screen width, leaving an open wallpaper strip to the left and center above maximized windows. Once evaluated in daily use, we may add an optional compact active-window / media indicator there or make the top strut configurable.

### Quick Settings

Modeled after M3 Expressive tiles ([reference 03](docs/references/03-m3-quick-settings-tiles.png)):

- mixed shapes: wide pills and compact rounded squares that morph radius on state change;
- active tiles filled with tonal accent containers, inactive tiles with neutral `surface container`;
- brightness and volume sliders;
- media card at the bottom when playback is active.

---

## Shape

M3 Expressive corner radius scale:

| Token | Value |
|---|---|
| None | 0 dp |
| Extra small | 4 dp |
| Small | 8 dp |
| Medium | 12 dp |
| Large | 16 dp |
| Large increased | 20 dp |
| Extra large | 28 dp |
| Extra large increased | 32 dp |
| Extra extra large | 48 dp |
| Full | pill (`height / 2`) |

Component mapping (*project decision, using the M3 scale*):

| Component | Radius |
|---|---|
| Panel islands, buttons, search field | Full |
| Popups, quick settings, launcher | Extra large / Extra large increased (28–32 dp) |
| Quick settings tiles | Full (active) / Large increased (inactive) |
| Notifications, cards | Large (16 dp) |
| Application windows | Medium (12 dp); 0 dp when maximized, fullscreen, or tiled |
| Menus | Extra small / Small |

Core M3 shape rules:

- **Nested corners:** `inner radius = outer radius − padding`. Never repeat the parent's radius on nested containers.
- **Dense content containers** (lists, tables) avoid large/full radii so content is never clipped.
- **Grouped lists** ([reference 04](docs/references/04-android-settings-list.png)): large outer corners on the group, small corners between adjacent items.

---

## Motion

M3 Expressive spring tokens (Compose reference values). Because QML has no spring physics directly matching M3 parameters, QML components use the official M3 cubic-bezier + duration fallback derived from these tokens.

| Token | Damping | Stiffness | Usage |
|---|---|---|---|
| Fast spatial | 0.6 | 800 | small controls: tiles, buttons, switches |
| Default spatial | 0.8 | 380 | popups, islands |
| Slow spatial | 0.8 | 200 | full-screen transitions: launcher, lock screen |
| Fast effects | 1.0 | 3800 | color and opacity on small controls |
| Default effects | 1.0 | 1600 | color and opacity |
| Slow effects | 1.0 | 800 | full-screen scrims |

- **Spatial** motion (position, size, shape morphing) may overshoot slightly.
- **Effects** motion (color, opacity) is critically damped with zero overshoot.

---

## Typography

- **Google Sans** (and Google Sans Flex) — primary UI font (SIL OFL 1.1).
- **Google Sans Code** — monospace font (SIL OFL 1.1).
- Standard M3 type scale: `display` / `headline` / `title` / `body` / `label` × `large` / `medium` / `small`.
- **Emphasized styles** (heavier weight at the same size) are reserved for accents: selected items, headings, primary buttons.

Example: `Label large` — 14 sp / 20 sp, tracking 0.1 sp, Medium (Bold for emphasized).

---

## Icons

- **System & symbolic icons** — [Material Symbols](https://fonts.google.com/icons) (**Rounded**, Apache 2.0).
- **Application icons** — *project decision:* a custom icon set styled like Android Settings: colored accent circles with white or tonal Material Symbols glyphs, with an automatic fallback for uncovered apps.

---

## Windows

*Project decision (not M3):* M3 does not define desktop window titlebars.

- **Unified header:** titlebar blends seamlessly into the toolbar using `surface container`, with no separator line.
- **Right-aligned controls:** minimize / maximize / close as circular M3 tonal icon buttons (ChromeOS-style).
- **Window corners:** Medium (12 dp) on all four corners.

### Window Decoration

A **custom C++ `KDecoration3` plugin written from scratch** rather than a Breeze fork — clean unified header, three animated tonal buttons, shadows, and minimal settings.

### Window Corner Rounding

Window decorations can only round the **top** corners; client areas draw their own bottom corners. All four corners are rounded by our **KWin effect** (`kwin/glass`), with rounding automatically disabled for **maximized, fullscreen, and tiled** windows.

### Application Style

A **custom C++ `QProxyStyle` layered over stock Breeze** instead of forking Breeze's entire codebase. We override only M3 controls while Breeze continues handling rare widgets:

- pill buttons (`filled` / `tonal` / `outlined` / `text`);
- M3 switches, checkboxes, and radio buttons;
- M3 text inputs and pill search bars;
- pill tabs and navigation rail ([Google Fonts reference](docs/references/02-google-fonts-google-sans.png));
- clean M3 scrollbars.

**Animations:** short, smooth state transitions in `QStyle`; spring motion stays in the QML shell where it fits naturally.

### Kirigami / QQC2 and GTK

Many native Plasma 6 apps (System Settings, Discover, etc.) are built with Qt Quick / Kirigami rather than Qt Widgets:

- **QQC2:** standard controls are rendered via `qqc2-desktop-style` through `QStyle`, inheriting our style automatically.
- **Kirigami:** cards, grouped lists, and switches live in QML and receive a dedicated styling layer driven by the same tokens.
- **GTK3 / GTK4:** generated `gtk.css` from the same M3 tokens for browsers, GNOME apps, and Electron apps.

---

## Roadmap & Progress

| # | Stage | Status | Scope |
|---|---|---|---|
| 1 | **Foundation** | ✅ Done | M3 tokens (`tokens/`), HCT palette generator from four Google seeds, `PlasmaM3Dark` / `PlasmaM3Light` KDE color schemes, `Tokens.qml`, font installer |
| 2 | **Plasma Style** | ✅ Done | Geometric SVG generator (`plasma-m3`): islands, popups, tooltips, desktop widgets, dock tasks, list items across 3 glass tiers (`translucent/`, default, `opaque/`) |
| 3 | **Islands** | ✅ Done | Two-island Global Theme layout + shared QML components (`GlassSurface`, `GeminiRim`, `Symbol`, `Tile`, `SliderTile`, `IconButton`, `SearchField`) |
| 4 | **Quick Settings & Launcher** | ✅ Done | `plasmam3.quicksettings` (status icons + tile drawer + sliders + MPRIS media) and `plasmam3.launcher` (search, all apps grid, KRunner, Meta key) |
| 5 | **KWin Effect** | ⏳ Planned | Custom C++/GLSL blur + glass refraction (layers 1–2), 4-corner window rounding, fallbacks |
| 6 | **Icons** | ⏳ Planned | Material Symbols KDE icon theme + circular app icons |
| 7 | **Window Decoration** | ⏳ Planned | Clean C++ `KDecoration3` plugin from scratch |
| 8 | **Application Style** | ⏳ Planned | C++ `QProxyStyle` over Breeze |
| 9 | **Kirigami & GTK** | ⏳ Planned | Kirigami styling layer + generated GTK3/GTK4 `gtk.css` |
| 10 | **Login & Lock** | ⏳ Planned | SDDM theme, lock screen, splash screen, logout dialog |
| 11 | **Global Theme** | 🟡 Partial | Look-and-Feel packages (`Plasma M3 Dark` / `Light`) and `install.sh` ready; login/lock/splash currently fall back to Breeze |

---

## Build & Installation

Generated assets (color schemes, SVGs, `Tokens.qml`, Global Theme packages) are committed to the repository, so Python is not required to install.

```bash
./install.sh --fonts                 # install files + Google Sans, Google Sans Code, Material Symbols
./install.sh --apply dark            # apply Plasma M3 Dark (keeps your current panels)
./install.sh --apply dark --layout   # apply and replace your panels with the two islands
./install.sh --uninstall             # remove everything installed by the script
```

> **Warning:** `--layout` replaces your current panel layout.

Rebuild generated assets after editing `tokens/*.json`:

```bash
python3 -m venv .venv && .venv/bin/pip install -r tools/requirements.txt
.venv/bin/python tools/build.py
```

Preview a plasmoid standalone without changing your desktop layout:

```bash
./install.sh && plasmoidviewer -a plasmam3.quicksettings
```

### Known Limitations (Stages 1–4)

1. **Animated popup rim alignment:** `GeminiRim` uses a negative `frameMargin: 12` to overlay the static SVG dialog rim; needs live visual verification across DPI scales.
2. **Island height assumption:** `panel-background` uses a 22 px corner radius to form a full pill at the default 44 px panel height; changing panel height alters pill proportions.
3. **System tray overlap:** The stock system tray still displays its built-in network, audio, and battery icons alongside `plasmam3.quicksettings` until hidden in tray settings.
4. **Dark mode tile:** Currently switches the KDE color scheme (`PlasmaM3Dark` / `PlasmaM3Light`) rather than applying the full Global Theme.
5. **Private Plasma QML modules:** `Backends.qml` relies on Plasma's internal applet modules (network, Bluetooth, DND, Night Light, audio, brightness, power profiles, MPRIS), which may change between Plasma releases.

---

## Repository Structure

```
plasma-m3/
├── tokens/            # M3 design tokens: color, shape, motion, typography
│   └── generated/     # generated M3 color role schemes (JSON)
├── tools/             # build.py, m3build/ generators, font installer
├── color-schemes/     # KDE color schemes (.colors, generated)
├── plasma/
│   ├── desktoptheme/  # Plasma style SVGs (generated)
│   ├── look-and-feel/ # Global Theme packages (generated)
│   ├── shared/m3/     # shared QML components & Tokens.qml
│   └── plasmoids/     # quick settings & launcher plasmoids (QML)
├── kwin/              # (Stages 5, 7) C++/GLSL glass effect & KDecoration3
├── style/             # (Stage 8) C++ QProxyStyle over Breeze
├── gtk/               # (Stage 9) GTK3/GTK4 gtk.css
├── icons/             # (Stage 6) icon theme
├── sddm/              # (Stage 10) SDDM login theme
├── docs/references/   # visual design references
└── install.sh
```

---

## Development Tools

| Task | Tools |
|---|---|
| Theme & plasmoid debugging | `plasmathemeexplorer`, `plasmoidviewer`, `kpackagetool6` |
| SVG | `inkscape`, `rsvg-convert`, `scour`, `magick` |
| QML | `qmllint`, `qmlformat`, `qmlls` (`/usr/lib/qt6/bin`) |
| C++ (Stages 5, 7, 8) | `cmake`, `extra-cmake-modules`, `ninja`, `g++`, Qt 6 dev, `libplasma-dev`, `libkdecorations3-dev`, `kwin-dev` |
| Generators | `python3`, `venv`, `pip` |

---

## Design References

Stored in [`docs/references/`](docs/references/):

| Reference | Takeaways |
|---|---|
| ![](docs/references/01-gemini-input.png) | **Gemini:** restrained dark pill-rounded input field, minimal chrome |
| ![](docs/references/02-google-fonts-google-sans.png) | **Google Fonts:** Google Sans typography, labeled navigation rail, pill tabs, tonal selection, primary CTA button |
| <img src="docs/references/03-m3-quick-settings-tiles.png" width="320"> | **M3 Expressive tiles:** mixed pill/squircle shapes, tonal fills, thick slider |
| <img src="docs/references/04-android-settings-list.png" width="220"> | **Android 16 Settings:** grouped list cards, circular colorful category icons, pill search bar |

---

## License

This project is licensed under **GPL-3.0-or-later** — see [LICENSE](LICENSE). Because the planned KWin effect links against GPL-licensed KWin internals, keeping a single GPL-3.0-or-later license across the repository keeps licensing straightforward.

### Third-Party Resources

- **Google Sans**, **Google Sans Flex**, **Google Sans Code** — SIL Open Font License 1.1 (not bundled; downloaded per-user by `tools/install-fonts.sh`).
- **Material Symbols** — Apache License 2.0 (compatible with GPL-3.0).
- **Breeze** — used as a runtime base style only; no Breeze source code is copied.
