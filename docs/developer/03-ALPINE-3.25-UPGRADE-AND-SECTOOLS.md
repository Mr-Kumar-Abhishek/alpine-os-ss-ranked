# Alpine Linux 3.25 Upgrade & `sectools-upgrade` Runbook

Engineering runbook documenting the **Alpine Linux `3.24.4` → `3.25.1` (`aarch64` / `musl`)** system upgrade, UserLAnd/proot non-root execution fixes, Ruby `4.0` / GCC `15` / AIDE toolchain migrations, `rkhunter` writable-DB access, and `man-db` synchronization for `Mr-Kumar-Abhishek/alpine-os-ss-ranked`.

---

## 1. Overview & Upgrade Scope

`/etc/apk/repositories` tracks `latest-stable` (`main` and `community`). Upgrading transitions the host from **Alpine Linux 3.24.4** (`apk-tools 3.0.11-r0`) to **Alpine Linux 3.25.1** (`apk-tools 3.0.12-r0`, `1,063` installed packages, `~3,041.9 MiB`).

### Non-EFI / Proot `grub-efi` Cleanup
In UserLAnd/proot Android-kernel containers:
- `/sys/firmware/efi` does not exist and `/boot/grub` is empty.
- `grub (2.16-r4)` (pulled in by `grub-efi` in `/etc/apk/world`) can carry the `f:s` (broken script) flag in `/lib/apk/db/installed`, causing `apk fix --simulate` and `apk upgrade --simulate` to report `1 error`.
- Because `grub-efi` has no reverse dependencies, removing it cleanly resolves the pre-existing `apk` database error:

```sh
apk del grub-efi
```

> **Note:** On bare-metal or UEFI VM builds (e.g., ISO targets), keep `grub-efi` installed.

---

## 2. Alpine Upgrade Runbook

