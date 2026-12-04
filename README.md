# alpine-os-ss-ranked

Complete sanitized copy of this customized **Alpine Linux 3.24.4 (`aarch64`)** OS environment — combining a browsable, reproducible Git repository (with Git LFS for large custom binaries) and a full sanitized rootfs snapshot attached to the GitHub Releases page.

---

## What Is Included

### 1. Browsable Git Repository (Reproducible OS Config & Projects)
- **`manifests/`** — `os-release`, full `/etc/apk/world` package manifest, `/etc/apk/repositories`, complete `apk list --installed` snapshot (870 packages), and `/usr/local/bin` symlink map.
- **`etc/`** — System hardening (`/etc/profile`, `/etc/profile.d/hardening.sh`, `/etc/modprobe.d/hardening.conf`, `/etc/login.defs`, `/etc/security/limits.conf`, `/etc/issue`, `/etc/issue.net`), AIDE and `rkhunter` configs, OpenRC init scripts & `conf.d` files (`file-watch-scanner`, `gitea`, `sectools-upgrade`), APK commit hook (`90-sectools-upgrade`), `/etc/gitconfig` (Git LFS), and sanitized `etc/gitea/app.ini.template`.
- **`home/`** — Sanitized `.bashrc` (with `os-desktop` login autostart and safety guards), `.bash_profile`, `.config/os-desktop.conf`, and `.searchsploit_rc`.
- **`projects/`** — Full source of all custom OS projects:
  - `alpine-tui-desktop` — Native C11 `ncursesw`/`panelw` full-OS terminal desktop (`os-desktop`, also published at [Mr-Kumar-Abhishek/alpine-tui-desktop](https://github.com/Mr-Kumar-Abhishek/alpine-tui-desktop))
  - `realtime-scanner` — Real-time `inotifywait` malware/rootkit file watcher (`ClamAV`, `rkhunter`, `chkrootkit`)
  - `gitea-tools` — Local Gitea repository helper & service scripts
  - `sectools-setup` — Reproducible Parrot/Kali CLI security tooling installers, APK upgrade hooks, and man-page generator
- **`usr/local/share/man/`** — Full custom `man-db` collection (`man1`, `man5`, `man7`, `man8`).
- **`binaries/` (Git LFS)** — Custom compiled/standalone binaries (`trivy`, `aide`, `rkhunter`, `os-desktop`, `chkrootkit-wrapper`).
- **`scripts/`** — `restore.sh` (reproduces the OS on any fresh Alpine install) and `make-rootfs-snapshot.sh` (builds the sanitized full-OS rootfs snapshot).

### 2. Full Sanitized RootFS Snapshot (GitHub Release `v1.0-snapshot`)
For a complete, ready-to-extract copy of the entire Alpine Linux root filesystem (including `/usr`, `/opt/sectools`, `/etc`, `/home/userland`, `/var`, `/bin`, `/sbin`, `/lib`), download the compressed `tar.zst` archive from the **[Releases](../../releases)** page.

---

## Privacy & Security Sanitization Guarantee

Before creating this public repository and rootfs snapshot, the OS was audited and **all personal data, private keys, credentials, and Antigravity (`agy`) files were excluded or sanitized**:

- **Excluded SSH keys:** `~/.ssh/` (`id_ed25519`, `id_ed25519.pub`, `authorized_keys`, `known_hosts`), `/etc/dropbear/*_host_key*`, `/etc/ssh/*_key*`, `/root/.ssh/`
- **Excluded `agy` & conversation history:** `~/.local/bin/agy*`, `~/.gemini/`, `~/.config/antigravity/`, `~/.cache/antigravity/`, and the `ANTIGRAVITY_CONVERSATION_ID` guard in `.bashrc`
- **Excluded tokens & auth state:** `~/.config/gh/` (GitHub OAuth token), `~/.local/state/gh/`, `~/.config/subfinder/uuid.txt`
- **Excluded password hashes, logs & histories:** `/etc/shadow*`, `/etc/gshadow*`, `~/.bash_history`, `/root/.bash_history`, `~/.msf4/logs/`, `/var/log/*`, `/var/lib/gitea/db/*`, `/var/lib/gitea/data/*`, user caches
- **Sanitized configs:** `/etc/gitea/app.ini` has `SECRET_KEY`, `INTERNAL_TOKEN`, `JWT_SECRET`, and `LFS_JWT_SECRET` replaced with placeholders (`REPLACE_ME_*`)
- **Excluded virtual & Android host mounts:** `/proc`, `/sys`, `/dev`, `/run`, `/tmp`, `/mnt`, `/sdcard`, `/storage`, `/host-rootfs`, `/system`, `/apex`, `/data`, `/linkerconfig`, `/Intents`, `/support`

---

## How to Restore

### Option A: Extract the Full RootFS Snapshot (GitHub Release)
Download all release assets from `v1.0-snapshot`, verify checksums, and extract into a clean rootfs directory:

```sh
# Verify checksums
sha256sum -c SHA256SUMS.txt

# If split into .partXX chunks, recombine and extract:
cat alpine-os-ss-ranked-rootfs.tar.zst.part* | zstd -d | sudo tar --numeric-owner -xpf - -C /path/to/new-rootfs

# (Or if single file:)
# zstd -d -c alpine-os-ss-ranked-rootfs.tar.zst | sudo tar --numeric-owner -xpf - -C /path/to/new-rootfs
```

After extracting into a new rootfs:
1. Set passwords for `root` and `userland` (`passwd root && passwd userland`), since `/etc/shadow` is intentionally omitted.
2. Regenerate SSH host keys if using Dropbear/OpenSSH, and replace placeholders in `/etc/gitea/app.ini` if enabling local Gitea.

### Option B: Reproduce From Git on Fresh Alpine Linux
```sh
git lfs install
git clone https://github.com/Mr-Kumar-Abhishek/alpine-os-ss-ranked.git
cd alpine-os-ss-ranked
sudo sh scripts/restore.sh                # Core OS, configs, projects, man pages, custom binaries
sudo sh scripts/restore.sh --with-sectools # Also rebuild /opt/sectools (Go/Python/Ruby tools)
```

---

## Engineering Metrics

See [COCOMO_REPORT.md](COCOMO_REPORT.md) for the full SLOC breakdown and COCOMO 81 / COCOMO II effort, schedule, and cost estimates for `alpine-os-ss-ranked` and the combined deduplicated portfolio with `alpine-tui-desktop`.
