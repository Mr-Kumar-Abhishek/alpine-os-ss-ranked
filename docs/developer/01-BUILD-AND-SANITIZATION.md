# Build-Only Sanitization & ISO Release Runbook

> **Applies to:** [scripts/make-os-iso.sh](../../scripts/make-os-iso.sh) and [scripts/make-rootfs-snapshot.sh](../../scripts/make-rootfs-snapshot.sh)  
> **Latest Release:** [`v2.2-iso`](../../../../releases/tag/v2.2-iso)

---

## 1. Golden Rule: Build-Only Sanitization (Never Mutate the Live Host OS)

All credential, key, `agy`, and conversation-brain exclusions **must occur strictly inside the build packaging stream (`is_excluded()`) and post-build archive audits**.

- **NEVER** delete, overwrite, or strip SSH/GPG/host keys, `gh` auth tokens, `agy` binaries, or `.gemini/antigravity-cli/brain` on the live running host OS.
- Sanitization is enforced at image-generation time when streaming the rootfs into SquashFS (`make-os-iso.sh`) or `.tar.zst` (`make-rootfs-snapshot.sh`).

---

## 2. Mandatory Excluded Artifacts (In Builds Only)

`is_excluded(relpath)` and the post-build audit gates enforce zero leakage of:

### 2.1 Keys, Passwords & Credentials
- `etc/ssh/*_key*` and `etc/dropbear/*_host_key*`
- `/.ssh`, `/.gnupg`, `id_rsa*`, `id_ed25519*`, `id_ecdsa*`, `authorized_keys`, `known_hosts`
- `etc/shadow`, `etc/shadow-`, `etc/gshadow`, `etc/gshadow-`, and any `etc/**/*.apk-new` (e.g., `etc/shadow.apk-new`, `etc/gitea/app.ini.apk-new`)
- `gh/hosts.yml`, `.git-credentials`, `.netrc`, `.bash_history`
- `etc/gitea/app.ini` secrets (`SECRET_KEY`, `INTERNAL_TOKEN`, `JWT_SECRET`, `LFS_JWT_SECRET` redacted in-memory to `REPLACE_ME_*`)

### 2.2 `agy` & Conversation Brain
- `/.gemini` / `.gemini`
- `antigravity-cli`, `antigravity/brain`, `.system_generated/logs`
- `transcript.jsonl`, `transcript_full.jsonl`
- Any binary with basename `agy`, `agy-*`, or `agy.*`
- `home/.bashrc` tracked in this repo must remain 100% free of `ANTIGRAVITY` or `agy` references

### 2.3 Strict Clean-Home & Root Allowlist
- `/home/userland` in the built image contains **only**:
  1. `home/userland/Documents` (empty directory)
  2. `home/userland/.bashrc` (sanitized copy from [home/.bashrc](../../home/.bashrc))
  3. `home/userland/.bash_profile` (from [home/.bash_profile](../../home/.bash_profile))
- `/root` in the built image is strictly empty (`['root']`).

---

## 3. Build, Audit & Release Runbook

### 3.1 Build & Audit Sanitized UEFI ARM64 ISO
```bash
./scripts/make-os-iso.sh /tmp/alpine-os-iso v2.2
```
Step `[2/5]` runs `unsquashfs` and fails the build if:
- `/home` or `/root` deviate from the exact clean-home allowlist,
- any forbidden key, credential, `agy`, `.gemini`, or conversation brain path is present (`Forbidden paths: 0` required), or
- `usr/local/bin/os-desktop` or `usr/local/bin/tui` is missing.

Images exceeding GitHub's 2 GiB single-asset limit (`> 1.85 GiB`) are automatically split into `1800M` parts with `SHA256SUMS.txt`.

### 3.2 Build & Audit RootFS Snapshot (`.tar.zst`)
```bash
./scripts/make-rootfs-snapshot.sh /tmp/alpine-os-snapshot
```
Runs an equivalent `zstd -dc ... | tar -tf -` post-build audit verifying `Forbidden paths: 0`.

### 3.3 Publish to GitHub Releases
```bash
gh release create v2.2-iso /tmp/alpine-os-iso/alpine-os-ss-ranked-v2.2-aarch64.iso.part* /tmp/alpine-os-iso/SHA256SUMS.txt \
  --repo Mr-Kumar-Abhishek/alpine-os-ss-ranked \
  --title "Alpine Linux 3.24.4 Sanitized Bootable OS ISO (v2.2-iso)"
```
If a large chunk upload hits a transient `HTTP 408` timeout, resume on the draft release without rebuilding:
```bash
gh release upload v2.2-iso /tmp/alpine-os-iso/SHA256SUMS.txt /tmp/alpine-os-iso/*.part* \
  --repo Mr-Kumar-Abhishek/alpine-os-ss-ranked --clobber
gh release edit v2.2-iso --repo Mr-Kumar-Abhishek/alpine-os-ss-ranked --draft=false --latest
```
After `gh release view v2.2-iso` confirms all assets are published, clean up temporary artifacts:
```bash
rm -rf /tmp/alpine-os-iso
```

### 3.4 Post-Build Sanitization TDD Suite (`tests/test_sanitization.py`)
Verify repository rules, developer documentation, and built image archives (`.tar.zst`, split `.tar.zst.part*`, or `.squashfs`) with `tests/test_sanitization.py`:

```bash
# Run rule, git-tree, shell-dotfile, and docs checks
python3 tests/test_sanitization.py -v

# Run full post-build audit against a built snapshot or ISO SquashFS
BUILD_ARTIFACT=/tmp/alpine-os-snapshot python3 tests/test_sanitization.py -v
```

This asserts:
- Zero `agy` / `agy-*` / `agy.*` binaries or `.gemini` / `antigravity-cli` / `transcript*.jsonl` paths in the built image
- Zero SSH / Dropbear private keys, `authorized_keys`, `known_hosts`, `etc/shadow*`, or `etc/**/*.apk-new` files
- Exact `/home/userland` (`Documents`, `.bashrc`, `.bash_profile`) and empty `/root` allowlists
- Required TUI and security binaries (`os-desktop`, `tui`, `sectools-upgrade`, `rkhunter`) present
