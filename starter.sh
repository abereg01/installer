#!/usr/bin/env bash
# Run this twice on a new PC:
#   1. from the Arch USB stick: installs the base system
#   2. after the first login: logs in to GitHub and starts the real installer
# It holds nothing private, so it can live in a public repo.
set -euo pipefail

repo=${SETUP_REPO:-arch} # name of the private repo on your GitHub account

base_config() {
  cat <<'EOF'
{
  "archinstall-language": "English",
  "audio_config": { "audio": "pipewire" },
  "bootloader_config": { "bootloader": "Limine", "uki": false, "removable": false },
  "kernels": ["linux", "linux-lts"],
  "locale_config": { "kb_layout": "us", "sys_enc": "UTF-8", "sys_lang": "en_US.UTF-8" },
  "network_config": { "type": "nm" },
  "ntp": true,
  "packages": ["git", "github-cli", "pciutils"],
  "swap": { "enabled": true, "algorithm": "zstd" }
}
EOF
}

# archinstall makes a 1 GB boot partition. Snapshots in the boot menu keep a
# copy of the kernel there, so ask for 4 GB. This only edits the USB system.
bigger_boot() {
  local file
  file=$(python -c 'import archinstall.lib.disk.default_layouts as m; print(m.__file__)' 2>/dev/null) || true
  if [[ -f "$file" ]] && grep -q 'size = Size(1, Unit.GiB, sector_size)' "$file"; then
    sed -i 's/size = Size(1, Unit.GiB, sector_size)/size = Size(4, Unit.GiB, sector_size)/' "$file"
  else
    echo "Note: could not enlarge the boot partition, it will be the default size." >&2
  fi
}

install_base() {
  bigger_boot
  base_config >/tmp/base.json
  cat <<'EOF'

The menu opens next. Most of it is filled in. You still choose:
  - Disk: pick the disk, "best-effort" layout, btrfs, with subvolumes
  - Disk encryption: LUKS, and a passphrase
  - Hostname, time zone, and a user account with sudo

Everything on the chosen disk is erased, so check the disk name.
EOF
  read -rp "Press Enter to continue " </dev/tty
  archinstall --config /tmp/base.json </dev/tty
  echo "When it is finished: restart, log in, and run this script again."
}

install_rest() {
  local target=$HOME/$repo
  if ! command -v gh >/dev/null || ! command -v git >/dev/null; then
    sudo pacman -Syu --needed --noconfirm git github-cli
  fi
  if ! gh auth status >/dev/null 2>&1; then
    echo "Open the link on your phone and type in the code."
    gh auth login --hostname github.com --git-protocol https --web </dev/tty
  fi
  if [[ -d "$target/.git" ]]; then
    git -C "$target" pull --ff-only
  else
    gh repo clone "$repo" "$target"
  fi
  exec "$target/setup/install.sh" "$@" </dev/tty
}

if [[ -d /run/archiso ]]; then install_base; else install_rest "$@"; fi
