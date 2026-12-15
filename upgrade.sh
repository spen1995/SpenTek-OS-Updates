#!/bin/bash
# SpenTek OS: bring an older install up to the newest SpenTek OS, in one command.
#
#   curl -fsSLo /tmp/spentek-upgrade.sh https://raw.githubusercontent.com/spen1995/SpenTek-OS-Updates/main/upgrade.sh
#   sudo bash /tmp/spentek-upgrade.sh
#
# For SpenTek OS installs from before "SpenTek OS upgrade available" was in SpenTek Welcome. It:
#   1. connects this computer to SpenTek OS updates, if it isn't yet (checked against the SpenTek key below)
#   2. updates everything, which brings the newest spentek-system and spentek-desktop
#   3. runs spentek-os-upgrade --apply: new SpenTek apps, services, and the rescue menu in the boot menu
# After this, SpenTek Welcome tells you about anything newer by itself.
# (source: SpenTek-OS tools/upgrade.sh; published as upgrade.sh in SpenTek-OS-Updates)
set -euo pipefail
URL=https://raw.githubusercontent.com/spen1995/SpenTek-OS-Updates/main/x86_64
FPR=62C2852EFDED8996373C43B555AFCB78BE74A72F   # the SpenTek OS signing key; nothing else is trusted
say() { printf '\033[1;35m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m==> %s\033[0m\n' "$*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "run it with sudo: sudo bash $0"
command -v pacman >/dev/null || die "this isn't an Arch-based system"
[[ -e /var/lib/pacman/db.lck ]] && die "pacman is busy (an update or install is running); try again when it's done"

connected() { pacman -Q spentek-keyring >/dev/null 2>&1 && pacman-conf -r spentek >/dev/null 2>&1; }

if connected; then
  say "Already connected to SpenTek OS updates"
else
  say "Connecting to SpenTek OS updates"
  T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
  get() { curl -fsSL --proto '=https' --tlsv1.2 --connect-timeout 10 --max-time 300 --retry 2 -o "$2" "$1"; }
  get "$URL/spentek.db" "$T/spentek.db" && get "$URL/spentek.db.sig" "$T/spentek.db.sig" \
    && get "$URL/spentek-signing-key.asc" "$T/key.asc" || die "SpenTek OS updates aren't reachable (is the internet on?)"
  export GNUPGHOME=$T/gnupg; mkdir -m700 "$GNUPGHOME"
  gpg --batch --quiet --import "$T/key.asc" 2>/dev/null || die "the published key can't be read"
  got=$(gpg --batch --with-colons --list-keys | awk -F: '/^fpr:/ {print $10; exit}')
  [[ $got == "$FPR" ]] || die "the published key ($got) is NOT the SpenTek key ($FPR); stopping"
  gpg --batch --quiet --verify "$T/spentek.db.sig" "$T/spentek.db" 2>/dev/null || die "the package list isn't signed by SpenTek; stopping"
  file=$(bsdtar -xOf "$T/spentek.db" --include='spentek-keyring-*/desc' 2>/dev/null | awk '/^%FILENAME%$/ {getline; print; exit}')
  [[ $file =~ ^spentek-keyring-[A-Za-z0-9._+-]+\.pkg\.tar\.zst$ ]] || die "no spentek-keyring in the package list"
  get "$URL/$file" "$T/$file" && get "$URL/$file.sig" "$T/$file.sig" || die "couldn't download $file"
  gpg --batch --quiet --verify "$T/$file.sig" "$T/$file" 2>/dev/null || die "$file isn't signed by SpenTek; stopping"
  unset GNUPGHOME
  pacman-key --list-keys >/dev/null 2>&1 || pacman-key --init >/dev/null
  pacman-key --add "$T/key.asc" >/dev/null 2>&1 && pacman-key --lsign-key "$FPR" >/dev/null 2>&1 || die "pacman-key couldn't add the SpenTek key"
  pacman -U --noconfirm --needed "$T/$file" >/dev/null || die "couldn't install $file"
  connected || die "spentek-keyring is installed but pacman.conf has no [spentek] section"
  say "Connected (key $FPR)"
fi

say "Updating everything (this is the long part)"
# --ask 4: yes to swapping conflicting packages (stock VeraCrypt -> SpenTek Vault)
pacman -Syu --needed --noconfirm --ask 4 spentek-system spentek-desktop || die "the update didn't finish (see above)"
command -v spentek-os-upgrade >/dev/null || die "spentek-os-upgrade is missing after the update (is spentek-system up to date?)"

say "Bringing SpenTek OS up to date"
restart=0 rc=0
while IFS= read -r l; do
  case $l in
    STEP\ *) say "${l#STEP }" ;;
    LOG\ *) printf '    %s\n' "${l#LOG }" ;;
    RESTART) restart=1 ;;
    DONE) say "SpenTek OS is up to date" ;;
    FAIL\ *) rc=1; printf '\033[1;31m==> %s\033[0m\n' "${l#FAIL }" ;;
    *) printf '    %s\n' "$l" ;;
  esac
done < <(spentek-os-upgrade --apply 2>&1)
(( rc == 0 )) || exit 1
(( restart )) && say "Restart to finish (a new kernel or driver came with the update)"
exit 0
