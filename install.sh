#!/usr/bin/env bash
# Configure nyxcraft for this machine, then optionally build and activate it.
# Run as the desktop user from the cloned repo; the script uses sudo as needed.
#
#   ./install.sh               ask for each value (Enter keeps the default)
#   ./install.sh --yes         accept every default without asking
#   ./install.sh --no-switch   write the config but don't build
#   ./install.sh --demo        walk through everything, change nothing
# shellcheck disable=SC2154
set -euo pipefail

assume_yes=false
do_switch=true
demo=false
for arg in "$@"; do
    case "$arg" in
        -y | --yes) assume_yes=true ;;
        --no-switch) do_switch=false ;;
        --demo | --dry-run) demo=true ;;
        -h | --help)
            sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo "Unknown option: $arg (see --help)" >&2
            exit 2
            ;;
    esac
done

# Disable ANSI styling when output is redirected or NO_COLOR is set.
tty=false
[[ -t 1 ]] && tty=true
if $tty && [[ -z ${NO_COLOR:-} ]]; then
    bold=$'\033[1m' dim=$'\033[2m' green=$'\033[32m' yellow=$'\033[33m' red=$'\033[31m'
    cyan=$'\033[36m' accent=$'\033[38;5;75m' reset=$'\033[0m'
else
    bold='' dim='' green='' yellow='' red='' cyan='' accent='' reset=''
fi

info() { printf '    %s•%s %s\n' "$accent" "$reset" "$1"; }
ok() { printf '    %s✓%s %s\n' "$green" "$reset" "$1"; }
warn() { printf '    %s!%s %s\n' "$yellow" "$reset" "$1"; }
note() { printf '    %s%s%s\n' "$dim" "$1" "$reset"; }
die() {
    printf '\n    %s✗ %s%s\n' "$red" "$1" "$reset" >&2
    exit 1
}

steps=5
step=0
rule=$(printf '─%.0s' {1..56})
heading() { printf '\n  %s%s%s\n  %s%s%s\n' "$bold" "$1" "$reset" "$dim" "$rule" "$reset"; }
section() {
    step=$((step + 1))
    printf '\n  %s%s%d/%d%s  %s%s%s\n  %s%s%s\n' "$bold" "$accent" "$step" "$steps" "$reset" "$bold" "$1" "$reset" "$dim" "$rule" "$reset"
}

answered() { printf '    %-14s %s%s%s\n' "$1" "$accent" "${2:-—}" "$reset"; }
clear_prompt() { if $tty; then printf '\033[1A\033[2K'; fi; }

# In demo mode show intended writes and commands without changing the system.
run() {
    if $demo; then
        printf '    %sdemo%s %swould run%s %s\n' "$cyan" "$reset" "$dim" "$reset" "$*"
    else
        "$@"
    fi
}

write_file() {
    local path=$1 content
    content=$(cat)
    if $demo; then
        printf '    %sdemo%s %swould write%s %s\n' "$cyan" "$reset" "$dim" "$reset" "$path"
        printf '%s\n' "$content" | sed "s/^/      ${dim}│${reset} /"
    else
        printf '%s\n' "$content" >"$path"
    fi
}

# ask VAR LABEL DEFAULT: prompt and assign a value; --yes accepts the default.
ask() {
    local __var=$1 label=$2 default=$3 reply
    if $assume_yes; then
        reply=$default
    else
        read -r -p "$(printf '    %-14s %s%s%s %s›%s ' "$label" "$dim" "${default:-—}" "$reset" "$accent" "$reset")" reply
        reply=${reply:-$default}
        clear_prompt
    fi
    answered "$label" "$reply"
    printf -v "$__var" '%s' "$reply"
}

confirm() {
    local question=$1 default=$2 reply hint=y/N
    [[ $default == y ]] && hint=Y/n
    if $assume_yes; then
        reply=$default
    else
        read -r -p "$(printf '    %s %s%s%s %s›%s ' "$question" "$dim" "$hint" "$reset" "$accent" "$reset")" reply
        reply=${reply:-$default}
        clear_prompt
    fi
    if [[ $reply =~ ^[Yy] ]]; then
        printf '    %s %syes%s\n' "$question" "$green" "$reset"
    else
        printf '    %s %sno%s\n' "$question" "$dim" "$reset"
        return 1
    fi
}

