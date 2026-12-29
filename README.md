# alpine-os-ss-ranked

Complete sanitized copy of a heavily customized **Alpine Linux 3.25.1 (`aarch64` / `musl`)** OS — transforming Alpine's ~8 MB minimal base into a **hardened, TUI-first cybersecurity and polyglot engineering workstation**.

Published in two synchronized forms:
1. A **browsable, reproducible Git repository** (configs, manifests, custom projects, man pages, restoration scripts, ISO builder, and Git LFS binaries).
2. A **bootable UEFI `aarch64` sanitized OS ISO** (`linux-virt` `7.3.11-0-virt` + live OverlayFS initramfs + zstd SquashFS) attached to **[GitHub Release `v3.1-iso`](../../releases/tag/v3.1-iso)**.

---

## Regular Alpine Linux vs. `alpine-os-ss-ranked`

Stock Alpine Linux (`alpine-minirootfs`) ships ~15–20 packages with BusyBox `ash`, no manual pages, no compiler toolchains, no desktop environment, and no security tooling. `alpine-os-ss-ranked` preserves Alpine's `musl`/OpenRC lightness while layering an end-to-end workstation stack:

| Dimension | Regular Alpine Linux (Stock Base) | `alpine-os-ss-ranked` (This OS) |
| :--- | :--- | :--- |
| **Footprint & Scale** | ~8 MB rootfs, ~15–20 APK packages | **1,079 APK packages** (`apk-tools 3.0.15-r0`, kernel `7.3.11-0-virt`, `287` explicit in [`manifests/apk-world`](manifests/apk-world)) |
| **User Interface & Shell** | Plain BusyBox `ash` prompt; no desktop or TUI | **Native C11 full-OS TUI desktop** (`os-desktop` v1.3.2 built on `libncursesw`/`libpanelw`) auto-launching on Bash login with 9 workspaces (incl. `9:Help` guide) & embedded POSIX PTY |
| **Security Posture & Hardening** | Minimal attack surface, but default `umask 022`, core dumps enabled, no FIM/AV/IDS, no module blacklists, no login banners | **`umask 027`**, SHA-512 password policy (`libpwquality`), **core dumps disabled**, unused kernel modules blacklisted, legal banners, **AIDE** SHA-256/512 FIM, **Lynis**, **ClamAV**, **rkhunter**, **chkrootkit**, **Trivy** |
| **Continuous Malware Defense** | None | Always-on **`file-watch-scanner`** OpenRC daemon (`inotifywait`) scanning newly created/incoming files across ClamAV, `rkhunter`, and `chkrootkit` |
| **Security & Pentest Toolkit** | None (0 tools, 0 wordlists) | **4-layer Kali/Parrot CLI toolkit** (`apk` + Go + Python venv + Ruby/Git/Metasploit/ExploitDB/SecLists/PayloadsAllTheThings) with automated `apk` upgrade hook |
| **Development Toolchains** | None | Full native **C/C++**, **Go**, **Rust/Cargo**, **Python 3**, **Ruby**, and **Perl** toolchains + `gdb-multiarch`, `radare2`, `strace`, `ltrace`, `pwntools` |
| **Version Control & Forge** | None | `git`, system-wide **`git-lfs`**, **`gh` CLI (`2.97.0`)**, plus a local loopback-only **Gitea** forge (`127.0.0.1:3000`) with LFS and helper scripts |
| **Offline Documentation** | Omitted by default (no `man` binary or pages) | Full **`man-db`** index, `-doc` packages across installed tools, plus **95+ custom authored/generated man pages** (`sections 1, 5, 7, 8`) browsable inside `os-desktop --man` |
| **Upgrade & Maintenance** | Manual `apk upgrade` only | Unified **`sectools-upgrade` / `apk-upgrade-all`** + automatic **`90-sectools-upgrade`** APK commit hook upgrading Go/Python/Ruby/Git/AV/Nuclei/wordlists alongside `apk` |
| **Reproducibility & Portability** | Ad-hoc manual state | Reproducible Git repo ([`scripts/restore.sh`](scripts/restore.sh) + Git LFS binaries) **and** bootable UEFI `aarch64` ISO (`v3.1-iso` via [`scripts/make-os-iso.sh`](scripts/make-os-iso.sh)) |

