# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A NixOS flake for any number of desktop hosts (the author's is `oneiros`, user `axosis00x`) running Hyprland, with a Quickshell (QML) desktop shell. There is no test suite; "testing" means running the static checks below, building the system and reloading the affected app.

## Commands

```bash
# Build and activate the system (flake output: nixosConfigurations.<hostname>)
sudo nixos-rebuild switch --flake ~/nyxcraft#$(hostname)

# Evaluate/build without activating (safe check for Nix changes)
nixos-rebuild build --flake ~/nyxcraft#oneiros

# Update inputs
nix flake update

# Same checks as CI: every host evaluates, nixfmt, shellcheck, luac
nix flake check
# A single check: format | shellcheck | lua
nix build .#checks.x86_64-linux.lua
# Format all Nix files (skips hardware-configuration.nix)
nix fmt

# Cut a release: bumps the version file, writes the CHANGELOG.md entry from Conventional
# Commits since the last tag, commits and tags it (needs a clean tree).
# Versions are X.Y.Z-PHASE.N through pre-alpha → alpha → beta → rc, then X.Y.Z.
scripts/release.sh [major|minor|patch|X.Y.Z] [--phase PHASE] [--dry-run] [--push]
```

CI (`.github/workflows/check.yml`) runs `nix flake check` (the checks live in `modules/nix/checks.nix`), requires `version` to have a `CHANGELOG.md` entry, and rejects non-Conventional commit subjects. Pushing a version tag runs `release.yml`, which publishes that version's changelog entry as a GitHub release (marked pre-release for phase versions).

New files must be `git add`ed before a flake build, or Nix won't see them.

Reloading after editing files under `config/` (no rebuild needed, see below):
- Hyprland + Quickshell: `config/quickshell/scripts/reload.sh` (runs `hyprctl reload`, then `qs ipc call shell reload` or starts `qs`)
- Full Quickshell restart (needed after editing the polkit agent): `config/quickshell/scripts/restart.sh`. Don't `qs kill` and start `qs` by hand: Quickshell 0.3.2 can segfault while quitting, its crash handler restarts the shell itself, and a manual start then leaves two shells running.
- Quickshell panels are driven over IPC: `qs ipc call <target> <fn>`. Targets include `shell`, `launcher`, `theme`, `wallpicker`, `clipboard`, `powermenu`, `barlayout`, `controlcenter`, `mediapanel`, `notifications`. Grep for `IpcHandler` to find them all.
- Switch theme: `config/quickshell/scripts/apply-theme.sh <theme> [wallpaper]`

## Architecture

### Nix layout
- Every folder in `hosts/` is one machine, named after its hostname, holding `settings.nix` (username, full name, `git` name/email, timezone, `stateVersion`, `boot` loader, `nvidiaOptimus`, `dataDrive`, `vm`, `features`) and `hardware-configuration.nix`. An optional `home.nix` there is a Home Manager module for that machine only. `flake.nix` holds only the inputs and uses flake-parts to import `modules/nix/`: `hosts.nix` builds `nixosConfigurations.<folder>` for each host automatically, first checking the file against `modules/settings.nix` (typed options with defaults; unknown names and wrong types fail with a clear error), and passes the checked result to every module as `settings` (with `settings.hostname` = the folder name). Add new settings to `modules/settings.nix`. Don't hard-code the user or host anywhere else. `install.sh` (repo root) creates a host folder; `scripts/bootstrap.sh` is the `curl | bash` entry point (the public install URL redirects to its raw GitHub path).
- `modules/host/` is the configuration shared by every machine: `configuration.nix` (system), `home.nix` (Home Manager), and `default.nix`, which creates a Home Manager user for each entry in `systemSettings.users` (`home.username`/`home.homeDirectory` set from the list).
- `modules/system/*` and `modules/user/*` are toggleable modules. Each one declares `options.systemSettings.<name>.enable` or `options.userSettings.<name>.enable` and wraps its config in `lib.mkIf cfg.enable`. They are turned on in `modules/host/configuration.nix` and `modules/host/home.nix` (optional ones from `settings.features`). Follow this pattern when adding a module.
- Flake `inputs` are passed to every module via `specialArgs` / `extraSpecialArgs`.

