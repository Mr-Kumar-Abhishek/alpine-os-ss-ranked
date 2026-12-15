# Return to TUI from Bash (`os-desktop` v1.1.0)

> **Source:** [projects/alpine-tui-desktop](../../projects/alpine-tui-desktop) (upstream: `Mr-Kumar-Abhishek/alpine-tui-desktop`)  
> **Tracked Binary:** `binaries/os-desktop` (Git LFS)  
> **Sanitized Shell Config:** [home/.bashrc](../../home/.bashrc)

---

## 1. Return-to-TUI Mechanisms

`os-desktop` v1.1.0 supports seamless **Return to TUI from Bash** across all three shell contexts without spawning nested TUI instances:

| Context | How User Leaves TUI | How User Returns to TUI | Mechanism |
|---|---|---|---|
| **Suspended Bash** | `Ctrl+B` or Command Palette `:bash` | Type `tui` or `exit` | `ui_drop_to_bash()` sets `OS_DESKTOP_SUSPENDED=1`; `tui()` in `.bashrc` runs `exit 0` and ncurses resumes on the active tab |
| **Tab 8 Embedded PTY** | Switch to `8:Terminal` | Type `tui` | `os-desktop` exports `OS_DESKTOP_PID` and tracks `last_non_term_tab`; `tui` sends `kill -USR1 "$OS_DESKTOP_PID"` (`SIGUSR1`) to switch back to the previous workspace |
| **Top-Level Login Bash** | Quit (`q`, `Ctrl+Q`, `F10`) | Type `tui`, `back-tui`, `Alt+T`, or `os-desktop --resume` | Clean exit writes active tab (`1–8`) to `/tmp/os-desktop-<uid>.last-tab`; `--resume` restores it |

### Key Implementation Files
- [src/desktop.h](../../projects/alpine-tui-desktop/src/desktop.h) — `APP_VERSION "1.1.0"`, `last_non_term_tab`, `ui_drop_to_bash()`
- [src/ui.c](../../projects/alpine-tui-desktop/src/ui.c) — `ui_drop_to_bash()` and updated help overlay
- [src/main.c](../../projects/alpine-tui-desktop/src/main.c) — `SIGUSR1` handler, `OS_DESKTOP_PID`, `--resume`, `/tmp/os-desktop-<uid>.last-tab`, `Ctrl+B` / `:bash`
- [scripts/tui](../../projects/alpine-tui-desktop/scripts/tui) — standalone `/usr/local/bin/tui` fallback command installed by [Makefile](../../projects/alpine-tui-desktop/Makefile)
- [home/.bashrc](../../home/.bashrc) — sanitized `tui()` function, `back-tui` alias, and `Alt+T` (`bind -x '"\et": "tui"'`) readline binding

---

## 2. Build, Test (PTY TDD) & Sync Workflow

### 2.1 Build, Install & Run Automated PTY Tests
```bash
cd /home/userland/projects/alpine-tui-desktop
make clean && make && make install
python3 -m unittest tests/test_tui_return.py -v
```
[tests/test_tui_return.py](../../projects/alpine-tui-desktop/tests/test_tui_return.py) spawns `os-desktop` in a real POSIX PTY (`pty.openpty()`) and verifies:
1. `--version` (`1.1.0`) and `--help` (`--resume`, `Ctrl+B`)
2. `Ctrl+B` suspend → `tui` resume → `Ctrl+Q` clean exit + `.last-tab` persistence
3. `os-desktop --term` → `/usr/local/bin/tui` inside Tab 8 PTY → `SIGUSR1` return (`Returned to TUI from bash`)
4. `os-desktop --resume` restoring the saved tab

### 2.2 Sync into `alpine-os-ss-ranked`
After building and testing in `alpine-tui-desktop`, sync the compiled binary and source snapshot (excluding `.git`, `*.o`, `__pycache__`) before running `make-os-iso.sh`:
```bash
cp /home/userland/projects/alpine-tui-desktop/os-desktop /home/userland/projects/alpine-os-ss-ranked/binaries/os-desktop
rm -rf /home/userland/projects/alpine-os-ss-ranked/projects/alpine-tui-desktop
mkdir -p /home/userland/projects/alpine-os-ss-ranked/projects/alpine-tui-desktop
(cd /home/userland/projects/alpine-tui-desktop && tar --exclude='.git' --exclude='*.o' --exclude='__pycache__' -cf - Makefile README.md man scripts src tests) | \
  (cd /home/userland/projects/alpine-os-ss-ranked/projects/alpine-tui-desktop && tar -xf -)
```