---

## Detailed Architectural Breakdown

### 1. Native C11 Terminal Desktop Environment (`os-desktop`)
Instead of a heavy X11/Wayland stack or a bare shell prompt, this OS ships a custom-engineered C11 desktop environment ([`projects/alpine-tui-desktop`](projects/alpine-tui-desktop), also published independently at [Mr-Kumar-Abhishek/alpine-tui-desktop](https://github.com/Mr-Kumar-Abhishek/alpine-tui-desktop)):
- **Hardened Binary:** Compiled directly against `ncurses-dev` (`libncursesw` + `libpanelw`) with `Full RELRO`, `Stack Canary`, `NX`, and `PIE` verified via `checksec`/`pwntools`.
- **Nine Integrated Workspaces:**
  1. **`1:Overview`** — Live CPU/memory/disk telemetry, daemon health, and one-key app launcher (`bash`, `tmux`, `htop`, `btop`, `ncdu`, `iptraf-ng`, `iftop`, `nethogs`, `bandwhich`, `mitmproxy`, `msfconsole`, `r2`, `gdb -tui`, `bvi`).
  2. **`2:Files`** — Full two-pane ncurses File Manager with permissions, live previews, CRUD (`n`/`M`/`R`/`d`), clipboard (`c`/`x`/`p`), properties (`i`), floating `[ Choose App ]` `"Open With..."`, shell-here (`t`), and single-file ClamAV/rootkit scanning (`s`).
  3. **`3:SecTools`** — Categorized launcher and documentation viewer for the entire installed security toolkit (`sectools(7)`).
  4. **`4:ManPages`** — Interactive `man-db` browser with section filters (`All`, `Custom/Local`, `1`, `5`, `7`, `8`), keyword search, live rendered preview, and `mandb` rebuild.
  5. **`5:Services`** — Control center for `file-watch-scanner`, `gitea`, `/var/quarantine`, `lynis`, `freshclam`, `rkhunter`, `chkrootkit`, and live logs.
  6. **`6:Packages`** — Unified Alpine `apk` and `sectools-upgrade` manager, repo search, installer, and commit-hook toggle.
  7. **`7:System`** — Live host telemetry (uptime, disk usage, interfaces) and scrollable process viewer.
  8. **`8:Terminal`** — Embedded POSIX PTY terminal emulator with ANSI color rendering, 600-line scrollback (`Ctrl+]`), automatic resize, and File Manager `t` directory handoff.
  9. **`9:Help`** — Interactive 12-topic User Guide (`--guide`, `:help`, `9`/`Alt+9`) with `/` search, scrollable topic reader, and expanded `?` detailed Help modal.
- **Safe Login Autostart:** Configured via [`home/.bash_profile`](home/.bash_profile) and [`home/.bashrc`](home/.bashrc) (with optional `~/.config/os-desktop.conf` override) using recursion and lockout safety guards (`OS_DESKTOP_ACTIVE`, `OS_DESKTOP_STARTED`, `SHLVL <= 1`, `TMUX`, `NO_DESKTOP`, `~/.no-desktop`), documented in `os-desktop.conf(5)`.

### 2. Four-Layer Kali & Parrot OS CLI Security Workstation (`/opt/sectools`)
Orchestrated by [`projects/sectools-setup`](projects/sectools-setup) across four layers — native `apk` packages, `/opt/sectools/go/bin`, an isolated `/opt/sectools/venv` Python virtualenv, and Ruby/Git frameworks + wordlists — all symlinked into `/usr/local/bin` ([`manifests/usr-local-symlinks.txt`](manifests/usr-local-symlinks.txt)):
- **Reconnaissance & Network Discovery:** `nmap` (`ncat`, `nping`, `nmap-scripts`), `masscan`, `naabu`, `arp-scan`, `arping`, `fping`, `nbtscan`, `dig`, `whois`, `dnsenum`, `dnsrecon`, `dnsx`, `fierce`, `recon-ng`, `subfinder`, `amass`, `assetfinder`, `mtr`, `traceroute`, `ndisc6`, `snmpwalk`, `ldapsearch`, `smbclient`, `enum4linux-ng`, `sherlock`, `holehe`.
- **Web, API & TLS Auditing:** `nuclei` (+ full `nuclei-templates`), `httpx`, `katana`, `ffuf`, `gobuster`, `dirsearch`, `sqlmap`, `nikto`, `dalfox`, `commix`, `wafw00f`, `whatweb`, `wpscan`, `arjun`, `jwt_tool`, `hakrawler`, `gau`, `waybackurls`, `httprobe`, `uro`, `qsreplace`, `anew`, `gf`, `interactsh-client`, `sslscan`, `sslyze`, `testssl.sh`, `cadaver`, `httpie`, `xh`, `websocat`.
- **Exploitation, Post-Exploitation & Active Directory:** **Metasploit Framework** (`msfconsole`, `msfvenom`, `msfdb`, `msfrpc`, `msfrpcd`), **ExploitDB** (`searchsploit` + [`etc/searchsploit_rc`](etc/searchsploit_rc)), full **Impacket** suite (`secretsdump.py`, `psexec.py`, `wmiexec.py`, `smbexec.py`, `ntlmrelayx.py`, `GetNPUsers.py`, `GetUserSPNs.py`, `ticketer.py`), `responder`, `evil-winrm`, `kerbrute`, `certipy`, `coercer`, `bloodhound-python`, `ldapdomaindump`, and `PEASS-ng`.
- **Password & Hash Auditing:** `hydra`, `john`, `hashid`, `name-that-hash` (`nth`), plus `/usr/share/wordlists/seclists` (**SecLists**) and `/usr/share/wordlists/payloadsallthethings` (**PayloadsAllTheThings**).
- **Traffic Analysis, Proxying & Tunneling:** `tcpdump`, `tshark`, `ngrep`, `tcpflow`, `tcpreplay`, `scapy`, `mitmproxy`, `proxychains4`, `tor`, `torsocks`, `openvpn`, `wireguard-tools`, `chisel`, `iodine`, `stunnel`, `socat`, `netcat-openbsd`, `autossh`, `iftop`, `nethogs`, `iptraf-ng`, `bandwhich`.
- **Reverse Engineering, Binary Exploitation & Forensics:** `radare2` (`r2`), `gdb`, `gdb-multiarch`, `pwntools` (`pwn`/`checksec`), `ROPgadget`, `capstone`, `unicorn`, `yara`, `sleuthkit`, `testdisk`, `Volatility 3` (`vol`/`volshell`), `strace`, `ltrace`, `exiftool`, `zsteg`, `patchelf`, `upx`, `bvi`, `xxd` (`9.2.1611-r0`), `nasm`, `yasm`.
- **Unified Upgrade Hook:** [`etc/apk/commit_hooks.d/90-sectools-upgrade`](etc/apk/commit_hooks.d/90-sectools-upgrade) and [`projects/sectools-setup/sectools-upgrade.sh`](projects/sectools-setup/sectools-upgrade.sh) keep all non-APK tools, wordlists, AV databases, and templates upgraded alongside `apk upgrade`.

### 3. Defense-in-Depth Hardening & Real-Time Malware Monitoring
- **Real-Time File Creation Scanner (`file-watch-scanner`):** Custom OpenRC daemon ([`projects/realtime-scanner`](projects/realtime-scanner), [`etc/init.d/file-watch-scanner`](etc/init.d/file-watch-scanner)) using `inotifywait` with premature-termination protection to automatically scan incoming/newly created files via **ClamAV**, **`rkhunter`**, and **`chkrootkit`**.
- **Integrity, Secret & Vulnerability Auditing:** **AIDE** ([`etc/aide/aide.conf`](etc/aide/aide.conf) verifying `/etc`, `/bin`, `/sbin`, `/usr/bin`, `/usr/sbin`, `/usr/local/{bin,sbin}` with SHA-256 + SHA-512), **Trivy** (tracked via Git LFS in `binaries/trivy`), **Lynis**, **`gitleaks`**, **`trufflehog`**, **`bandit`**, and `mtree-portable`.
- **OS & Kernel Hardening (`/etc`):**
  - Restrictive default `umask 027` in [`etc/profile`](etc/profile) and [`etc/login.defs`](etc/login.defs) (SHA-512 password hashing 5,000–10,000 rounds, 90-day expiration, `libpwquality`).
  - Core dumps disabled globally via [`etc/profile.d/hardening.sh`](etc/profile.d/hardening.sh) (`ulimit -c 0`) and [`etc/security/limits.conf`](etc/security/limits.conf).
  - Uncommon/unused kernel modules (`usb-storage`, `dccp`, `sctp`, `rds`, `tipc`) blacklisted in [`etc/modprobe.d/hardening.conf`](etc/modprobe.d/hardening.conf).
  - Legal monitoring & authorization banners in [`etc/issue`](etc/issue) and [`etc/issue.net`](etc/issue.net).

### 4. Polyglot Development Stack & Self-Hosted Offline Git Forge
- **Local Offline Gitea Forge:** Pre-configured via [`projects/gitea-tools`](projects/gitea-tools), [`etc/init.d/gitea`](etc/init.d/gitea), and sanitized [`etc/gitea/app.ini.template`](etc/gitea/app.ini.template) (loopback-only `127.0.0.1:3000`, `OFFLINE_MODE = true`, SQLite, LFS server enabled, SSH disabled) + `gitea-new-project(1)`.
- **VCS & GitHub Workflow:** `git`, system-wide **`git-lfs`** ([`etc/gitconfig`](etc/gitconfig)), and **`gh` CLI (`2.97.0`)** with bash completions and man pages.
- **Full Native Toolchains:** C/C++ (`build-base`, `cmake`, `autoconf`, `automake`, `bison`, `flex`, `nasm`, `yasm`), **Go**, **Rust/Cargo**, **Python 3**, **Ruby**, **Perl**, modern CLI/text-mode browsers (`lynx`, `links`, `elinks`, `w3m`, `w3m-image` + `-doc`), CLI utilities (`jq`, `ripgrep`, `fd`, `age`, `sops`, `tmux`), plus optional headless X11/VNC (`xvfb`, `x11vnc`, `twm`, `xterm`, `mesa-gl`, `pulseaudio`).

### 5. Complete Offline Documentation (`man-db`)
- Full `man-db` database plus `-doc` packages across installed tools (`apk-tools-doc`, `vim-doc`, `lynx-doc`, `links-doc`, `elinks-doc`, `w3m-doc`, etc.) and **97+ custom man pages** in [`usr/local/share/man`](usr/local/share/man) (`man1`, `man5`, `man7`, `man8`) generated via [`projects/sectools-setup/generate-manpages.py`](projects/sectools-setup/generate-manpages.py) and authored for all custom OS services, compilers, and desktop tools (`os-desktop(1)`, `os-desktop.conf(5)`, `cplc(1)`, `bcplc(1)`, `sectools(7)`, `sectools-upgrade(8)`, `90-sectools-upgrade(8)`, `file-watch-scanner(8)`, `gitea(8)`).

---

## Repository Structure

| Path | Contents |
| :--- | :--- |
| [`docs/developer/`](docs/developer/README.md) | Engineering documentation: build-only key/`agy`/brain sanitization policy, ISO release runbook, and `os-desktop` v1.3.1 Return-to-TUI & PTY guide |
| [`manifests/`](manifests/) | `os-release`, `apk-world`, `apk-repositories`, full `apk-installed.txt` (1,079 packages), `usr-local-symlinks.txt` |
| [`etc/`](etc/) | System hardening configs, AIDE & `rkhunter` configs, `searchsploit_rc`, OpenRC `init.d`/`conf.d`, APK commit hook, `gitconfig`, sanitized Gitea `app.ini.template` |
| [`home/`](home/) | Sanitized terminal configuration only: `.bashrc` (with `os-desktop` autostart) and `.bash_profile` |
| [`projects/`](projects/) | Full source of `alpine-tui-desktop`, `realtime-scanner`, `gitea-tools`, and `sectools-setup` |
| [`usr/local/share/man/`](usr/local/share/man/) | Custom `man-db` manual pages (`man1`, `man5`, `man7`, `man8`) |
| [`binaries/`](binaries/) *(Git LFS)* | Standalone/compiled binaries (`trivy`, `aide`, `rkhunter`, `os-desktop`, `chkrootkit-wrapper`) |
| [`scripts/`](scripts/) | [`restore.sh`](scripts/restore.sh) (reproducible OS setup), [`make-os-iso.sh`](scripts/make-os-iso.sh) (bootable UEFI `aarch64` ISO builder), & [`make-rootfs-snapshot.sh`](scripts/make-rootfs-snapshot.sh) (sanitized rootfs tar builder) |

---

## Privacy & Security Sanitization Guarantee

Before publishing this public repository and the `v2.0-iso` bootable OS release, the OS image was built with a **strict allowlist for user home directories** and verified with automated post-build audits (`gitleaks`, `trufflehog`, and `unsquashfs` path verification):

- **Clean user home directory (allowlist-enforced):** `/home/userland/` contains **only** an empty `Documents/` directory, sanitized `.bashrc` (with `os-desktop` login autostart), and `.bash_profile`. `/root/` is strictly empty. Zero personal projects, documents, caches, tool configs, or dotfiles are included.
- **Excluded SSH keys:** `~/.ssh/`, `/etc/dropbear/*_host_key*`, `/etc/ssh/*_key*`, `/root/.ssh/`
- **Excluded CLI/agent & browser state:** `~/.local/`, `~/.gemini/`, `~/.config/`, `~/.cache/` (no OAuth tokens, browser profiles, or conversation histories)
- **Excluded password hashes, logs & histories:** `/etc/shadow*`, `/etc/gshadow*`, `*_history`, `/var/log/*`, `/var/quarantine/*`, `/var/lib/gitea/{db,data,git}/*`, `/var/cache/apk/*`, `/var/tmp/*`
- **Sanitized configs:** `/etc/gitea/app.ini` has `SECRET_KEY`, `INTERNAL_TOKEN`, `JWT_SECRET`, and `LFS_JWT_SECRET` replaced with placeholders (`REPLACE_ME_*`); custom OS scripts live under `/usr/local/lib/alpine-os/` so all `/usr/local/bin` symlinks and OpenRC services work cleanly with an empty `/home/userland`
- **Excluded virtual & Android host mounts:** `/proc`, `/sys`, `/dev`, `/run`, `/tmp`, `/mnt`, `/sdcard`, `/storage`, `/host-rootfs`, `/system`, `/apex`, `/data`, `/linkerconfig`, `/Intents`, `/support`

---

## How to Restore or Boot

### Option A: Boot or Extract the Full OS ISO (GitHub Release `v3.1-iso`)
Download all release assets from [`v3.1-iso`](../../releases/tag/v3.1-iso), reassemble the `.iso`, and verify SHA-256 checksums:

```sh
# Recombine split parts into the full .iso
cat alpine-os-ss-ranked-v3.1-aarch64.iso.part* > alpine-os-ss-ranked-v3.1-aarch64.iso

# Verify both split parts and reassembled ISO checksums
sha256sum -c SHA256SUMS.txt
```

**Boot as a Live UEFI ARM64 VM (QEMU / UTM / KVM):**
```sh
qemu-system-aarch64 -M virt -cpu cortex-a72 -m 4096 -nographic \
  -bios /usr/share/AAVMF/AAVMF_CODE.fd \
  -cdrom alpine-os-ss-ranked-v2.0-aarch64.iso
```

**Or extract the full rootfs SquashFS (UserLAnd / chroot / proot / container):**
```sh
xorriso -osirrox on -indev alpine-os-ss-ranked-v3.1-aarch64.iso -extract /live/filesystem.squashfs ./filesystem.squashfs
sudo unsquashfs -d /path/to/new-rootfs ./filesystem.squashfs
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

See [COCOMO_REPORT.md](COCOMO_REPORT.md) for the tabular SLOC breakdown, COCOMO 81 / COCOMO II.2000 USD estimates (`3,920` unique code SLOC, `18,046` unique total SLOC), and combined deduplicated portfolio comparison with `alpine-tui-desktop` (`9,364` code SLOC, `24,134` total SLOC).
