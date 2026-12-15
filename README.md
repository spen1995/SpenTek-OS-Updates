# SpenTek OS updates

The update source for SpenTek OS's own packages (branding, theme, desktop defaults, system tools,
network privacy guard, update notifier). It's a pacman repository kept in this repo's
[`x86_64/`](x86_64) folder; pacman downloads it from `raw.githubusercontent.com`.

- Every package and the package list (`spentek.db`) are signed with the SpenTek signing key:
  `62C2 852E FDED 8996 373C  43B5 55AF CB78 BE74 A72F`.
  pacman only installs what that key signed, and refuses anything changed on the way.
- Machines installed from a SpenTek ISO that includes `spentek-keyring` use this repo by
  themselves. Updates arrive with normal updates (SpenTek Update in the tray, or `sudo pacman -Syu`).
- Nothing else is published here: no source code and no private components.

## What a machine's pacman.conf gets

`spentek-keyring` adds this above `[core]`, and removes it again if you uninstall the keyring:

```ini
# >>> SpenTek OS updates (managed by spentek-keyring)
[spentek]
SigLevel = Required DatabaseRequired
Server = https://raw.githubusercontent.com/spen1995/SpenTek-OS-Updates/main/x86_64
# <<< SpenTek OS updates
```

## Adding it by hand (a machine installed before the keyring existed)

```sh
base=https://raw.githubusercontent.com/spen1995/SpenTek-OS-Updates/main/x86_64
curl -fsSLO "$base/spentek-signing-key.asc"
gpg --show-keys spentek-signing-key.asc       # must show 62C2852EFDED8996373C43B555AFCB78BE74A72F
sudo pacman-key --add spentek-signing-key.asc
sudo pacman-key --lsign-key 62C2852EFDED8996373C43B555AFCB78BE74A72F
# then install the keyring (see x86_64/ for the current file name); it sets up the rest:
sudo pacman -U "$base/spentek-keyring-1-2-any.pkg.tar.zst"
sudo pacman -Syu
```

SpenTek Doctor (Updates section) shows whether a machine is set up and when it last checked.

## Publishing (maintainer)

Packages are published from the SpenTek OS build repo with `./publish-updates.sh`, which signs them,
commits them to `x86_64/` and pushes. Don't change `x86_64/` by hand: the script checks every
signature before pushing and keeps the previous versions one more round, so machines with a
slightly older package list can still download what it lists.

## Upgrading an older SpenTek OS

Installs from before SpenTek Welcome's "SpenTek OS upgrade available" banner can catch up in one go
(connects to these updates if needed, updates everything, then adds new SpenTek apps, services and the rescue menu):

    curl -fsSLo /tmp/spentek-upgrade.sh https://raw.githubusercontent.com/spen1995/SpenTek-OS-Updates/main/upgrade.sh
    sudo bash /tmp/spentek-upgrade.sh
