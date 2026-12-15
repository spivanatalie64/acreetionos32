#!/usr/bin/env bash
# customize_airootfs.sh — runs inside the build chroot before squashing
set -e
echo "en_US.UTF-8 UTF-8" >> /etc/locale.gen
locale-gen
ln -sf /usr/share/zoneinfo/UTC /etc/localtime
# pacstrap copies the build HOST's /etc/pacman.d/mirrorlist into the target
# by default; on an x86_64 build host that is the upstream x86_64 list,
# which has no i686 repos. Rewrite it with the Arch Linux 32 servers
# (same list as airootfs/etc/pacman.d/mirrorlist and pacman.conf) so the
# live/installed system can actually reach its repositories.
cat > /etc/pacman.d/mirrorlist <<- 'MIRRORLIST_EOF'
##
## Arch Linux 32 repository mirrorlist for i686
## Source: https://www.archlinux32.org/mirrorlist/?country=all&protocol=https
##
Server = https://mirror.archlinux32.org/$arch/$repo
Server = https://de.mirror.archlinux32.org/$arch/$repo
Server = https://archlinux32.andreasbaumann.cc/$arch/$repo
Server = https://mirror.clarkson.edu/archlinux32/$arch/$repo
Server = https://mirror.math.princeton.edu/pub/archlinux32/$arch/$repo
Server = https://mirror.franscorack.com/arch32/$arch/$repo
Server = https://mirror.ufscar.br/archlinux32/$arch/$repo
Server = https://mirror.datacenter.by/pub/archlinux32/$arch/$repo
Server = https://mirror.juniorjpdj.pl/archlinux32/$arch/$repo
Server = https://mirror.yandex.ru/archlinux32/$arch/$repo
MIRRORLIST_EOF
# XFCE defaults that sit at package-owned paths (xsettings.xml from
# xfce4-settings, xfce4-keyboard-shortcuts.xml from libxfce4ui, uca.xml
# from thunar) cannot ship in the overlay at their final location:
# mkarchiso copies airootfs BEFORE pacstrap, and pacman aborts the whole
# transaction on "exists in filesystem" conflicts. They are staged in
# /root/xfce-defaults and copied over the package versions here, after
# pacstrap has installed them. The other channel XMLs ship in place —
# no package owns those paths.
install -D -m 0644 /root/xfce-defaults/xsettings.xml \
  /etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xsettings.xml
install -D -m 0644 /root/xfce-defaults/xfce4-keyboard-shortcuts.xml \
  /etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-keyboard-shortcuts.xml
install -D -m 0644 /root/xfce-defaults/uca.xml /etc/xdg/Thunar/uca.xml
rm -rf /root/xfce-defaults
for svc in NetworkManager.service sshd.service choose-mirror.service \
           pacman-init.service reflector.service chronyd.service; do
  if [ -e "/usr/lib/systemd/system/$svc" ] || [ -e "/etc/systemd/system/$svc" ]; then
    systemctl enable "$svc" || true
  fi
done
# LightDM must be enabled as the display manager: graphical.target
# wants display-manager.service, and without this enablement the image
# boots to a tty getty with no graphical session at all (found by QEMU
# boot test; the loop above never included lightdm). Do not swallow
# failure here — a broken display manager must fail the build loudly.
if [ -e /usr/lib/systemd/system/lightdm.service ]; then
  systemctl enable lightdm.service
fi
# Autologin for the live root session (10-desktop.conf sets
# autologin-user=root): lightdm-autologin's pam_succeed_if requires
# membership in the autologin group, which Arch's lightdm package does
# not create — without this, autologin falls through to pam_unix and
# the empty root password is rejected (no nullok in system-login).
# Found by QEMU boot test: greeter accepted "root" then bounced the
# empty password back to the username prompt.
groupadd -f autologin
usermod -aG autologin root
# Work around the fontconfig/pango mismatch in stable Arch Linux 32:
# stable fontconfig is 2.14.1 (2022) and lacks
# FcConfigSetDefaultSubstitute, which current pango needs — every GTK
# app dies with a symbol lookup error (lightdm-gtk-greeter exited 127,
# LightDM restart-looped to a black screen; found by QEMU boot test).
# A fixed fontconfig 2.18.4 build exists in extra-staging but is not
# promoted yet. The staged copy in /root (sha256 checked against the
# staging repo DB and GPG-verified when imported) replaces the stable
# one here; this becomes a no-op once stable fontconfig reaches
# 2.18.4 — remove the staged files and this block when that happens.
_fc_ver="$(pacman -Q fontconfig 2>/dev/null | awk '{print $2}')"
if [ -n "$_fc_ver" ] && [ "$(vercmp "$_fc_ver" "2:2.18.4-1.0")" -lt 0 ]; then
  # pacstrap no longer copies the host keyring into the target (modern
  # archiso leaves keyring creation to pacman-init.service at first
  # boot), so initialise and populate here or pacman -U has no keyring
  # to verify with ("Public keyring not found" — run 49523836817).
  pacman-key --init
  pacman-key --populate archlinux32 archlinux
  # In-chroot pacman resolves Architecture=auto from the build kernel's
  # uname (x86_64) and rejects i686 packages as invalid architecture —
  # pin i686 in a scratch config for this local install only. Also drop
  # CheckSpace there: the chroot root is not a mountpoint, so pacman
  # cannot determine its mount point and aborts ("could not determine
  # root mount point /" — run 49529428889). Disk space for one local
  # package mid-build is not a meaningful check anyway.
  sed -e 's/^Architecture.*/Architecture = i686/' -e '/^CheckSpace/d' \
    /etc/pacman.conf > /tmp/i686-pacman.conf
  pacman --config /tmp/i686-pacman.conf -U --noconfirm "/root/fontconfig-2:2.18.4-1.0-i686.pkg.tar.zst"
  # The gtk/pixbuf loader caches were generated during pacstrap with
  # the broken fontconfig and failed; regenerate them now that the
  # fixed library is in place (svg pixbuf loader may still lag on
  # libxml2 — cache generation tolerates missing loaders).
  gtk-query-immodules-3.0 --update-cache || true
  gdk-pixbuf-query-loaders --update-cache || true
fi
rm -f "/root/fontconfig-2:2.18.4-1.0-i686.pkg.tar.zst" \
      "/root/fontconfig-2:2.18.4-1.0-i686.pkg.tar.zst.sig"
passwd -d root
cat > /etc/hosts <<- 'HOSTS_EOF'
127.0.0.1   localhost
::1         localhost
127.0.1.1   acreetionos-live.localdomain acreetionos-live
HOSTS_EOF
echo "customize_airootfs.sh: done"
