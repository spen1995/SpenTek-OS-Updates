# SpenTek OS updates

The update source for SpenTek OS's own packages (branding, theme, desktop defaults, system tools,
network privacy guard, update notifier). It's a pacman repository kept in this repo's
[`x86_64` release](https://github.com/spen1995/SpenTek-OS-Updates/releases/tag/x86_64).

- Every package and the package list (`spentek.db`) are signed with the SpenTek signing key.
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
Server = https://github.com/spen1995/SpenTek-OS-Updates/releases/download/x86_64
# <<< SpenTek OS updates
```

## Adding it by hand (a machine installed before the keyring existed)

```sh
base=https://github.com/spen1995/SpenTek-OS-Updates/releases/download/x86_64
curl -fsSLO "$base/spentek-signing-key.asc"
gpg --show-keys spentek-signing-key.asc       # check the fingerprint is the SpenTek key you expect
sudo pacman-key --add spentek-signing-key.asc
sudo pacman-key --lsign-key <FINGERPRINT>     # the 40-character fingerprint shown above
# then install the keyring from the release page (spentek-keyring-*.pkg.tar.zst); it sets up the rest:
sudo pacman -U "$base/spentek-keyring-1-1-any.pkg.tar.zst"
sudo pacman -Syu
```

SpenTek Doctor (Updates section) shows whether a machine is set up and when it last checked.

## Publishing (maintainer)

Packages are published from the SpenTek OS build repo with `./publish-updates.sh`. It signs on the
maintainer's own machine, where the private key stays. Don't upload files to the release by hand:
the script uploads the packages before the list that names them, and removes old versions.
