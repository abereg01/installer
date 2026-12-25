#!/usr/bin/env bash
# Installs a new PC. Start it from the Arch USB stick:
#   1. It asks two questions and installs the base system.
#   2. After the restart it continues by itself when you log in: it logs in to GitHub,
#      downloads the private setup repo and runs the installer in there.
# On a PC that already runs Arch it only does part 2. Options go to that installer.
# It holds nothing private, so it can live in a public repo.
set -euo pipefail

repo=${SETUP_REPO:-arch} # name of the private repo on your GitHub account
url=https://raw.githubusercontent.com/abereg01/installer/main/starter.sh

# On the new PC, until everything is installed: this script, its options, and the login hook
self=/usr/local/bin/finish-setup
saved=/etc/finish-setup
hook=/etc/profile.d/finish-setup.sh

yes_no() { # question, answer when you only press Enter
  local answer
  read -rp "$1 " answer </dev/tty
  [[ "${answer:-$2}" == [yY]* ]]
}

# The last command below makes the new PC continue at the first login. It may never
# fail: archinstall would stop there, before the PC can start.
base_config() { # options for the second part
  cat <<EOF
{
  "archinstall-language": "English",
  "audio_config": { "audio": "pipewire" },
  "bootloader_config": { "bootloader": "Limine", "uki": false, "removable": false },
  "kernels": ["linux", "linux-lts"],
  "locale_config": { "kb_layout": "us", "sys_enc": "UTF-8", "sys_lang": "en_US.UTF-8" },
  "network_config": { "type": "nm" },
  "ntp": true,
  "packages": ["git", "github-cli", "pciutils"],
  "swap": { "enabled": true, "algorithm": "zstd" },
  "custom_commands": ["curl -fsSL --retry 3 -o $self $url && bash $self --continue-at-login $* || true"]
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
  local options=("$@")
  if (($# == 0)); then
    if yes_no "Add snapshots to the boot menu, to go back after a bad update? [Y/n]" y; then options+=(--boot-snapshots); fi
    if yes_no "Is this a work PC? [y/N]" n; then options+=(--work); fi
  fi
  bigger_boot
  base_config "${options[@]}" >/tmp/base.json
  cat <<'EOF'

The menu opens next. Four things are left for you:
  Disk configuration   Partitioning: best-effort layout, your disk, btrfs, subvolumes: yes
                       Disk encryption: LUKS, a password, and the big partition
  Hostname             a name for this PC
  Authentication       User account: your name, a password, superuser: yes
  Timezone             where you are

Then choose Install. EVERYTHING ON THE DISK YOU CHOOSE IS ERASED.
EOF
  read -rp "Press Enter to continue " </dev/tty
  archinstall --config /tmp/base.json </dev/tty
  cat <<'EOF'

Finished? Take out the USB stick, restart with: reboot
Log in with your new user. The installation continues by itself.
EOF
}

continue_at_login() { # options
  echo "$*" >"$saved"
  chmod 755 "$self"
  # Only for a person at a prompt. The desktop's login reads this folder too.
  cat >"$hook" <<EOF
# Continues the installation. Removed when it has finished.
case \$- in *i*) if [ "\$(id -u)" -ge 1000 ]; then $self; fi ;; esac
EOF
}

wait_for_internet() {
  if command -v nm-online >/dev/null; then nm-online -q -t 20 || true; fi
  until curl -fsS -m 10 -o /dev/null https://github.com; do
    read -rp "No internet yet. Plug in a cable, or press Enter to choose a Wi-Fi network. " </dev/tty
    nmtui connect </dev/tty || true
  done
}

install_rest() {
  local target=$HOME/$repo options=("$@")
  if [[ -f "$saved" ]]; then
    if (($# == 0)); then read -ra options <"$saved" || true; fi
    printf '\n%s\n' "The installation continues. If it stops, or you stop it with Ctrl+C: log in again, or run finish-setup"
    trap 'code=$?; ((code == 0)) || echo "Not finished yet. Read the lines above, then run: finish-setup"' EXIT
  fi
  wait_for_internet
  if ! command -v gh >/dev/null || ! command -v git >/dev/null; then
    sudo pacman -Syu --needed --noconfirm git github-cli
  fi
  if ! gh auth status >/dev/null 2>&1; then
    echo; printf '%s\n' "Log in to GitHub: press Enter twice, then open github.com/login/device on your phone" \
      "and type in the code from this screen. It can't open a browser here, that is normal."
    gh auth login --hostname github.com --git-protocol https --web </dev/tty
  fi
  if [[ -d "$target/.git" ]]; then
    git -C "$target" pull --ff-only
  else
    gh repo clone "$repo" "$target"
  fi
  "$target/setup/install.sh" "${options[@]}" </dev/tty
  if [[ -f "$saved" ]]; then
    sudo rm -f "$hook" "$saved" "$self"
    trap - EXIT
    read -rp "Everything is installed. Press Enter to restart. " </dev/tty
    systemctl reboot
  fi
}

if [[ "${1:-}" == --continue-at-login ]]; then
  continue_at_login "${@:2}"
elif [[ -d /run/archiso ]]; then
  install_base "$@"
else
  install_rest "$@"
fi