Run `apk` commands directly as `userland` in proot (do **not** invoke UserLAnd's `nosudo` wrapper non-interactively):

```sh
# 1. Refresh package indexes
apk update

# 2. Pre-upgrade apk-tools (3.0.11-r0 -> 3.0.12-r0)
apk add --upgrade apk-tools

# 3. Perform major-release upgrade (3.24.4 -> 3.25.1)
apk upgrade --available
```

### `.apk-new` Configuration Policy
Major Alpine upgrades create `/etc/*.apk-new` files (for example `/etc/profile.apk-new`, `/etc/group.apk-new`, `/etc/passwd.apk-new`, `/etc/shadow.apk-new`, `/etc/gitea/app.ini.apk-new`). **Never blindly overwrite** hardened `/etc` files with `.apk-new` files; inspect diffs manually and merge only required upstream changes.

---

## 3. UserLAnd / Proot Non-Root Execution (`sectools-upgrade.sh`)

In UserLAnd proot, `userland` (`uid=2000`) owns `/`, `/usr/local/bin`, `/etc/apk`, `/lib/apk/db`, and `/opt/sectools`, while `/usr/local/bin/sudo` is `nosudo` (wrapping `su`, which fails non-interactively).

`projects/sectools-setup/sectools-upgrade.sh` (symlinked at `/usr/local/bin/sectools-upgrade` and `/usr/local/bin/apk-upgrade-all`) handles this in two places:

1. **`run_as_root()` writable-prefix detection:**
   ```bash
   run_as_root() {
     if [ "$(id -u)" -eq 0 ] || [ -w /usr/local/bin ]; then
       if [ "${1:-}" = "chown" ] && [ "$(id -u)" -ne 0 ]; then
         "$@" 2>/dev/null || true
       else
         "$@"
       fi
     else
       sudo "$@"
     fi
   }
   ```
   When `/usr/local/bin` is writable, commands run directly without `sudo`, and non-root `chown` calls are tolerated.

2. **Automatic local man page sync in `upgrade_man()`:**
   `upgrade_man()` syncs `whatweb.1`, `testssl.1`, and `projects/sectools-setup/man/*.{5,7,8}` into `/usr/local/share/man/man{5,7,8}/` before running `mandb -q`.

---

## 4. Alpine 3.25 Toolchain & Dependency Migrations

### AIDE (`0.19.5` → `0.19.6`) Source Build
`sectools-upgrade aide` builds AIDE from upstream source (`./configure --prefix=/usr/local --sysconfdir=/etc/aide --with-zlib --without-audit`). Alpine 3.25 requires the following development headers to be installed:

```sh
apk add pcre2-dev nettle-dev zlib-dev
sectools-upgrade aide
```

### Ruby `3.4.0` → `4.0.10` & GCC 15 (`metasploit` & `ruby` layers)
Alpine 3.25 upgrades Ruby to `4.0.10` and GCC to `15.2.0`:

1. **Metasploit `stringio 3.1.1` native extension:**
   GCC 15 treats `int *` vs `enum rb_io_mode *` in Ruby 4.0's `rb_io_extract_modeenc` header as a hard error (`-Wincompatible-pointer-types`). Configure Bundler locally in `/opt/sectools/metasploit-framework/.bundle/config` (alongside `BUNDLE_BUILD__NOKOGIRI: "--use-system-libraries"`) without modifying `Gemfile.lock`:
   ```sh
   cd /opt/sectools/metasploit-framework
   bundle config set --local build.stringio "--with-cflags=-Wno-incompatible-pointer-types"
   bundle install --jobs=2 --retry=3
   bundle check
   ```

2. **Ruby CLI security gems (`wpscan`, `evil-winrm`, `zsteg`):**
   After a Ruby minor/major upgrade (`3.4.0` → `4.0.0`), gems installed in the old gem directory are not in `/usr/lib/ruby/gems/4.0.0`. Reinstall them under Ruby 4.0:
   ```sh
   gem install --no-document wpscan evil-winrm zsteg
   gem list --local wpscan evil-winrm zsteg
   ```

### Go `1.27.5` (`go` layer)
The `go` layer maintains `22` binaries in `/opt/sectools/go/bin` (symlinked to `/usr/local/bin/`): `12` prebuilt ARM64 GitHub releases and `10` source-installed tools (`CGO_ENABLED=0` for `assetfinder`, `waybackurls`, `httprobe`, `anew`, `qsreplace`, `gf`, `hakrawler`, `kerbrute`, `dalfox`; `CGO_ENABLED=1` for `naabu`). Re-run `sectools-upgrade go` after toolchain upgrades to rebuild all source-installed binaries against Go `1.27.5`.

---

## 5. `rkhunter` Proot Access

In UserLAnd proot, `userland` already owns `/usr/local/bin/rkhunter`, `/etc/rkhunter.conf`, `/var/lib/rkhunter/{db,tmp}`, and `/var/log/rkhunter.log`, but upstream `rkhunter` has a hardcoded `id -u` check that exits unless UID is `0`.

`/usr/local/bin/rkhunter` is patched at the UID check to permit non-root execution whenever `/var/lib/rkhunter/db` is writable:

```sh
if [ -z "${RKHTMPVAR}" ]; then
	echo "Unable to determine if you are root."
	exit 1
elif [ "${RKHTMPVAR}" != "0" -a "${RKHTMPVAR}" != "root" ] && [ ! -w /var/lib/rkhunter/db ]; then
	echo "You must be the root user to run this program."
	exit 1
fi
```

This allows `rkhunter --update`, `rkhunter --propupd`, and `sectools-upgrade rkhunter` to run cleanly without `sudo`.

---

## 6. `man-db` Documentation & Sync Workflow

Custom administration man pages are maintained in `projects/sectools-setup/man/` and synced to `/usr/local/share/man/`:

- `sectools-upgrade(8)` — includes `PROOT / LOCAL CONFIGURATION NOTES`
- `apk-upgrade-all(8)` — documents non-`sudo` proot execution
- `90-sectools-upgrade(8)` — documents proot/non-root hook behavior
- `rkhunter(8)` (`/usr/local/share/man/man8/rkhunter.8`) — includes `LOCAL NOTES` on writable-DB execution

Sync and rebuild the `man-db` index with:

```sh
sectools-upgrade man
```

---

## 7. Verification Checklist

```sh
# 1. Alpine package database health
cat /etc/os-release
apk version -l '<'
apk fix --simulate

# 2. Metasploit bundle integrity
(cd /opt/sectools/metasploit-framework && bundle check)

# 3. Full manual security tools run (all 14 layers)
sectools-upgrade manual
sectools-upgrade status

# 4. man-db index & rendering
whatis sectools-upgrade apk-upgrade-all 90-sectools-upgrade rkhunter
apropos sectools
MANPAGER=cat man sectools-upgrade | grep -A 25 "PROOT / LOCAL CONFIGURATION NOTES"

# 5. Sanitization & post-build TDD suite
python3 tests/test_sanitization.py -v
# After building a snapshot with ./scripts/make-rootfs-snapshot.sh /tmp/alpine-os-snapshot:
BUILD_ARTIFACT=/tmp/alpine-os-snapshot python3 tests/test_sanitization.py -v
```

---

## 8. `v3.1-iso` Incremental Update (Alpine 3.25.1)

Following the initial `3.24.4 → 3.25.1` migration (`v3.0-iso`), the `v3.1-iso` release captures the subsequent Alpine `3.25.1` incremental updates and documentation/browser additions:

- **Core & Kernel Updates:**
  - `apk-tools` `3.0.12-r0` → `3.0.15-r0`
  - `linux-virt` `7.3.9-0-virt` → `7.3.11-0-virt`
  - `xxd` `9.2.1547-r0` → `9.2.1611-r0`
- **Text-Mode Web Browsers & Documentation Packages (`1,079` packages total):**
  - Installed `lynx` (`2.9.3-r0`), `links` (`2.30-r1`), `elinks` (`0.20.0-r1`), `w3m` (`0.5.6-r0`), `w3m-image` (`0.5.6-r0`, providing `/usr/lib/w3m/w3mimgdisplay`), plus their `-doc` subpackages (`lynx-doc`, `links-doc`, `elinks-doc`, `w3m-doc`), `apk-tools-doc` (`3.0.15-r0`), and `vim-doc` (`9.2.1611-r0`).
- **Custom Compiler Man Pages:**
  - Added `cplc(1)` and `bcplc(1)` in `/usr/local/share/man/man1/` (synced to `usr/local/share/man/man1/`).
- **Hook & Database Verification:**
  - Executed `90-sectools-upgrade` post-commit hook and verified `apk version -l '<'` returns empty (zero pending upgrades).