# Reads a value from this machine's existing settings (hosts/<hostname>/
# settings.nix, once the hostname is known), so re-running the installer
# keeps earlier choices as the defaults.
settings_file=/dev/null
current() {
    { grep -oE "^\s*$1 = [^;]+;" "$settings_file" 2>/dev/null || true; } | head -1 | sed -E 's/.*= *"?([^";]*)"?;/\1/'
}

# Quote a value for a Nix string, so quotes, backslashes and ${ stay text.
nix_string() {
    local s=$1
    s=${s//\\/\\\\}
    s=${s//\"/\\\"}
    s=${s//\$\{/\\\$\{}
    printf '"%s"' "$s"
}

yes_no() { if [[ $1 == true ]]; then echo y; else echo n; fi; }

# Accept an exact timezone or search the available names by city or region.
pick_timezone() {
    local default=${default_tz:-$(current timezone)}
    default=${default:-UTC}
    local zones reply matches i choice
    zones=$(timedatectl list-timezones 2>/dev/null || (cd /etc/zoneinfo 2>/dev/null && find . -type f | sed 's#^\./##' | sort))
    if $assume_yes; then
        timezone=$default
        answered Timezone "$timezone"
        return
    fi
    while true; do
        read -r -p "$(printf '    %-14s %s%s%s %s›%s ' Timezone "$dim" "$default" "$reset" "$accent" "$reset")" reply
        reply=${reply:-$default}
        if grep -qxF "$reply" <<<"$zones"; then
            timezone=$reply
            clear_prompt
            answered Timezone "$timezone"
            return
        fi
        mapfile -t matches < <(grep -iF "$reply" <<<"$zones" | head -20)
        if ((${#matches[@]} == 0)); then
            warn "No timezone matches '$reply'. Try a city or region, e.g. london, tokyo, america/."
        elif ((${#matches[@]} == 1)); then
            timezone=${matches[0]}
            clear_prompt
            answered Timezone "$timezone"
            return
        else
            for i in "${!matches[@]}"; do
                printf '      %s%2d%s  %s\n' "$accent" "$((i + 1))" "$reset" "${matches[$i]}"
            done
            read -r -p "$(printf '    %sPick a number (Enter to search again)%s %s›%s ' "$dim" "$reset" "$accent" "$reset")" choice
            if [[ $choice =~ ^[0-9]+$ ]] && ((choice >= 1 && choice <= ${#matches[@]})); then
                timezone=${matches[$((choice - 1))]}
                answered Timezone "$timezone"
                return
            fi
        fi
    done
}

# Keep the quoted heredoc so shell expansions do not alter the logo.
banner() {
    local rows shades=(87 81 75 69 63 57) i
    mapfile -t rows <<'BANNER'
__ _
 _ __  _   ___  _____ _ __ __ _ / _| |_
| '_ \| | | \/ / __| '__/ _` | |_| __|
| | | | |_| |>  < (__| | | (_| |  _| |_
|_| |_|\__, /_/\_\___|_|  \__,_|_|  \__|
       |___/
BANNER
    echo
    for i in "${!rows[@]}"; do
        if [[ -n $reset ]]; then
            printf '  \033[1;38;5;%sm%s%s\n' "${shades[$i]}" "${rows[$i]}" "$reset"
        else
            printf '  %s\n' "${rows[$i]}"
        fi
    done
    printf '  %sby%s %saxosis00x%s\n\n' "$dim" "$reset" "$accent" "$reset"
    printf '  %sAdapts nyxcraft to this machine, then builds it.%s\n' "$dim" "$reset"
    $demo && printf '  %s● demo%s %snothing will be changed%s\n' "$cyan" "$reset" "$dim" "$reset"
    return 0
}

# ── preflight ───────────────────────────────────────────────────────────────
[[ $EUID -ne 0 ]] || die "Run this as your normal user, not root (it uses sudo where needed)."
if [[ ! -e /etc/NIXOS ]]; then
    $demo && warn "Not on NixOS; fine for a demo." || die "This installer is for NixOS."
fi
command -v git >/dev/null || die "git is missing. Try: nix-shell -p git --run ./install.sh"

repo=$(cd "$(dirname "$0")" && pwd)
cd "$repo"
[[ -f flake.nix && -d hosts && -d modules/host ]] || die "Run this from the nyxcraft repository."
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || die "$repo isn't a git checkout. Clone it instead of downloading a zip."
case "$(uname -m)" in
    x86_64) system=x86_64-linux ;;
    *) die "nyxcraft only supports 64-bit Intel and AMD machines, not $(uname -m)." ;;
esac

banner

# ── 1. who and where ────────────────────────────────────────────────────────
section "User and machine"
note "Already set these up while installing NixOS? Press Enter to keep them."
default_tz=$(timedatectl show -p Timezone --value 2>/dev/null || true)

ask username "Username" "$USER"
# Prefer the account's full name when it is available.
default_name=$(getent passwd "$username" | cut -d: -f5 | cut -d, -f1 || true)
ask full_name "Full name" "${default_name:-$username}"
ask hostname "Hostname" "$(hostname)"

[[ $username =~ ^[a-z_][a-z0-9_-]*$ ]] || die "Invalid username: $username"
[[ $hostname =~ ^[A-Za-z0-9][A-Za-z0-9-]*$ ]] || die "Invalid hostname: $hostname"
host_dir="hosts/$hostname"
settings_file="$host_dir/settings.nix"
new_host=true
if [[ -f $settings_file ]]; then
    new_host=false
    ok "Found $settings_file; its values are the defaults."
fi
pick_timezone

# Reuse saved or global Git identity; allow the email to remain unset.
default_git_name=$(current name)
default_git_email=$(current email)
[[ -n $default_git_name ]] || default_git_name=$(git config --global user.name 2>/dev/null || true)
[[ -n $default_git_email ]] || default_git_email=$(git config --global user.email 2>/dev/null || true)
ask git_name "Git name" "${default_git_name:-$username}"
$assume_yes || note "Your GitHub address is under GitHub → Settings → Emails; blank sets it later."
while true; do
    ask git_email "Git email" "$default_git_email"
    [[ -z $git_email || $git_email =~ ^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$ ]] && break
    $assume_yes && die "Invalid git email: $git_email"
    warn "That doesn't look like an email address."
done

new_user=false
if getent passwd "$username" >/dev/null; then
    ok "User '$username' exists; it keeps its password, home and files."
else
    new_user=true
    warn "User '$username' doesn't exist yet; NixOS creates it on switch (then: sudo passwd $username)."
fi

# ── 2. hardware ─────────────────────────────────────────────────────────────
section "Hardware"
# Prints the bus ID of the first graphics card from a vendor in the form the
# NVIDIA module wants, e.g. PCI:1:0:0. Read from /sys, so lspci isn't needed.
gpu_bus_id() {
    local vendor=$1 device address
    for device in /sys/bus/pci/devices/*; do
        [[ $(cat "$device/class" 2>/dev/null) == 0x03* ]] || continue
        [[ $(cat "$device/vendor" 2>/dev/null) == "$vendor" ]] || continue
        address=${device##*/}
        [[ $address =~ ^[0-9a-f]+:([0-9a-f]+):([0-9a-f]+)\.([0-9a-f]+)$ ]] || continue
        printf 'PCI:%d:%d:%d' "$((16#${BASH_REMATCH[1]}))" "$((16#${BASH_REMATCH[2]}))" "$((16#${BASH_REMATCH[3]}))"
        return
    done
}

intel_bus=$(gpu_bus_id 0x8086)
nvidia_bus=$(gpu_bus_id 0x10de)
default_nvidia=n
if [[ -n $intel_bus && -n $nvidia_bus ]]; then
    default_nvidia=y
    note "Detected Intel + NVIDIA graphics ($intel_bus, $nvidia_bus)."
fi
# An earlier choice wins over detection, here and below.
saved=$(current nvidiaOptimus)
[[ -n $saved ]] && default_nvidia=$(yes_no "$saved")
nvidia=false
confirm "NVIDIA Optimus (Intel + NVIDIA hybrid) graphics?" "$default_nvidia" && nvidia=true
if $nvidia && [[ -z $intel_bus || -z $nvidia_bus ]]; then
    warn "Couldn't find both graphics cards; check the bus IDs in $settings_file."
fi
intel_bus=${intel_bus:-$(current intelBusId)}
nvidia_bus=${nvidia_bus:-$(current nvidiaBusId)}
intel_bus=${intel_bus:-PCI:0:2:0}
nvidia_bus=${nvidia_bus:-PCI:1:0:0}

# The configured data-drive UUID is machine-specific; offer it only if present.
data_drive=false
data_uuid=$(grep -o 'by-uuid/[0-9a-f-]*' modules/system/storage/default.nix | cut -d/ -f2 || true)
if [[ -n $data_uuid && -e /dev/disk/by-uuid/$data_uuid ]]; then
    saved=$(current dataDrive)
    confirm "Mount the DataSSD drive at ~/DataSSD?" "$(yes_no "${saved:-true}")" && data_drive=true
elif [[ $(current dataDrive) == true ]]; then
    warn "The DataSSD drive isn't connected; keeping it configured (it is skipped at boot)."
    data_drive=true
fi

# Keep the boot loader this host already uses; otherwise pick it from the
# firmware mode, and verify the GRUB disk on legacy BIOS.
boot_loader=$(current loader)
efi_mount=$(current efiMount)
grub_device=$(current grubDevice)
if [[ -z $boot_loader ]]; then
    [[ -d /sys/firmware/efi ]] && boot_loader=systemd-boot || boot_loader=grub
fi
if [[ $boot_loader == systemd-boot ]]; then
    [[ -d /sys/firmware/efi ]] || die "This machine booted in legacy BIOS mode, but $settings_file asks for systemd-boot."
    [[ -n $efi_mount ]] || efi_mount=$(findmnt -rno TARGET -t vfat 2>/dev/null | grep -m1 -E '^/(boot|efi)' || true)
    efi_mount=${efi_mount:-/boot}
    note "UEFI firmware: systemd-boot, EFI partition at $efi_mount."
else
    efi_mount=${efi_mount:-/boot}
    if [[ -z $grub_device ]]; then
        # Btrfs adds its subvolume to the source: /dev/sda2[/root]
        root_source=$(findmnt -no SOURCE / | sed 's/\[.*//')
        root_disk=$(lsblk -no pkname "$root_source" 2>/dev/null | head -1 || true)
        grub_device=/dev/${root_disk:-sda}
    fi
    note "Boot loader: GRUB."
    ask grub_device "GRUB disk" "$grub_device"
    [[ $grub_device == nodev || -b $grub_device ]] || warn "$grub_device isn't a block device; check it."
fi

# Enable guest integration when running inside a virtual machine.
vm=false
virt=$(systemd-detect-virt --vm 2>/dev/null || true)
if [[ -n $virt && $virt != none ]]; then
    vm=true
    note "Running in a virtual machine ($virt): guest clipboard agent on."
fi

# ── 3. optional features ────────────────────────────────────────────────────
section "Optional features"
note "The desktop itself (Hyprland, shell, fonts, theming, screenshots, login screen)"
note "is always installed."

feature_keys=(virtualization games coding apps extras)
feature_name=(Virtualization Games Coding Apps Extras)
feature_desc=(
    "virt-manager/libvirt VMs"
    "Steam"
    "Neovim, Zed, language toolchains, Claude Code"
    "browsers, Discord, LibreOffice, OBS, LocalSend, Obsidian…"
    "terminal toys and monitors: btop, cava, fastfetch, cmatrix…"
)
declare -A feature
for key in "${feature_keys[@]}"; do
    v=$(current "$key")
    feature[$key]=${v:-true}
done

draw_features() {
    local cursor=$1 i key box pointer name
    for i in "${!feature_keys[@]}"; do
        key=${feature_keys[$i]}
        [[ ${feature[$key]} == true ]] && box="${green}◉${reset}" || box="${dim}○${reset}"
        if ((i == cursor)); then
            pointer="${accent}❯${reset}"
            name="${bold}${feature_name[$i]}${reset}"
        else
            pointer=" "
            name=${feature_name[$i]}
        fi
        $tty && printf '\033[2K'
        printf '    %s %s %-16b %s%s%s\n' "$pointer" "$box" "$name" "$dim" "${feature_desc[$i]}" "$reset"
    done
}

# Interactive checklist: arrows or j/k move, Space toggles, a/n select all or
# none, and Enter confirms. The cursor is restored when the checklist exits.
select_features() {
    local cursor=0 count=${#feature_keys[@]} k rest key
    printf '\033[?25l'
    trap 'printf "\033[?25h"' EXIT
    while true; do
        draw_features "$cursor"
        printf '\033[2K      %s↑↓ move · space toggle · a all · n none · enter confirm%s\n' "$dim" "$reset"
        IFS= read -rsn1 k
        if [[ $k == $'\033' ]]; then
            read -rsn2 -t 0.05 rest || true
            k+=$rest
        fi
        case "$k" in
            $'\033[A' | k) cursor=$(((cursor - 1 + count) % count)) ;;
            $'\033[B' | j) cursor=$(((cursor + 1) % count)) ;;
            " ")
                key=${feature_keys[$cursor]}
                [[ ${feature[$key]} == true ]] && feature[$key]=false || feature[$key]=true
                ;;
            a) for key in "${feature_keys[@]}"; do feature[$key]=true; done ;;
            n) for key in "${feature_keys[@]}"; do feature[$key]=false; done ;;
            "") break ;;
        esac
        printf '\033[%dA' $((count + 1))
    done
    # Redraw the final choices without the cursor or keyboard hints.
    printf '\033[%dA' $((count + 1))
    draw_features -1
    printf '\033[2K'
    printf '\033[?25h'
}

# Non-interactive input uses a numbered checklist instead of raw key events.
select_features_by_number() {
    local picks p key
    draw_features -1
    while true; do
        read -r -p "$(printf '    %sToggle by number ("1 3"), a all, n none, Enter done%s %s›%s ' "$dim" "$reset" "$accent" "$reset")" picks
        [[ -z $picks ]] && break
        for p in $picks; do
            case "$p" in
                a) for key in "${feature_keys[@]}"; do feature[$key]=true; done ;;
                n) for key in "${feature_keys[@]}"; do feature[$key]=false; done ;;
                *)
                    if [[ $p =~ ^[0-9]+$ ]] && ((p >= 1 && p <= ${#feature_keys[@]})); then
                        key=${feature_keys[$((p - 1))]}
                        [[ ${feature[$key]} == true ]] && feature[$key]=false || feature[$key]=true
                    else
                        warn "Ignoring '$p'"
                    fi
                    ;;
            esac
        done
        draw_features -1
    done
}

if $assume_yes; then
    draw_features -1
elif [[ -t 0 && -t 1 ]]; then
    select_features
else
    select_features_by_number
fi

# The desktop user must be able to read the repo because config/ is linked
# from repoPath into that user's ~/.config.
if [[ $repo != "/home/$username/"* ]]; then
    warn "The repo is at $repo, outside /home/$username; $username must be able to read it."
    $demo || confirm "Continue anyway?" n || exit 1
fi

# ── 4. write the configuration ──────────────────────────────────────────────
section "Configuration"
# Preserve stateVersion on upgrades; for a new host use the original install
# release recorded in /etc/nixos/configuration.nix.
state=$(current stateVersion)
[[ -n $state ]] || state=$(grep -ho 'stateVersion *= *"[0-9.]*"' /etc/nixos/configuration.nix 2>/dev/null | grep -o '[0-9.]\+' | head -1 || true)
[[ -n $state ]] || state=$(nixos-version 2>/dev/null | cut -d. -f1-2)

if [[ -d $host_dir ]]; then
    info "Updating $host_dir"
else
    info "Creating $host_dir"
    run mkdir -p "$host_dir"
fi

if [[ ! -f $host_dir/hardware-configuration.nix ]] || confirm "Regenerate hardware-configuration.nix?" n; then
    info "Generating $host_dir/hardware-configuration.nix"
    if $demo; then
        run sudo nixos-generate-config --show-hardware-config '>' "$host_dir/hardware-configuration.nix"
    else
        # Keep the generated file owned by the desktop user, not root.
        # shellcheck disable=SC2024
        sudo nixos-generate-config --show-hardware-config >"$host_dir/hardware-configuration.nix.new"
        mv "$host_dir/hardware-configuration.nix.new" "$host_dir/hardware-configuration.nix"
    fi
fi

# The GitHub key: the one from before, else one that exists, else a new one.
# Home Manager points ssh at this same path.
github_key=$(current ssh.githubIdentityFile)
if [[ -z $github_key ]]; then
    github_key=\~/.ssh/github
    [[ ! -f $HOME/.ssh/github && -f $HOME/.ssh/id_ed25519 ]] && github_key=\~/.ssh/id_ed25519
fi

# displays.lua holds one machine's monitors. A fresh clone can still carry the
# author's, so drop it on a new host unless it was changed here.
displays=config/hypr/displays.lua
if $new_host && [[ -f $displays ]] && git diff --quiet HEAD -- "$displays" 2>/dev/null && git cat-file -e "HEAD:$displays" 2>/dev/null; then
    info "Clearing another machine's monitor settings"
    run rm -f "$displays"
fi

info "Writing $settings_file"
write_file "$settings_file" <<EOF
# Host-specific values are validated against modules/settings.nix and passed
# to the NixOS and Home Manager modules as "settings".
{
  system = "$system";

  # Login name and its home directory (/home/<username>).
  username = $(nix_string "$username");
  fullName = $(nix_string "$full_name");

  # Where this repo is cloned; config/ is linked into ~/.config from here.
  repoPath = $(nix_string "$repo");

  # Git commit identity (an empty string leaves it unset).
  git = {
    name = $(nix_string "$git_name");
    email = $(nix_string "$git_email");
  };

  # Private key used for github.com.
  ssh.githubIdentityFile = $(nix_string "$github_key");

  # The hostname is this folder's name (hosts/<hostname>), also used as
  # the flake output: nixos-rebuild switch --flake ~/nyxcraft#<hostname>
  timezone = $(nix_string "$timezone");

  # Release this machine was first installed with; never bump it.
  stateVersion = $(nix_string "$state");

  # "systemd-boot" for UEFI (efiMount = the EFI partition's mount point),
  # "grub" for legacy BIOS (grubDevice = the boot disk, e.g. /dev/sda).
  boot = {
    loader = "$boot_loader";
    efiMount = $(nix_string "$efi_mount");
    grubDevice = $(nix_string "$grub_device");
  };

  # Hardware specific to the original machine; turn off elsewhere.
  # NVIDIA Optimus (Intel + NVIDIA laptop graphics): modules/system/gpu
  nvidiaOptimus = $nvidia;
  # Where the two graphics cards sit (only used with nvidiaOptimus).
  intelBusId = "$intel_bus";
  nvidiaBusId = "$nvidia_bus";
  # Extra ext4 drive mounted by UUID at ~/DataSSD: modules/system/storage
  dataDrive = $data_drive;
  # Running inside a virtual machine (enables the guest clipboard agent).
  vm = $vm;

  # Optional parts; the desktop itself (Hyprland, shell, fonts, theming,
  # screenshots, login screen) is always installed.
  features = {
    virtualization = ${feature[virtualization]}; # virt-manager/libvirt VMs
    games = ${feature[games]}; # Steam
    coding = ${feature[coding]}; # editors (Neovim, Zed), language toolchains, Claude Code
    apps = ${feature[apps]}; # browsers, Discord, LibreOffice, OBS, LocalSend, Obsidian…
    extras = ${feature[extras]}; # terminal toys and monitors (btop, cava, fastfetch, cmatrix…)
  };
}
EOF

# Flakes only see files git knows about. Only this host's folder is staged;
# anything else you were working on is left alone.
info "Staging $host_dir for the flake"
run git add -- "$host_dir"
untracked=$(git ls-files --others --exclude-standard -- '*.nix' || true)
[[ -z $untracked ]] || $demo || warn "Not in git yet, so the build can't see them: ${untracked//$'\n'/, }"

ok "Configuration written"
[[ -n $git_email ]] || warn "No git email set; add it to $settings_file later (git.email)."

# ── 5. GitHub over SSH ──────────────────────────────────────────────────────
# Optional GitHub SSH setup. Home Manager enables ssh-agent with
# AddKeysToAgent. --yes skips the prompt.
section "GitHub over SSH"
ssh_status=skipped
key=${github_key/#\~/$HOME}
if $assume_yes; then
    note "Skipped with --yes; run ./install.sh again to set it up."
elif confirm "Set up an SSH key for pushing to GitHub?" y; then
    if [[ -f $key.pub ]]; then
        ok "Using your existing key, $key"
    else
        info "Creating $key (a passphrase is optional; Enter for none)"
        run mkdir -p -m 700 "$HOME/.ssh"
        run ssh-keygen -t ed25519 -C "${git_email:-$username@$hostname}" -f "$key"
    fi

    if $demo; then
        run wl-copy '<' "$key.pub"
        printf '    %sdemo%s %swould ask you to add it at%s https://github.com/settings/ssh/new\n' "$cyan" "$reset" "$dim" "$reset"
    else
        printf '\n    Your public key:\n\n      %s%s%s\n\n' "$accent" "$(cat "$key.pub")" "$reset"
        if command -v wl-copy >/dev/null && [[ -n ${WAYLAND_DISPLAY:-} ]] && wl-copy <"$key.pub" 2>/dev/null; then
            ok "Copied it to the clipboard."
        fi
        printf '    Add it on GitHub: %shttps://github.com/settings/ssh/new%s\n' "$cyan" "$reset"
        note "(title: anything, e.g. $hostname; key type: Authentication Key)"
        read -r -p "$(printf '    Press Enter once it is added %s(s skips the check)%s %s›%s ' "$dim" "$reset" "$accent" "$reset")" reply
        if [[ $reply != s ]]; then
            # GitHub answers "Hi <user>! You've successfully authenticated…"
            # and exits 1 (no shell access), so judge by the message.
            reply=$(ssh -T -i "$key" -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new -o BatchMode=yes git@github.com 2>&1 || true)
            if [[ $reply == *"successfully authenticated"* ]]; then
                ok "GitHub says: ${reply%%!*}!"
                ssh_status=connected
            else
                warn "GitHub didn't accept the key yet: ${reply:-no answer}"
                warn "Check it's added, then test with: ssh -T git@github.com"
                ssh_status="key ready, not verified"
            fi
        else
            ssh_status="key ready"
        fi
    fi
fi

# ── 6. build ────────────────────────────────────────────────────────────────
# Print a compact feature status for the final summary.
dot() {
    if [[ $2 == true ]]; then
        printf '%s●%s %s  ' "$green" "$reset" "$1"
    else
        printf '%s○ %s%s  ' "$dim" "$1" "$reset"
    fi
}
row() { printf '    %-14s %s\n' "$1" "$2"; }

heading "Summary"
row User "$username ${dim}($full_name)${reset}"
row Host "$hostname"
row Timezone "$timezone"
row Git "$git_name ${dim}<${git_email:-not set}>${reset}"
row "GitHub SSH" "$ssh_status"
row "Boot loader" "$boot_loader${grub_device:+ on $grub_device}"
row Hardware "$(dot "NVIDIA Optimus" "$nvidia")$(dot "data drive" "$data_drive")$(dot "VM guest" "$vm")"
features_line=""
for key in "${feature_keys[@]}"; do
    features_line+=$(dot "$key" "${feature[$key]}")
done
row Features "$features_line"
echo

rebuild=(sudo nixos-rebuild switch --flake "$repo#$hostname" --option experimental-features "nix-command flakes")

if $demo; then
    run "${rebuild[@]}"
    printf '\n  %s✓ Demo finished; nothing was changed.%s %sRun ./install.sh without --demo to do it for real.%s\n\n' "$cyan" "$reset" "$dim" "$reset"
    exit 0
fi

if ! $do_switch; then
    ok "Prepared. Build with: sudo nixos-rebuild switch --flake $repo#$hostname"
    exit 0
fi

confirm "Build and switch to it now?" y || {
    info "Skipped. Build later with: sudo nixos-rebuild switch --flake $repo#$hostname"
    exit 0
}

heading "Build"
free_gb=$(df -BG --output=avail /nix 2>/dev/null | tail -1 | tr -dc '0-9')
[[ -z $free_gb || $free_gb -ge 40 ]] || warn "Only ${free_gb} GB free on /nix; a full first build can run out of space."
info "Building (the first build downloads a lot; this can take a while)"
# Pass the flake features explicitly for fresh installs that have not enabled them globally.
if ! "${rebuild[@]}"; then
    warn "The build failed; your current system is unchanged unless the error is about activation."
    warn "Fix what the error above says, then run this again, or:"
    die "sudo nixos-rebuild switch --flake $repo#$hostname"
fi

if $new_user && ! $assume_yes; then
    info "Set a password for the new user '$username'"
    sudo passwd "$username" || warn "No password set; run: sudo passwd $username"
fi

printf '\n  %s%s✓ Done.%s Next:\n\n' "$bold" "$green" "$reset"
cat <<EOF
    ${accent}1${reset}  Reboot (or log out) and pick Hyprland at the login screen.
    ${accent}2${reset}  Wallpapers live outside the repo: put images in ~/Pictures/wallpapers/<theme>/.
    ${accent}3${reset}  Change features later by editing $settings_file (or re-running ./install.sh),
       then: ${dim}sudo nixos-rebuild switch --flake $repo#$hostname${reset}

EOF
