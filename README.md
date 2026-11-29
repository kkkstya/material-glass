# Material Glass

A **KDE Plasma 6** desktop shell and theme inspired by **Material Design 3 Expressive**, combined with Liquid Glass surfaces and iridescent Google / Gemini accents.

Target environment: Ubuntu 26.04, Plasma 6.6, Qt 6.10, **Wayland only**. X11 sessions are not supported as Plasma is phasing X11 out.

> Status: all 11 stages are implemented, built (including all C++ plugins), and verified locally. See [Roadmap & Progress](#roadmap--progress).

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

Both **Material Glass Light** and **Material Glass Dark** are generated from the same token pipeline, each with its own Plasma style (`material-glass-light` / `material-glass-dark`): glass tint, highlight, rim tones and the background contrast/intensity behind the glass are tuned per theme. **Current focus: the light theme on KWin's standard Blur** (clean matte light glass); Liquid Glass stays opt-in.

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

**Implementation order:** layers 3–5 ship with the islands on top of stock KWin blur so a complete, live shell works immediately. The custom KWin effect (`kwin/glass`, a fork of KWin's blur) then replaces stock blur and adds refraction with chromatic dispersion and an edge light (layers 1–2). Window corners are handled by the decoration, not by this effect.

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

- **The status island (48 px) stays visible** and reserves a strip at the top, like an Android status bar. Maximized windows start below it, so close/maximize buttons are never obscured.
- **The app island (56 px) is sticky** (always visible): large icons, comfortable padding; maximized windows end above it.
- Both heights fit the 24 px corner radius of `panel-background`: KSvg's FrameSvg never shrinks corner tiles, so an island must be at least 48 px high to stay a clean pill.
- The stock tray applets that the quick settings island replaces (network, volume, Bluetooth, battery, brightness, media) are moved into the tray's overflow by the layout script; they stay loaded for media keys and OSDs.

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
- **Folders and files** — full-color icons in the Google Drive / ChromeOS spirit: filled rounded folders in Google blue with filled emblems for special folders; document cards with a colored badge per type (PDF red, sheets green, text blue, slides/archives yellow, code slate). Outline glyphs are kept only as `*-symbolic` icons for toolbars, sidebars and menus.
- **Application icons** — *project decision:* vivid Android-Settings-style circles in the Google colors with filled (`FILL=1`) Material Symbols, with an automatic fallback for uncovered apps.
- **Symbols inside the shell** (quick settings, launcher, login, logout) are pre-rendered Material Symbols SVGs in `plasma/shared/m3/symbols`, tinted by `Kirigami.Icon`: no icon font has to be loaded by plasmashell or the greeter.

---

## Windows

*Project decision (not M3):* M3 does not define desktop window titlebars.

- **Unified header:** titlebar blends seamlessly into the toolbar using `surface container`, with no separator line.
- **Right-aligned controls:** minimize / maximize / close as circular M3 tonal icon buttons (ChromeOS-style).
- **Window corners:** Medium (12 dp) on all four corners.

### Window Decoration

A **custom C++ `KDecoration3` plugin written from scratch** rather than a Breeze fork — clean unified header, three animated tonal buttons, shadows, and minimal settings.

### Window Corner Rounding

KWin 6.6 clips a whole window — including the bottom corners drawn by the application — to the radius the decoration sets with `KDecoration3::Decoration::setBorderRadius()`. The Material Glass decoration sets **12 dp** and switches to square corners for **maximized, tiled and screen-edge-adjacent** windows (fullscreen windows have no decoration). No separate KWin effect is needed for corners.

### Application Style

A **C++ `QProxyStyle` named `MaterialGlass`, layered over stock Breeze** (`style/widgets`). It redraws whole controls (Breeze draws their parts internally, so primitives alone are not enough) and leaves everything else to Breeze:

- push buttons: fully rounded; default = filled (primary), others = tonal, flat = text; press morph full → medium;
- check boxes and radio buttons: M3 selection controls with state-layer halos;
- line edits: outlined M3 text field (medium corners, 2 px primary when focused);
- sliders: M3 Expressive slider (16 px track, bar handle, gaps, stop indicator);
- progress bars: M3 linear indicator (4 px track, gap).

Also overridden, for Dolphin and every Qt Widgets app: pill-shaped selection/hover in item views and sidebars (M3 navigation-drawer indicator), pill tabs with a tonal selected tab and no tab frame, thin pill scroll bars without a track, pill tool buttons, outlined M3 combo boxes, rounded M3 menus with pill item highlights, and no hard panel frames (separators become M3 dividers). Dolphin's classic menu bar is an app setting (Ctrl+M), not a style choice. **Animations:** none of our own yet; spring motion stays in the QML shell.

### Kirigami / QQC2 and GTK

Many native Plasma 6 apps (System Settings, Discover, etc.) are built with Qt Quick / Kirigami:

- **QQC2 style `org.kde.materialglass`** (`style/qqc2`): M3 versions of Button, ToolButton, CheckBox, RadioButton, Switch, TextField, Slider, ProgressBar, ItemDelegate, ScrollBar, Menu, MenuItem, ToolTip and ComboBox, written in QML; everything else falls back to `org.kde.desktop` (`import org.kde.desktop auto` in its qmldir). Enabled per session with `QT_QUICK_CONTROLS_STYLE` (`./install.sh --qqc2`).
- **GTK3 / GTK4:** generated `gtk.css` (libadwaita named colors mapped to M3 roles plus M3 shapes), installed next to your own `gtk.css` with an `@import` line (`./install.sh --gtk dark|light`).

---

## Roadmap & Progress

| # | Stage | Status | Scope |
|---|---|---|---|
| 1 | **Foundation** | ✅ Done | M3 tokens (`tokens/`), HCT palette generator from four Google seeds, `MaterialGlassDark` / `MaterialGlassLight` KDE color schemes, `Tokens.qml`, font installer |
| 2 | **Plasma Style** | ✅ Done | Geometric SVG generator (`material-glass-light`, `material-glass-dark`): islands, popups, tooltips, desktop widgets, dock tasks, list items across 3 glass tiers (`translucent/`, default, `opaque/`) |
| 3 | **Islands** | ✅ Done | Two-island Global Theme layout + shared QML components (`GlassSurface`, `GeminiRim`, `Symbol`, `Tile`, `SliderTile`, `IconButton`, `SearchField`) |
| 4 | **Quick Settings & Launcher** | ✅ Done | `materialglass.quicksettings` (status icons, battery pill, multi-display brightness, audio output switcher, expandable Wi-Fi/Bluetooth drawers, MPRIS media, live `Islands`/`Shelf` switcher) and `materialglass.launcher` (search, Pinned/All/Recent tabs, category filter chips, one-click pinning, KRunner, Meta key) |
| 5 | **KWin Effect** | ✅ Built | `kwin/glass`: fork of KWin 6.6.7's blur effect with a lens pass (refraction, chromatic dispersion, edge light) replacing the on-screen passes |
| 6 | **Icons** | ✅ Done | `icons/material-glass`: full-color folders (45) and file cards (140), unified white-squircle rainbow app icons, full monochrome KCM coverage for System Settings, Material Symbols Rounded outline icons |
| 7 | **Window Decoration** | ✅ Built | `kwin/decoration`: KDecoration3 plugin from scratch; merged title bar, round tonal buttons, 12 dp corners via `setBorderRadius`, M3 elevation shadows |
| 8 | **Application Style** | ✅ Built & tested | `style/widgets`: `MaterialGlass` QProxyStyle over Breeze |
| 9 | **Kirigami & GTK** | ✅ Done & tested | QQC2 style `org.kde.materialglass` + generated GTK3/GTK4 `gtk.css` |
| 10 | **Login & Lock** | 🟡 Partial | SDDM theme (verified in `sddm-greeter-qt6 --test-mode`), splash and logout screens; lock screen written but not loaded by Plasma 6.6 (see limitations) |
| 11 | **Global Theme** | ✅ Done | Look-and-Feel packages reference our splash, icon theme, widget style and decoration; `install.sh` covers every part |
| 12 | **Desktop Widgets & Layouts** | ✅ Done | 5 M3 Expressive desktop widgets (`Clock`, `Media`, `At a Glance`, `System Monitor`, `Calendar`), island `Divider`, and live `Islands` / `Shelf` layout switcher (in Quick Settings & `tools/switch-layout.sh`) |

---

## Build & Installation

Generated assets (color schemes, SVGs, icons, `gtk.css`, `Tokens.qml`, Global Theme packages) are committed to the repository, so Python is not required to install.

```bash
./install.sh --fonts                 # install files + Google Sans, Google Sans Code, Material Symbols
./install.sh --gtk light --qqc2      # GTK overrides and the QQC2 style for Kirigami apps
./install.sh --native                # build + install decoration, widget style, Liquid Glass (C++)
./install.sh --apply light           # apply Material Glass Light + Google Sans (keeps your current panels)
./install.sh --apply light --layout  # apply and replace your panels with the two islands
./install.sh --switch-layout shelf   # switch live between 'islands' and 'shelf' (keeps desktop widgets)
./install.sh --blur                  # use KWin's standard Blur (recommended for now)
./install.sh --glass                 # switch to Liquid Glass (after --native and a new login)
./install.sh --sddm                  # run SDDM pre-flight checks (default + software renderer) and print sudo command
./install.sh --check                 # check Plasma, Qt, fonts, and SDDM compatibility on this machine
./install.sh --uninstall             # remove everything installed by the script
```

> **Warning:** `--layout` replaces your current panel layout.

Native build requirements: `sudo apt install kwin-dev` (plus the packages listed in Development Tools). The KWin effect links against KWin internals: rebuild it after every Plasma update (`./install.sh --native`).

Rebuild generated assets after editing `tokens/*.json`:

```bash
python3 -m venv .venv && .venv/bin/pip install -r tools/requirements.txt
.venv/bin/python tools/build.py
```

Preview a plasmoid standalone without changing your desktop layout:

```bash
./install.sh && plasmoidviewer -a materialglass.quicksettings
```

### Known Limitations

1. **Island heights:** the 24 px panel radius assumes islands of at least 48 px; a lower panel would overlap its corner tiles.
2. **Tray duplicates:** hiding the stock tray applets relies on the layout script reaching the tray's inner containment (`SystrayContainmentId`); if a future Plasma changes that, hide them in the tray settings.
3. **Fonts:** `--apply` sets Google Sans only when fontconfig already lists it; run `--fonts` once first.
4. **Dark mode tile:** Switches the full Material Glass Global Theme (color scheme, Plasma style, and cached GTK3/GTK4 CSS overrides); falls back to color scheme + Plasma style if `plasma-apply-lookandfeel` is unavailable.
5. **Private Plasma QML modules:** `Backends.qml` relies on Plasma's internal applet modules (network, Bluetooth, DND, Night Light, audio, brightness, power profiles, MPRIS), which may change between Plasma releases.
6. **Lock screen:** Plasma 6.6 loads the lock screen from the shell package (`/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen`), not from Look-and-Feel packages. Our `lockscreen/` files keep Breeze's contract but are ignored until we ship them another way.
7. **Liquid Glass vs. Blur:** both effects provide the blur Wayland protocol; enable only one. `--glass` refuses to switch until KWin actually lists `materialglass_glass` (the plugin path is read at login), so the desktop never ends up without blur; `--blur` switches back. Shell surfaces report no corner radius, so the lens assumes `min(28 px, half the shorter side)` (exact for the islands and popups, approximate for tooltips).
8. **SDDM:** core greeter depends only on `QtQuick` (no Kirigami, `QtQuick.Shapes`, or `PathRectangle`; backdrop blur is loaded dynamically only on hardware-accelerated GPUs with `QtQuick.Effects`, with a clean frosted fallback on `QT_QUICK_BACKEND=software`). Install safely via `sudo ./tools/install-sddm.sh` which verifies `sddm-greeter-qt6`, runs pre-flight checks in default and software modes, sets `a+rX` permissions, and installs Google Sans system-wide.

---

## Repository Structure

```
material-glass/
├── tokens/              # M3 design tokens: color, shape, motion, typography
│   └── generated/       # generated M3 color role schemes (JSON)
├── tools/               # build.py, m3build/ generators, font/GTK/QQC2 installers
├── color-schemes/       # KDE color schemes (.colors, generated)
├── plasma/
│   ├── desktoptheme/    # Plasma styles material-glass-light / -dark (generated)
│   ├── look-and-feel/   # Global Theme packages (generated)
│   ├── lookandfeel-common/  # splash, lock screen, logout sources
│   ├── shared/m3/       # shared QML components, Tokens.qml, symbols/ (generated SVGs)
│   └── plasmoids/       # quick settings & launcher plasmoids (QML)
├── kwin/
│   ├── glass/           # Liquid Glass KWin effect (C++/GLSL, fork of KWin blur)
│   └── decoration/      # window decoration (KDecoration3, C++)
├── style/
│   ├── widgets/         # MaterialGlass QProxyStyle (C++)
│   └── qqc2/            # org.kde.materialglass QtQuick Controls style (QML)
├── gtk/                 # GTK3/GTK4 gtk.css (generated)
├── icons/material-glass/     # icon theme (generated)
├── sddm/material-glass/      # SDDM login theme
├── docs/references/     # visual design references
├── CMakeLists.txt       # native components
└── install.sh
```

---

## Development Tools

| Task | Tools |
|---|---|
| Theme & plasmoid debugging | `plasmathemeexplorer`, `plasmoidviewer`, `kpackagetool6` |
| SVG | `inkscape`, `rsvg-convert`, `scour`, `magick` |
| QML | `qmllint`, `qmlformat`, `qmlls` (`/usr/lib/qt6/bin`) |
| C++ (Stages 5, 7, 8) | `cmake`, `extra-cmake-modules`, `ninja`, `g++`, Qt 6 dev, `libkdecorations3-dev`, `libkf6colorscheme-dev`, `kwin-dev` |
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
