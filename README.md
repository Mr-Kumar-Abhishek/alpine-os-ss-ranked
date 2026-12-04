# alpine-os-ss-ranked

Complete sanitized copy of a heavily customized **Alpine Linux 3.24.4 (`aarch64` / `musl`)** OS — transforming Alpine's ~8 MB minimal base into a **hardened, TUI-first cybersecurity and polyglot engineering workstation**.

Published in two synchronized forms:
1. A **browsable, reproducible Git repository** (configs, manifests, custom projects, man pages, restoration scripts, and Git LFS binaries).
2. A **full sanitized rootfs snapshot** (`7.15 GiB` uncompressed → `3.08 GiB` `tar.zst`, `189,379` entries) attached to **[GitHub Release `v1.0-snapshot`](../../releases/tag/v1.0-snapshot)**.

---

## Regular Alpine Linux vs. `alpine-os-ss-ranked`

Stock Alpine Linux (`alpine-minirootfs`) ships ~15–20 packages with BusyBox `ash`, no manual pages, no compiler toolchains, no desktop environment, and no security tooling. `alpine-os-ss-ranked` preserves Alpine's `musl`/OpenRC lightness while layering an end-to-end workstation stack:

| Dimension | Regular Alpine Linux (Stock Base) | `alpine-os-ss-ranked` (This OS) |
| :--- | :--- | :--- |
| **Footprint & Scale** | ~8 MB rootfs, ~15–20 APK packages | **7.15 GiB** rootfs (`3.08 GiB` `tar.zst`), **870 APK packages** (`263` explicit in [`manifests/apk-world`](manifests/apk-world)) |
| **User Interface & Shell** | Plain BusyBox `ash` prompt; no desktop or TUI | **Native C11 full-OS TUI desktop** (`os-desktop` built on `libncursesw`/`libpanelw`) auto-launching on Bash login with 8 workspaces & embedded POSIX PTY |
| **Security Posture & Hardening** | Minimal attack surface, but default `umask 022`, core dumps enabled, no FIM/AV/IDS, no module blacklists, no login banners | **`umask 027`**, SHA-512 password policy (`libpwquality`), **core dumps disabled**, unused kernel modules blacklisted, legal banners, **AIDE** SHA-256/512 FIM, **Lynis**, **ClamAV**, **rkhunter**, **chkrootkit**, **Trivy** |
| **Continuous Malware Defense** | None | Always-on **`file-watch-scanner`** OpenRC daemon (`inotifywait`) scanning newly created/incoming files across ClamAV, `rkhunter`, and `chkrootkit` |
| **Security & Pentest Toolkit** | None (0 tools, 0 wordlists) | **4-layer Kali/Parrot CLI toolkit** (`apk` + Go + Python venv + Ruby/Git/Metasploit/ExploitDB/SecLists/PayloadsAllTheThings) with automated `apk` upgrade hook |
| **Development Toolchains** | None | Full native **C/C++**, **Go**, **Rust/Cargo**, **Python 3**, **Ruby**, and **Perl** toolchains + `gdb-multiarch`, `radare2`, `strace`, `ltrace`, `pwntools` |
| **Version Control & Forge** | None | `git`, system-wide **`git-lfs`**, **`gh` CLI (`2.97.0`)**, plus a local loopback-only **Gitea** forge (`127.0.0.1:3000`) with LFS and helper scripts |
| **Offline Documentation** | Omitted by default (no `man` binary or pages) | Full **`man-db`** index, `-doc` packages across installed tools, plus **95+ custom authored/generated man pages** (`sections 1, 5, 7, 8`) browsable inside `os-desktop --man` |
| **Upgrade & Maintenance** | Manual `apk upgrade` only | Unified **`sectools-upgrade` / `apk-upgrade-all`** + automatic **`90-sectools-upgrade`** APK commit hook upgrading Go/Python/Ruby/Git/AV/Nuclei/wordlists alongside `apk` |
| **Reproducibility & Portability** | Ad-hoc manual state | Reproducible Git repo ([`scripts/restore.sh`](scripts/restore.sh) + Git LFS binaries) **and** verified sanitized full-OS rootfs snapshot (`v1.0-snapshot`) |

