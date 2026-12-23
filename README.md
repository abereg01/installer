# Installer

Starts an Arch Linux install, then downloads a private setup repo and runs it.

Run this twice on the new PC: first from the Arch USB stick, then again after restarting and logging in.

```sh
bash <(curl -fsSL https://raw.githubusercontent.com/abereg01/installer/main/starter.sh)
```

The first run erases the disk you choose in the menu. The second run asks you to log in to GitHub, and only works with an account that can open the private repo.