### `config/` is live-linked, not built
`modules/user/default.nix` uses `mkOutOfStoreSymlink` to link each `config/<app>` directory to `~/.config/<app>`, from `settings.repoPath` (default `/home/<user>/nyxcraft`; the installer writes the real location). Scripts under `config/` find the repo through their own link (`readlink -f`), never a hardcoded path. Edits under `config/` take effect right away and need no rebuild. Adding a new app directory there requires a new `xdg.configFile` entry and a rebuild.

### Theme system (spans many files)
- `config/themes/<name>/` holds one file per app: `hyprland.lua`, `kitty.conf`, `quickshell.js`, `gtk-3.css`, `gtk-4.css`, `qt.conf`, `tmux.conf`, `neovim.lua`, `cava.ini`, `yazi-flavor.toml`, `luciole.toml`, `sonora.json`, `zed.json`. A new theme must at least include `hyprland.lua` and `kitty.conf`. `quickshell.js` is parsed with `sed`, not run, so every color must be a plain `const name = "#rrggbb"` line; the btop theme is generated from it too.
- `apply-theme.sh` points each app at the active theme. It writes `config/hypr/theme.lua` (`dofile` of the theme's `hyprland.lua`, via `os.getenv("HOME")` so no user path is baked in), `config/kitty/theme.conf`, `config/tmux/theme.conf`, and `config/nvim/theme_name.txt` (nvim watches this file and live-reloads). It copies `zed.json` to `~/.local/share/nyxcraft/zed-themes/nyxcraft.json`, which `config/zed/themes` links to (kept outside the repo because Zed misses theme changes in a folder that is also part of an open project); every `zed.json` must keep the theme name `Nyxcraft`, because Zed's `settings.json` always selects that name and Zed reloads the file live.
- Quickshell's palette lives in `theme/Theme.qml` (singleton `QuickshellTheme`). `ThemeService` reads a theme's `quickshell.js` through `colors.sh rows THEME` and assigns the colors live, so there is no generated file and no shell reload.
- `dynamic` theme: its files are generated by matugen from the wallpaper, using `config/matugen/config.toml` and `config/matugen/templates/*`. Edit the templates, not `config/themes/dynamic/*`.
- `config/hypr/displays.lua` (Display settings) and `config/hypr/barorientation.lua` (bar edge) are per-machine state; everything reading them falls back when they're missing.
- The active-theme pointers (`hypr/theme.lua`, `kitty/theme.conf`, `tmux/theme.conf`, `nvim/theme_name.txt`, the `zed/themes` link, the yazi flavor), `config/themes/dynamic/*`, `config/hypr/displays.lua` and HyprMod's `hyprland-gui.lua` are listed in `.gitignore`, but most of them were committed anyway, so git still tracks them (list: `git ls-files -ci --exclude-standard`). Treat changes to them as runtime state and leave them out of commits. In the author's clone the pointers are marked `assume-unchanged`, so their changes don't show in `git status`. On a fresh install Home Manager runs `apply-theme.sh --init` (default theme ryo) and creates an empty `hyprland-gui.lua`.
- Wallpapers are read from `~/Pictures/wallpapers/<theme>/`, which is outside the repo.

### Quickshell (`config/quickshell`)
`shell.qml` is the root. Folders:
- `services/`: all state and background work, no UI (themes, workspaces, clipboard, weather, media, idle, settings, …).
- `modules/`: UI surfaces. `bar/`, `dock/`, `controlcenter/`, `settings/`, `lockscreen/`, `notification/`, `osd/`, `workspaces/`, `widgets/` (desktop widgets), `panels/` (the single-file popups: launcher, clipboard, pickers, power menu, …) and `overlay/` (the stage they open on).
- `components/material/`: shared atoms. `theme/`: design tokens. `lib/`: plain JavaScript (settings pages, widget placement, the launcher's calculator). `assets/`: images, fonts and `cava.conf`. `scripts/`: shell scripts called from QML and Hyprland.

- **Services are instances, not singletons** (only `Theme`, `WeatherService`, `Media`, `AudioFeed` and `Icons` are). `shell.qml` or `modules/overlay/PanelOverlay.qml` creates each one once and passes it down as a property. Don't instantiate a service again in a panel, or you get a second, unsynced copy of its state.
- **Popup panels** (launcher, control center, pickers, power menu, and so on) are created in `PanelOverlay.qml`, not as separate windows. They share a morphing `Notch` "stage", each wrapped by a `PanelSlot`, and only one is active at a time. A new panel extends `PopupPanel` (opening, closing and the `toggle`/`open`/`close` IPC calls come with it, so don't name anything else `toggle`), or `PickerPanel` if it is a searchable list; create it in its `Notch` and add it to `topPanels` or `bottomPanels`, which does the rest. A new inline `component` in an already loaded file fails on hot reload; put it in its own file.

- **User preferences** live in `ShellSettings.schema` (default, range, unit). To add one: add it there, give `Theme.qml` a property of the same name, and add a row to `lib/settings-pages.js`. System controls (Wi-Fi, volume, …) are the `switches`/`levels`/`choices` tables in `SettingsWindow.qml`.
- **Desktop widgets** extend `modules/widgets/Widget.qml`. `WidgetLayer` resolves their positions with `lib/placement.js` so they never overlap; saved positions are only wishes.
- **App icons** go through `Icons.path(name, fallback)` (`services/`), not `Quickshell.iconPath`: Qt never sees icons installed after startup, so `Icons` finds those on disk.
- **Hyprland dispatchers are Lua here:** `hyprctl dispatch dpms off` is a syntax error; use `hyprctl dispatch 'hl.dsp.dpms({ action = "off" })'`.

**Design system.** Every surface is meant to share one visual language, so don't hard-code values:
- **Tokens:** `theme/Theme.qml` holds the design tokens for shape (`radius*`), spacing (`spacing*`), type and icon sizes (`fontSize*`, `iconSize*`), motion durations, and state-layer opacities. It also has derived color roles: `accentTonal`, `outlineSoft`, `surfaceSolid`.
- **Atoms:** `components/material/` holds the shared building blocks.
  - Motion: `SpringMotion` is a spring for position, size, shape and scale. `FadeMotion` and `ColorMotion` ease without overshoot. Use them as `Behavior on radius { SpringMotion {} }`.
  - Text: `StyledText` and `Icon` carry the font, size and color defaults; only set what differs. `Shadow` is the one drop shadow, `ScrollArea` the one scrolling container.
  - Lists and menus: `PickerList` + `PickerRow` (bottom-up list with a gliding selection), `SearchField`, `EmptyState`, `SlidingMarker` (tabs, segments), `DialogButton`.
  - Other atoms: `FilledIcon` (solid glyph), `ShuffleButton` and `RepeatButton` (on `MediaToggle`; they read the state with `PlayerProperty`, because Sonora announces stale values), `StateLayer` (hover/press wash), `Slider` (M3 Expressive; `interactive: false` makes it a read-only meter), `Tile`, `ToggleSwitch`, `IconButton`, `Chip`, `Surface`.
- **Interaction rules:** hover is a state layer, never a scale-up. Presses squeeze with a spring. "On" or "selected" means accent or tonal accent, and the corners round out further. Other palette colors appear only as a deliberate `tint` (e.g. the control center's icon tiles each have their own); otherwise `errorColor` and `warning` mean real errors and warnings.

### Hyprland (`config/hypr`)
Configured in Lua: `hyprland.lua` `require`s `modules/*.lua` (keybinds, rules, animations, and so on), then `hyprland-gui.lua` last. That file is written by the HyprMod GUI (a flake input), so its settings override the modules; prefer editing `modules/*.lua` and expect HyprMod to rewrite `hyprland-gui.lua`. Screen shaders are in `shaders/*.glsl` and are applied via `shader.lua` / `apply-shader.sh`.

## Conventions
- Commit messages use Conventional Commits with a scope where it fits, e.g. `feat(wallpicker): ...`, `fix(dock): ...`, `chore: flake update`.
- Tmux plugins come from Nix (`modules/user/shell/tmux.nix`, including a pinned catppuccin fork with the custom ryo flavour), loaded by `tmux.conf` from `~/.local/share/nyxcraft/tmux-plugins.conf`. No TPM.