---

## Detailed Architectural Breakdown

### 1. Native C11 Terminal Desktop Environment (`os-desktop`)
Instead of a heavy X11/Wayland stack or a bare shell prompt, this OS ships a custom-engineered C11 desktop environment ([`projects/alpine-tui-desktop`](projects/alpine-tui-desktop), also published independently at [Mr-Kumar-Abhishek/alpine-tui-desktop](https://github.com/Mr-Kumar-Abhishek/alpine-tui-desktop)):
- **Hardened Binary:** Compiled directly against `ncurses-dev` (`libncursesw` + `libpanelw`) with `Full RELRO`, `Stack Canary`, `NX`, and `PIE` verified via `checksec`/`pwntools`.
- **Eight Integrated Workspaces:**
  1. **`1:Overview`** — Live CPU/memory/disk telemetry, daemon health, and one-key app launcher (`bash`, `tmux`, `htop`, `btop`, `ncdu`, `iptraf-ng`, `iftop`, `nethogs`, `bandwhich`, `mitmproxy`, `msfconsole`, `r2`, `gdb -tui`, `bvi`).
  2. **`2:Files`** — Full two-pane ncurses File Manager with permissions, live previews, CRUD (`n`/`M`/`R`/`d`), clipboard (`c`/`x`/`p`), properties (`i`), floating `[ Choose App ]` `"Open With..."`, shell-here (`t`), and single-file ClamAV/rootkit scanning (`s`).
  3. **`3:SecTools`** — Categorized launcher and documentation viewer for the entire installed security toolkit (`sectools(7)`).
  4. **`4:ManPages`** — Interactive `man-db` browser with section filters (`All`, `Custom/Local`, `1`, `5`, `7`, `8`), keyword search, live rendered preview, and `mandb` rebuild.
  5. **`5:Services`** — Control center for `file-watch-scanner`, `gitea`, `/var/quarantine`, `lynis`, `freshclam`, `rkhunter`, `chkrootkit`, and live logs.
  6. **`6:Packages`** — Unified Alpine `apk` and `sectools-upgrade` manager, repo search, installer, and commit-hook toggle.
  7. **`7:System`** — Live host telemetry (uptime, disk usage, interfaces) and scrollable process viewer.
  8. **`8:Terminal`** — Embedded POSIX PTY terminal emulator with ANSI color rendering, 600-line scrollback (`Ctrl+]`), automatic resize, and File Manager `t` directory handoff.
- **Safe Login Autostart:** Configured via [`home/.bash_profile`](home/.bash_profile), [`home/.bashrc`](home/.bashrc), and [`home/.config/os-desktop.conf`](home/.config/os-desktop.conf) with recursion and lockout safety guards (`OS_DESKTOP_ACTIVE`, `OS_DESKTOP_STARTED`, `SHLVL <= 1`, `TMUX`, `NO_DESKTOP`, `~/.no-desktop`), documented in `os-desktop.conf(5)`.

### 2. Four-Layer Kali & Parrot OS CLI Security Workstation (`/opt/sectools`)
Orchestrated by [`projects/sectools-setup`](projects/sectools-setup) across four layers — native `apk` packages, `/opt/sectools/go/bin`, an isolated `/opt/sectools/venv` Python virtualenv, and Ruby/Git frameworks + wordlists — all symlinked into `/usr/local/bin` ([`manifests/usr-local-symlinks.txt`](manifests/usr-local-symlinks.txt)):
- **Reconnaissance & Network Discovery:** `nmap` (`ncat`, `nping`, `nmap-scripts`), `masscan`, `naabu`, `arp-scan`, `arping`, `fping`, `nbtscan`, `dig`, `whois`, `dnsenum`, `dnsrecon`, `dnsx`, `fierce`, `recon-ng`, `subfinder`, `amass`, `assetfinder`, `mtr`, `traceroute`, `ndisc6`, `snmpwalk`, `ldapsearch`, `smbclient`, `enum4linux-ng`, `sherlock`, `holehe`.
- **Web, API & TLS Auditing:** `nuclei` (+ full `nuclei-templates`), `httpx`, `katana`, `ffuf`, `gobuster`, `dirsearch`, `sqlmap`, `nikto`, `dalfox`, `commix`, `wafw00f`, `whatweb`, `wpscan`, `arjun`, `jwt_tool`, `hakrawler`, `gau`, `waybackurls`, `httprobe`, `uro`, `qsreplace`, `anew`, `gf`, `interactsh-client`, `sslscan`, `sslyze`, `testssl.sh`, `cadaver`, `httpie`, `xh`, `websocat`.
- **Exploitation, Post-Exploitation & Active Directory:** **Metasploit Framework** (`msfconsole`, `msfvenom`, `msfdb`, `msfrpc`, `msfrpcd`), **ExploitDB** (`searchsploit` + [`home/.searchsploit_rc`](home/.searchsploit_rc)), full **Impacket** suite (`secretsdump.py`, `psexec.py`, `wmiexec.py`, `smbexec.py`, `ntlmrelayx.py`, `GetNPUsers.py`, `GetUserSPNs.py`, `ticketer.py`), `responder`, `evil-winrm`, `kerbrute`, `certipy`, `coercer`, `bloodhound-python`, `ldapdomaindump`, and `PEASS-ng`.
- **Password & Hash Auditing:** `hydra`, `john`, `hashid`, `name-that-hash` (`nth`), plus `/usr/share/wordlists/seclists` (**SecLists**) and `/usr/share/wordlists/payloadsallthethings` (**PayloadsAllTheThings**).
- **Traffic Analysis, Proxying & Tunneling:** `tcpdump`, `tshark`, `ngrep`, `tcpflow`, `tcpreplay`, `scapy`, `mitmproxy`, `proxychains4`, `tor`, `torsocks`, `openvpn`, `wireguard-tools`, `chisel`, `iodine`, `stunnel`, `socat`, `netcat-openbsd`, `autossh`, `iftop`, `nethogs`, `iptraf-ng`, `bandwhich`.
- **Reverse Engineering, Binary Exploitation & Forensics:** `radare2` (`r2`), `gdb`, `gdb-multiarch`, `pwntools` (`pwn`/`checksec`), `ROPgadget`, `capstone`, `unicorn`, `yara`, `sleuthkit`, `testdisk`, `Volatility 3` (`vol`/`volshell`), `strace`, `ltrace`, `exiftool`, `zsteg`, `patchelf`, `upx`, `bvi`, `xxd`, `nasm`, `yasm`.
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
- **Full Native Toolchains:** C/C++ (`build-base`, `cmake`, `autoconf`, `automake`, `bison`, `flex`, `nasm`, `yasm`), **Go**, **Rust/Cargo**, **Python 3**, **Ruby**, **Perl**, modern CLI utilities (`jq`, `ripgrep`, `fd`, `age`, `sops`, `tmux`), plus optional headless X11/VNC (`xvfb`, `x11vnc`, `twm`, `xterm`, `mesa-gl`, `pulseaudio`).

### 5. Complete Offline Documentation (`man-db`)
- Full `man-db` database plus `-doc` packages across installed tools and **95+ custom man pages** in [`usr/local/share/man`](usr/local/share/man) (`man1`, `man5`, `man7`, `man8`) generated via [`projects/sectools-setup/generate-manpages.py`](projects/sectools-setup/generate-manpages.py) and authored for all custom OS services and desktop tools (`os-desktop(1)`, `os-desktop.conf(5)`, `sectools(7)`, `sectools-upgrade(8)`, `90-sectools-upgrade(8)`, `file-watch-scanner(8)`, `gitea(8)`).

---

## Repository Structure

| Path | Contents |
| :--- | :--- |
| [`manifests/`](manifests/) | `os-release`, `apk-world`, `apk-repositories`, full `apk-installed.txt` (870 packages), `usr-local-symlinks.txt` |
| [`etc/`](etc/) | System hardening configs, AIDE & `rkhunter` configs, OpenRC `init.d`/`conf.d`, APK commit hook, `gitconfig`, sanitized Gitea `app.ini.template` |
| [`home/`](home/) | Sanitized `.bashrc`, `.bash_profile`, `.config/os-desktop.conf`, `.searchsploit_rc` |
| [`projects/`](projects/) | Full source of `alpine-tui-desktop`, `realtime-scanner`, `gitea-tools`, and `sectools-setup` |
| [`usr/local/share/man/`](usr/local/share/man/) | Custom `man-db` manual pages (`man1`, `man5`, `man7`, `man8`) |
| [`binaries/`](binaries/) *(Git LFS)* | Standalone/compiled binaries (`trivy`, `aide`, `rkhunter`, `os-desktop`, `chkrootkit-wrapper`) |
| [`scripts/`](scripts/) | [`restore.sh`](scripts/restore.sh) (reproducible OS setup) & [`make-rootfs-snapshot.sh`](scripts/make-rootfs-snapshot.sh) (sanitized rootfs builder) |

---

## Privacy & Security Sanitization Guarantee

Before creating this public repository and the `v1.0-snapshot` rootfs release, the OS was audited and **all personal data, private keys, credentials, and Antigravity (`agy`) files were excluded or sanitized**:

- **Excluded SSH keys:** `~/.ssh/` (`id_ed25519`, `id_ed25519.pub`, `authorized_keys`, `known_hosts`), `/etc/dropbear/*_host_key*`, `/etc/ssh/*_key*`, `/root/.ssh/`
- **Excluded `agy` & conversation history:** `~/.local/bin/agy*`, `~/.gemini/`, `~/.config/antigravity/`, `~/.cache/antigravity/`, and the `ANTIGRAVITY_CONVERSATION_ID` guard in `.bashrc`
- **Excluded tokens & auth state:** `~/.config/gh/` (GitHub OAuth token), `~/.local/state/gh/`, `~/.config/subfinder/uuid.txt`
- **Excluded password hashes, logs & histories:** `/etc/shadow*`, `/etc/gshadow*`, `~/.bash_history`, `/root/.bash_history`, `~/.msf4/logs/`, `/var/log/*`, `/var/lib/gitea/db/*`, `/var/lib/gitea/data/*`, user caches
- **Sanitized configs:** `/etc/gitea/app.ini` has `SECRET_KEY`, `INTERNAL_TOKEN`, `JWT_SECRET`, and `LFS_JWT_SECRET` replaced with placeholders (`REPLACE_ME_*`)
- **Excluded virtual & Android host mounts:** `/proc`, `/sys`, `/dev`, `/run`, `/tmp`, `/mnt`, `/sdcard`, `/storage`, `/host-rootfs`, `/system`, `/apex`, `/data`, `/linkerconfig`, `/Intents`, `/support`

---

## How to Restore

### Option A: Extract the Full RootFS Snapshot (GitHub Release)
Download all release assets from [`v1.0-snapshot`](../../releases/tag/v1.0-snapshot), verify checksums, and extract into a clean rootfs directory:

```sh
# Verify checksums
sha256sum -c SHA256SUMS.txt

# Recombine split parts and extract
cat alpine-os-ss-ranked-rootfs.tar.zst.part* | zstd -d | sudo tar --numeric-owner -xpf - -C /path/to/new-rootfs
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

See [COCOMO_REPORT.md](COCOMO_REPORT.md) for the full tabular SLOC breakdown, COCOMO 81 / COCOMO II estimates, Pro LLM tooling cost (`30,000 INR`), 2-laptop hardware depreciation (`30,000 + 50,000 INR`), and combined deduplicated portfolio comparison with `alpine-tui-desktop`.
