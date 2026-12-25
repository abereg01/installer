# Installer

Installs an Arch Linux PC with my own setup: desktop, software, settings and guides. You type one command. After that you answer a few questions, restart, and log in, and the rest goes by itself.

**It erases the disk you choose.** Save anything you want to keep first, and open this page on your phone.

As of December 2026 this has been rehearsed in containers, but not yet on a real PC.

You need:

- a USB stick of 2 GB or more, which is erased too
- internet, by cable if you can
- a GitHub account that can open the private setup repo

## 1. Make the USB stick

Download the Arch ISO from [archlinux.org/download](https://archlinux.org/download/).

- **On Windows:** write it with [Rufus](https://rufus.ie). If Rufus asks, choose DD mode.
- **On Linux:** find the stick with `lsblk`, then run this with its name in place of `sdX`. Check the name twice.

  ```sh
  sudo dd if=archlinux-x86_64.iso of=/dev/sdX bs=4M conv=fsync oflag=direct status=progress
  ```

## 2. Start the PC from the stick

1. Put the stick in, turn the PC on, and keep tapping the key for the boot menu. It is often F12, and F10 on an Intel NUC.
2. Choose the USB stick, then **Arch Linux install medium**.
3. Wait for a line that ends with `#`. You can type there.

If the stick is refused, turn off Secure Boot in the BIOS settings.

## 3. Get ready

**Keyboard:** it is set to US. For another one, use `loadkeys` with its name, such as `loadkeys sv-latin1`.

**Internet:** a cable works by itself. For Wi-Fi, run this with the name of your network:

```sh
iwctl station wlan0 connect "Network name"
```

Check it with `ping -c 3 archlinux.org`.

## 4. Run the command

```sh
curl -L https://github.com/abereg01/installer/raw/main/starter.sh | bash
```

It asks two questions:

| Question | Answer |
|---|---|
| Add snapshots to the boot menu? | Yes, by pressing Enter. You can then go back after a bad update |
| Is this a work PC? | Press Enter for no, or type `y` for yes |

<details>
<summary>Don't want to type that? Paste it from another computer.</summary>

1. On the new PC, run `passwd` and choose a temporary password. Then run `ip -br address` to see its address.
2. On the other computer, run `ssh root@ADDRESS` and paste the command there.

</details>

## 5. Fill in the menu

Move with the arrow keys. Enter chooses, Space ticks a box, Esc goes back. Most of it is already filled in, so leave the rest alone.

| Open | Then |
|---|---|
| **Disk configuration**, Partitioning | 1. Use a best-effort default partition layout<br>2. Tick your disk with Space, then Enter<br>3. Choose **btrfs**<br>4. Subvolumes: **yes**<br>5. **Use compression** |
| **Disk configuration**, Disk encryption | 1. Encryption type: **LUKS**<br>2. Encryption password: you type this at every start<br>3. Partitions: tick the big one with Space |
| **Hostname** | A name for the PC |
| **Authentication**, User account | Add a user: name, password, and **yes** to superuser |
| **Timezone** | Where you are. Press `/` to search |

The encryption password is typed on a **US keyboard**, unless you change the keyboard under Locales. Letters and digits are the safest. Without this password nobody can open the disk, so write it down.

Check the disk name one last time, then choose **Install**. When it asks what to do next, choose **Reboot system** and take out the stick.

## 6. Log in, and the rest goes by itself

1. Type the encryption password, then log in with the user you made. The installation continues.
2. Without a cable, it lets you choose a Wi-Fi network.
3. **GitHub:** press Enter twice. Open [github.com/login/device](https://github.com/login/device) on your phone, type in the code from the screen, and approve. A line about a web browser that fails is normal.
4. Type your own password when it asks. After that you can walk away. This is the longest part.
5. When it says everything is installed, press Enter to restart.

## 7. Done

The new login screen appears. Log in, press **Super+/** (Super is the Windows key) and open "First day". It shows the last few things to do.

## If something goes wrong

| What you see | What to do |
|---|---|
| The installation stopped halfway | Read the last lines, then run `finish-setup`. It is safe to repeat |
| Nothing happens after you log in | Check the internet, then run the command from step 4 again |
| `Could not resolve host` | No internet. On the USB stick, see step 3. On the new PC, run `nmtui` |
| GitHub can't find the repo | You logged in with the wrong account. Run `gh auth logout`, then `finish-setup` |
| The PC starts from the stick again | Take it out and restart |
| The encryption password is refused | Try it as if the keyboard were US |
| No desktop after the last restart | Press Ctrl+Alt+F3, log in, and run `niri-session` for the simple desktop |

## What the command does

[`starter.sh`](starter.sh) starts Arch's own installer with most answers filled in. It also leaves a small program on the new PC, `finish-setup`, that continues at your first login. That downloads the private setup repo, runs its installer, and removes itself at the end. Nothing private is in this repo.
