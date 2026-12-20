# Developer Documentation — `alpine-os-ss-ranked`

Engineering governance, build-only sanitization rules, Alpine 3.25 upgrade runbooks, and desktop TUI integration guides for **Alpine Linux 3.25.1 (`aarch64` / `musl`)** (`Mr-Kumar-Abhishek/alpine-os-ss-ranked`).

## Document Index

| # | Document | Scope |
|---|---|---|
| 01 | [01-BUILD-AND-SANITIZATION.md](./01-BUILD-AND-SANITIZATION.md) | **Build-only** key, `agy`, and conversation brain sanitization policy (live host OS untouched), ISO/rootfs build runbook, SquashFS audit gate, and GitHub Release publishing |
| 02 | [02-TUI-RETURN-FROM-BASH.md](./02-TUI-RETURN-FROM-BASH.md) | `os-desktop` v1.3.1 Return-to-TUI-from-Bash architecture (`Ctrl+B`, `SIGUSR1`, PTY `exit`, `--resume`, `tui`), PTY color schemes & media rendering, shell integration, repo sync, and Python PTY TDD |
| 03 | [03-ALPINE-3.25-UPGRADE-AND-SECTOOLS.md](./03-ALPINE-3.25-UPGRADE-AND-SECTOOLS.md) | Alpine `3.24.4 → 3.25.1` upgrade runbook, proot non-root `sectools-upgrade` & `rkhunter` fixes, AIDE/Ruby 4.0/Metasploit/Go migrations, and `man-db` sync workflow |
| — | [COCOMO_REPORT.md](../../COCOMO_REPORT.md) | SLOC breakdown and COCOMO 81 / COCOMO II engineering effort, schedule, and cost report |
