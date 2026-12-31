<div align="center">

# nyxcraft

**A NixOS desktop built on Hyprland and a hand-written Quickshell shell.**<br>
One theme switch recolors everything, from the bar to Neovim.

[Showcase](#showcase) · [Features](#features) · [Install](#install) · [Keybinds](#keybinds) · [Troubleshooting](#troubleshooting)

<img src="assets/showcase/gruvbox.webp" alt="The gruvbox theme with fastfetch and a Charizard in the terminal" width="100%">

</div>

Curiosity brought me here. This is my own NixOS configuration, set up so that it
works for any username, on any number of machines.

## Showcase

### Notch or island

The bar and its panels can grow out of the screen edge or float as islands. One
switch in the settings changes it.

<table>
  <tr>
    <td width="50%"><img src="assets/showcase/notch.webp" alt="The control center attached to the top edge" width="100%"></td>
    <td width="50%"><img src="assets/showcase/island.webp" alt="The control center floating below the top edge" width="100%"></td>
  </tr>
  <tr>
    <td align="center"><b>Notch</b></td>
    <td align="center"><b>Island</b></td>
  </tr>
</table>

### Themes

<table>
  <tr>
    <td width="50%"><img src="assets/showcase/moonfly.webp" alt="The moonfly theme with cmatrix and cowsay" width="100%"></td>
    <td width="50%"><img src="assets/showcase/ryo.webp" alt="The ryo theme with an Umbreon and a bonsai" width="100%"></td>
  </tr>
  <tr>
    <td align="center"><b>moonfly</b> · cmatrix, cowsay</td>
    <td align="center"><b>ryo</b> · pokeget, cbonsai</td>
  </tr>
  <tr>
    <td width="50%"><img src="assets/showcase/mocha.webp" alt="The mocha theme with pipes and a bonsai" width="100%"></td>
    <td width="50%"><img src="assets/showcase/tokyonight.webp" alt="The tokyonight theme with an aquarium" width="100%"></td>
  </tr>
  <tr>
    <td align="center"><b>mocha</b> · pipes-rs, cbonsai</td>
    <td align="center"><b>tokyonight</b> · asciiquarium</td>
  </tr>
  <tr>
    <td width="50%"><img src="assets/showcase/transparent.webp" alt="The transparent theme with btop over a painting" width="100%"></td>
    <td width="50%"><img src="assets/showcase/monochrome.webp" alt="The monochrome theme with fastfetch and cmatrix" width="100%"></td>
  </tr>
  <tr>
    <td align="center"><b>transparent</b> · btop</td>
    <td align="center"><b>monochrome</b> · fastfetch, cmatrix</td>
  </tr>
</table>

The one at the top is **gruvbox**.

### More of the shell

<table>
  <tr>
    <td width="50%"><img src="assets/showcase/vertical.webp" alt="The bar on the left edge, with the media player open" width="100%"></td>
    <td width="50%"><img src="assets/showcase/launcher.webp" alt="The launcher showing its slash commands" width="100%"></td>
  </tr>
  <tr>
    <td align="center"><b>Vertical bar</b> and media player</td>
    <td align="center"><b>Launcher</b> and its <code>/</code> commands</td>
  </tr>
</table>

<sub>The wallpapers belong to their artists and are not part of this repository.</sub>

## Features

- **One shell for everything.** The bar, dock, launcher, control center,
  notifications, lock screen, clipboard history, workspace overview, screen share
  picker and desktop widgets are all one Quickshell config.
- **Themes that reach every app.** Hyprland, the shell, kitty, tmux, Neovim, Zed,
  GTK, Qt, btop, cava and yazi change together, without a rebuild.
- **Settings in a window.** Change the font, accent color, roundness, animation
  length, bar, dock and widgets without editing a file.
- **Live config.** `config/` is linked into `~/.config`, so most edits only need a
  reload.
- **Many machines, one repo.** Each machine is a small folder in `hosts/`, and the
  installer writes it for you.

**Themes:** `ryo` (default), `mocha`, `tokyonight`, `gruvbox`, `moonfly`,
`monochrome`, `transparent`, and `dynamic`, which takes its colors from the
wallpaper.

| Part          | Used here                 |
| ------------- | ------------------------- |
| System        | NixOS with flakes         |
| User config   | Home Manager              |
| Compositor    | Hyprland, set up in Lua   |
| Shell         | Quickshell (QML)          |
| Terminal      | kitty, zsh and tmux       |
| Editors       | Neovim (LazyVim) and Zed  |
| Wallpaper     | awww, and matugen for `dynamic` |

## Install

On a fresh NixOS system, logged in as your user (not root), try the demo first. It
walks through every question and changes nothing:

```bash
curl -fsSL https://subashlamatamang.com.np/install | bash -s -- --demo
```

Then run it for real:

```bash
curl -fsSL https://subashlamatamang.com.np/install | bash
```

This clones the repo to `~/nyxcraft` and runs the installer. It shows a summary and
asks before it builds.

<details>
<summary><b>Step by step, and what the installer asks</b></summary>

### 1. Install NixOS and get online

Install NixOS normally (any edition), create your user, boot into the new
system, and connect to the internet.

### 2. Clone the repository to `~/nyxcraft`

Git isn't installed on a fresh system, so borrow it for one command:

```bash
nix-shell -p git --run "git clone https://github.com/axosis00x/nyxcraft ~/nyxcraft"
cd ~/nyxcraft
```

Clone it into the home of the user who will use the desktop. `~/nyxcraft` is
the usual place, but anywhere they can read works: the installer records the
location as `repoPath`, and `config/` is linked into `~/.config` from there.

### 3. Run the installer

```bash
nix-shell -p git --run ./install.sh
```

It asks for each value, with sensible defaults already filled in (press Enter
to keep one):

| Prompt         | Default                                                 |
| -------------- | ------------------------------------------------------- |
| Username       | the user running it                                     |
| Full name      | that user's full name (or the username)                 |
| Hostname       | the current hostname                                    |
| Timezone       | the system timezone; type part of a city to search      |
| Git name       | your existing git name, else the username               |
| Git email      | your existing git email; blank sets it later            |
| NVIDIA Optimus | **yes** only if both Intel and NVIDIA GPUs are detected |
| DataSSD drive  | only offered on the original machine                    |
| Features       | a checklist; arrow keys move, Space toggles, Enter OK   |

The optional features are listed below. The desktop itself (Hyprland, the
shell, fonts, theming, screenshots and the login screen) is always installed.

| Feature        | What it adds                                              |
| -------------- | --------------------------------------------------------- |
| Virtualization | virt-manager/libvirt VMs                                  |
| Games          | Steam                                                     |
| Coding         | Neovim, Zed, language toolchains, Claude Code             |
| Apps           | browsers, Discord, LibreOffice, OBS, LocalSend, Obsidian… |
| Extras         | btop, cava, fastfetch, cmatrix and other terminal toys    |

Then it:

1. detects the boot mode: UEFI gets systemd-boot; legacy BIOS gets GRUB,
   after asking which disk to put it on. It also detects a virtual machine
   and sets `vm = true`, which adds the SPICE and QEMU guest agents
   (clipboard sharing with the host, auto-resize, clean shutdown);
2. creates `hosts/<hostname>/` with this machine's
   `hardware-configuration.nix`;
3. writes `hosts/<hostname>/settings.nix`, keeping your install's
   `stateVersion`;
4. stages that folder with `git add` (flakes ignore untracked files);
5. optionally sets up GitHub over SSH: reuses your key or creates `~/.ssh/github`,
   shows the public key to add at <https://github.com/settings/ssh/new>, and
   checks the connection;
6. shows a summary and, once you confirm, runs
   `nixos-rebuild switch` for you.

Options:

- `--demo` walks through every prompt and prints exactly what it _would_ do,
  including the `settings.nix` it would write, without touching a file or
  building anything. Try this first.
- `--yes` accepts every default without asking.
- `--no-switch` writes the configuration but skips the build.

Re-running the installer offers your previous choices as the defaults. You can
also flip a feature later by editing `features` in
`hosts/<hostname>/settings.nix` and rebuilding.

**Already set up a user and hostname while installing NixOS?** That's the
usual case. Run the installer while logged in as that user and press Enter at
the username and hostname prompts. The defaults are your current ones, so
nothing gets renamed. Your account keeps its password, home folder and files,
and nyxcraft only takes over managing it.

> If you type a username that doesn't exist yet, NixOS creates it on switch.
> Give it a password with `sudo passwd <user>` and clone the repo into _its_
> home instead.

### 4. Reboot and log in

Pick Hyprland at the login screen. A few things to do once:

- **Machine-only extras** (extra SSH keys, a second GitHub account, aliases)
  go in an optional `hosts/<hostname>/home.nix`, a Home Manager module that
  only that machine imports.
- **Wallpapers** are read from `~/Pictures/wallpapers/<theme>/`, outside the
  repo. Add a folder per theme you use.
- **Tmux plugins** come with the system (from Nix); there's nothing to install.
- **Monitors** start at their best mode, placed automatically. Change
  resolution, scale and mirroring in _Settings → Display_; that's saved per
  machine in `config/hypr/displays.lua`, which isn't tracked by Git.

</details>

<details>
<summary><b>Without the installer</b></summary>

### Doing it by hand

If you'd rather not run the script:

```bash
mkdir hosts/<hostname>
sudo nixos-generate-config --show-hardware-config \
  > hosts/<hostname>/hardware-configuration.nix
cp hosts/oneiros/settings.nix hosts/<hostname>/
$EDITOR hosts/<hostname>/settings.nix      # username, timezone, boot, toggles
git add -A
sudo nixos-rebuild switch --flake .#<hostname> \
  --option experimental-features "nix-command flakes"
```

In `settings.nix`, set `stateVersion` to the release you first installed (see
`/etc/nixos/configuration.nix`) and never bump it later. Set `boot.loader` to
`"grub"` with `boot.grubDevice` (e.g. `/dev/sda`) if the machine boots with
legacy BIOS rather than UEFI.

</details>

## Keybinds

`SUPER` is the Windows key. The full list is in
[`keybinds.lua`](config/hypr/modules/keybinds.lua).

| Keys                  | Action                          |
| --------------------- | ------------------------------- |
| `SUPER + Space`       | Launcher                        |
| `SUPER + Return`      | Terminal                        |
| `SUPER + Q`           | Close the window                |
| `SUPER + A`           | Control center                  |
| `SUPER + I`           | Settings                        |
| `SUPER + S`           | Media player                    |
| `SUPER + T`           | Theme picker                    |
| `SUPER + Shift + W`   | Wallpaper picker                |
| `SUPER + W`           | Random wallpaper                |
| `SUPER + Shift + V`   | Clipboard history               |
| `SUPER + Shift + B`   | Bar layout                      |
| `SUPER + L`           | Power menu                      |
| `ALT + Tab`           | Workspace overview              |
| `SUPER + 1` … `0`     | Go to a workspace (add `Shift` to move the window) |
| `SUPER + V` / `F`     | Float / fullscreen              |
| `Print`               | Screenshot                      |
| `SUPER + R`           | Reload Hyprland and the shell   |

In the launcher, `/shaders`, `/sounds`, `/widgets` and `/settings` open their own
lists.

## Layout

```
config/    app configs, linked into ~/.config (Hyprland, Quickshell, Neovim, …)
hosts/     one folder per machine: settings.nix and hardware-configuration.nix
modules/   the shared NixOS and Home Manager modules
scripts/   the install entry point and the release script
```

## Rebuilding and updating

Edits under `config/` take effect without a rebuild, since they're linked into
`~/.config`. Reload the app instead (`SUPER+R` reloads Hyprland and the shell).
After changing anything under `modules/` or `hosts/`:

```bash
sudo nixos-rebuild switch --flake ~/nyxcraft#<hostname>
```

To update every input:

```bash
cd ~/nyxcraft
nix flake update
sudo nixos-rebuild switch --flake .#<hostname>
```

## Troubleshooting

| Problem                                           | Fix                                                                                                   |
| ------------------------------------------------- | ----------------------------------------------------------------------------------------------------- |
| `path ... does not exist` or a file is not found  | A new file isn't tracked. Run `git add -A`; flakes ignore untracked files.                            |
| `flake ... does not provide attribute ...#<host>` | No `hosts/<host>/settings.nix`: the folder name is the hostname after `#`.                            |
| `The option ... does not exist` / `is not of type` | A typo or wrong value in `settings.nix`; `modules/settings.nix` lists every option and its type.      |
| `experimental feature 'flakes' is disabled`       | First build only: add `--option experimental-features "nix-command flakes"`.                          |
| Boot hangs waiting for a disk                     | `dataDrive = true` on a machine without that drive. Set it to `false` in its `settings.nix`.          |
| Black screen or no Hyprland                       | Check `nvidiaOptimus` in its `settings.nix`, and the GPU options in `modules/system/gpu`.             |
| Doesn't boot after switching                      | Wrong `boot.loader` for the firmware. Pick the previous generation at boot, then fix `settings.nix`.  |
| `~/.config/...` links are broken                  | `repoPath` in its `settings.nix` doesn't match where the repo is. Fix it and rebuild.                 |
| Undo a bad switch                                 | `sudo nixos-rebuild switch --rollback`, or pick an older generation at boot.                          |

## License

[MIT](LICENSE). Bundled fonts, icons and shaders keep their own licenses.
