# AcreetionOS 32 Edition

32-bit (i686) Community Edition.

> Self-contained archiso profile. Packages come from Arch Linux 32
> (archlinux32.org) mirrors — upstream Arch dropped i686 in 2017 and
> its mirrors carry no 32-bit repositories.

## Build

Prerequisites: root, `archiso` and its build deps, plus the Arch Linux 32
keyring populated on the host (pacstrap verifies packages against the host
keyring — an x86_64 host is fine, the keyring package is `arch=any`):

```bash
# download the current archlinux32-keyring-*-any.pkg.tar.zst from
# https://mirror.archlinux32.org/i686/core/ , then:
sudo pacman-key --init   # skip if the keyring was already initialised
sudo pacman -U ./archlinux32-keyring-*-any.pkg.tar.zst
sudo pacman-key --populate archlinux32
./build.sh
```

ISO lands in `./ISO/`. CI builds weekly and on push, then publishes a GitHub
release with the ISO asset.

> **Desktop:** XFCE. Cinnamon was dropped because it no longer resolves
> against Arch Linux 32 (`tracker3-miners` needs a soname nothing provides
> since the tinysparql rename) — see issue #12.

## Layout

| Path | Purpose |
|------|---------|
| `profiledef.sh` | Edition metadata |
| `packages.i686` | Static package list (Arch Linux 32 repos) |
| `pacman.conf` | Build-time pacman config: Arch Linux 32 mirrors, `i686` |
| `airootfs/` | Live-environment overlay (DM, configs) |
| `.github/workflows/` | CI: ISO build + lint + release |

## Community

- **Discord:** AcreetionOS Community Server
- **Issues:** https://github.com/spivanatalie64/acreetionos32/issues
- **Website:** https://acreetionos.org
