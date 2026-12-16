# Developer Documentation — `alpine-os-ss-ranked`

Engineering governance, build-only sanitization rules, and desktop TUI integration guides for **Alpine Linux 3.24.4 (`aarch64` / `musl`)** (`Mr-Kumar-Abhishek/alpine-os-ss-ranked`).

## Document Index

| # | Document | Scope |
|---|---|---|
| 01 | [01-BUILD-AND-SANITIZATION.md](./01-BUILD-AND-SANITIZATION.md) | **Build-only** key, `agy`, and conversation brain sanitization policy (live host OS untouched), ISO/rootfs build runbook, SquashFS audit gate, and GitHub Release publishing |
| 02 | [02-TUI-RETURN-FROM-BASH.md](./02-TUI-RETURN-FROM-BASH.md) | `os-desktop` v1.3.0 Return-to-TUI-from-Bash architecture (`Ctrl+B`, `SIGUSR1`, PTY `exit`, `--resume`, `tui`), PTY color schemes & media rendering, shell integration, repo sync, and Python PTY TDD |
| — | [COCOMO_REPORT.md](../../COCOMO_REPORT.md) | SLOC breakdown and COCOMO 81 / COCOMO II engineering effort, schedule, and cost report |
