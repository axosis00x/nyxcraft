# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A NixOS flake for any number of desktop hosts (the author's is `oneiros`, user `axosis00x`) running Hyprland, with a Quickshell (QML) desktop shell. There is no test suite or linter configured; "testing" means building the system and reloading the affected app.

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
# Format all Nix files (skips hardware-configuration.nix)
nix fmt

# Cut a release: bumps the version file, writes the CHANGELOG.md entry from Conventional
# Commits since the last tag, commits and tags it (needs a clean tree).
# Versions are X.Y.Z-PHASE.N through pre-alpha → alpha → beta → rc, then X.Y.Z.
scripts/release.sh [major|minor|patch|X.Y.Z] [--phase PHASE] [--dry-run] [--push]
```

CI (`.github/workflows/check.yml`) runs `nix flake check` (the checks live in `flake.nix`) and rejects non-Conventional commit subjects. Pushing a version tag runs `release.yml`, which publishes that version's changelog entry as a GitHub release (marked pre-release for phase versions).

New files must be `git add`ed before a flake build, or Nix won't see them.

Reloading after editing files under `config/` (no rebuild needed, see below):
- Hyprland + Quickshell: `config/quickshell/scripts/reload.sh` (runs `hyprctl reload`, then `qs ipc call shell reload` or starts `qs`)
- Full Quickshell restart (needed after editing the polkit agent): `config/quickshell/scripts/restart.sh`. Don't `qs kill` and start `qs` by hand: Quickshell 0.3.2 can segfault while quitting, its crash handler restarts the shell itself, and a manual start then leaves two shells running.
- Quickshell panels are driven over IPC: `qs ipc call <target> <fn>`. Targets include `shell`, `launcher`, `theme`, `wallpicker`, `clipboard`, `powermenu`, `barlayout`, `controlcenter`, `mediapanel`, `notifications`. Grep for `IpcHandler` to find them all.
- Switch theme: `config/quickshell/scripts/apply-theme.sh <theme> [wallpaper]`

## Architecture

### Nix layout
- Every folder in `hosts/` is one machine, named after its hostname, holding `settings.nix` (username, full name, `git` name/email, timezone, `stateVersion`, `boot` loader, `nvidiaOptimus`, `dataDrive`, `vm`, `features`), `hardware-configuration.nix`, and optionally `home.nix` (a Home Manager module only that machine imports, for personal SSH hosts, git aliases and the like). `flake.nix` builds `nixosConfigurations.<folder>` for each automatically, first checking the file against `lib/settings.nix` (typed options with defaults; unknown names and wrong types fail with a clear error), and passes the checked result to every module as `settings` (with `settings.hostname` = the folder name). Add new settings there. Don't hard-code the user or host anywhere else. `install.sh` (repo root) creates a host folder; `scripts/bootstrap.sh` is the `curl | bash` entry point (the public install URL redirects to its raw GitHub path).
- `modules/host/` is the configuration shared by every machine: `configuration.nix` (system), `home.nix` (Home Manager), and `default.nix`, which creates a Home Manager user for each entry in `systemSettings.users` (`home.username`/`home.homeDirectory` set from the list).
- `modules/system/*` and `modules/user/*` are toggleable modules. Each one declares `options.systemSettings.<name>.enable` or `options.userSettings.<name>.enable` and wraps its config in `lib.mkIf cfg.enable`. They are turned on in `modules/host/configuration.nix` and `modules/host/home.nix` (optional ones from `settings.features`). Follow this pattern when adding a module.
- Flake `inputs` are passed to every module via `specialArgs` / `extraSpecialArgs`.

### `config/` is live-linked, not built
`modules/user/default.nix` uses `mkOutOfStoreSymlink` to link each `config/<app>` directory to `~/.config/<app>`, from `settings.repoPath` (default `/home/<user>/nyxcraft`; the installer writes the real location). Scripts under `config/` find the repo through their own link (`readlink -f`), never a hardcoded path. Edits under `config/` take effect right away and need no rebuild. Adding a new app directory there requires a new `xdg.configFile` entry and a rebuild.

### Theme system (spans many files)
- `config/themes/<name>/` holds one file per app: `hyprland.lua`, `kitty.conf`, `quickshell.js`, `gtk-3.css`, `gtk-4.css`, `qt.conf`, `tmux.conf`, `neovim.lua`, `cava.ini`, `yazi-flavor.toml`. A new theme must at least include `hyprland.lua` and `kitty.conf`.
- `apply-theme.sh` points each app at the active theme. It writes `config/hypr/theme.lua` (`dofile` of the theme's `hyprland.lua`, via `os.getenv("HOME")` so no user path is baked in), `config/kitty/theme.conf`, `config/tmux/theme.conf`, and `config/nvim/theme_name.txt` (nvim watches this file and live-reloads). It also maps theme names to Zed themes.
- Quickshell's palette lives in `theme/Theme.qml` (singleton `QuickshellTheme`). `ThemeService` reads a theme's `quickshell.js` through `build-theme.sh rows THEME` and assigns the colors live, so there is no generated file and no shell reload.
- `dynamic` theme: its files are generated by matugen from the wallpaper, using `config/matugen/config.toml` and `config/matugen/templates/*`. Edit the templates, not `config/themes/dynamic/*`.
- `config/hypr/displays.lua` (Display settings) and `config/hypr/barorientation.lua` (bar edge) are per-machine state, ignored by git; everything reading them falls back when they're missing.
- The active-theme pointers (`hypr/theme.lua`, `kitty/theme.conf`, `tmux/theme.conf`, `nvim/theme_name.txt`, the yazi flavor), `config/themes/dynamic/*` and HyprMod's `hyprland-gui.lua` are gitignored. On a fresh install Home Manager runs `apply-theme.sh --init` (default theme ryo) and creates an empty `hyprland-gui.lua`. Zed's `settings.json` is the exception: theme switches still edit it.
- Wallpapers are read from `~/Pictures/wallpapers/<theme>/`, which is outside the repo.

### Quickshell (`config/quickshell`)
`shell.qml` is the root. It wires together `services/` (singleton-style state such as themes, workspaces, clipboard, weather, and bar layout), `modules/` (UI surfaces such as bar, dock, launcher, OSD, lockscreen, settings, and pickers), `components/material/` (shared Material-style primitives), and `widgets/` (desktop widgets). Shell scripts that the QML calls are in `scripts/`.

**Design system.** Every surface is meant to share one visual language, so don't hard-code values:
- **Tokens:** `theme/Theme.qml` holds the design tokens for shape (`radius*`), spacing (`spacing*`), type and icon sizes (`fontSize*`, `iconSize*`), motion durations, and state-layer opacities. It also has derived color roles: `accentTonal`, `outlineSoft`, `surfaceSolid`.
- **Atoms:** `components/material/` holds the shared building blocks.
  - Motion: `SpatialMotion` is a spring for position, size, shape and scale. `EffectMotion` and `ColorMotion` ease without overshoot. Use them as `Behavior on radius { SpatialMotion {} }`.
  - Other atoms: `StateLayer` (hover/press wash), `Slider` (M3 Expressive; `interactive: false` makes it a read-only meter), `Tile`, `ToggleSwitch`, `IconButton`, `ActionChip`, `Surface`.
- **Interaction rules:** hover is a state layer, never a scale-up. Presses squeeze with a spring. "On" or "selected" means accent or tonal accent, and the corners round out further. Other palette colors appear only as a deliberate `tint` (e.g. the control center's icon tiles each have their own); otherwise `errorColor` and `warning` mean real errors and warnings.

### Hyprland (`config/hypr`)
Configured in Lua: `hyprland.lua` `require`s `modules/*.lua` (keybinds, rules, animations, and so on), then `hyprland-gui.lua` last. That file is written by the HyprMod GUI (a flake input), so its settings override the modules; prefer editing `modules/*.lua` and expect HyprMod to rewrite `hyprland-gui.lua`. Screen shaders are in `shaders/*.glsl` and are applied via `shader.lua` / `apply-shader.sh`.

## Conventions
- Commit messages use Conventional Commits with a scope where it fits, e.g. `feat(wallpicker): ...`, `fix(dock): ...`, `chore: flake update`.
- Tmux plugins come from Nix (`modules/user/shell/tmux.nix`, including a pinned catppuccin fork with the custom ryo flavour), loaded by `tmux.conf` from `~/.local/share/nyxcraft/tmux-plugins.conf`. No TPM.
