#!/bin/sh
# Create a sanitized, full-OS rootfs tar.zst archive (chunked into <= 1800 MiB
# parts if needed for GitHub Release asset limits).
#
# Uses Python 3 tarfile (PAX format) streamed into zstd so it works reliably on
# BusyBox Alpine without requiring GNU tar, preserves symlinks/hardlinks/modes,
# enforces strict path exclusions, and injects sanitized overlays in-memory.
set -eu

OUT_DIR="${1:-/tmp/alpine-os-snapshot}"
ARCHIVE_BASE="alpine-os-ss-ranked-rootfs.tar.zst"
CHUNK_SIZE="1800M"

mkdir -p "$OUT_DIR"

python3 - "$OUT_DIR/$ARCHIVE_BASE" <<'PYEOF'
import io
import os
import re
import stat
import subprocess
import sys
import tarfile

out_path = sys.argv[1]

# Only archive real Alpine Linux OS directories (never Android/virtual mounts)
TOP_DIRS = ["bin", "etc", "home", "lib", "media", "opt", "root", "sbin", "srv", "usr", "var"]
EMPTY_STUB_DIRS = [
    ("dev", 0o755),
    ("mnt", 0o755),
    ("proc", 0o555),
    ("run", 0o755),
    ("sys", 0o555),
    ("tmp", 0o1777),
    ("var/log", 0o755),
    ("var/tmp", 0o1777),
    ("var/cache/apk", 0o755),
    ("var/lib/gitea/db", 0o750),
    ("var/lib/gitea/data", 0o750),
]

# Exact relative paths (no leading slash) excluded completely (including descendants)
EXCLUDED_PREFIXES = (
    "etc/shadow",
    "etc/shadow-",
    "etc/gshadow",
    "etc/gshadow-",
    "etc/gitea/app.ini",
    "var/lib/gitea/db/",
    "var/lib/gitea/data/",
    "var/log/",
    "var/cache/apk/",
    "var/tmp/",
    "home/userland/.ssh",
    "home/userland/.gemini",
    "home/userland/.local/bin/agy",
    "home/userland/.local/state/gh",
    "home/userland/.config/antigravity",
    "home/userland/.config/gh",
    "home/userland/.config/subfinder/uuid.txt",
    "home/userland/.cache/",
    "home/userland/.bash_history",
    "home/userland/.bashrc",
    "home/userland/.msf4/logs/",
    "home/userland/.msf4/history",
    "home/userland/scopedStorage",
    "home/userland/sdcard",
    "home/userland/projects/alpine-os-ss-ranked",
    "root/.ssh",
    "root/.bash_history",
    "root/.cache/",
)

# Forbidden basename patterns anywhere under /etc/dropbear, /etc/ssh, /home, /root
def is_excluded(relpath: str) -> bool:
    for pref in EXCLUDED_PREFIXES:
        if pref.endswith("/"):
            if relpath.startswith(pref):
                return True
        else:
            if relpath == pref or relpath.startswith(pref + "/"):
                return True

    base = os.path.basename(relpath)
    if relpath.startswith("home/userland/.local/bin/") and base.startswith("agy"):
        return True
    if relpath.startswith("etc/dropbear/") and "_host_key" in base:
        return True
    if relpath.startswith("etc/ssh/") and "_key" in base:
        return True
    if (relpath.startswith("home/") or relpath.startswith("root/")) and (
        base in ("authorized_keys", "known_hosts")
        or base.startswith("id_rsa")
        or base.startswith("id_ed25519")
        or base.startswith("id_ecdsa")
        or base.startswith("id_dsa")
        or base.endswith("_history")
    ):
        return True
    return False


# Prepare sanitized in-memory overrides
with open("/etc/gitea/app.ini", "r", encoding="utf-8") as f:
    gitea_ini = f.read()
for key in ("SECRET_KEY", "INTERNAL_TOKEN", "JWT_SECRET", "LFS_JWT_SECRET"):
    gitea_ini = re.sub(
        rf"^{key} = .*$",
        f"{key} = REPLACE_ME_{key}",
        gitea_ini,
        flags=re.MULTILINE,
    )

with open("/home/userland/.bashrc", "r", encoding="utf-8") as f:
    bashrc = "".join(
        line for line in f if "ANTIGRAVITY_CONVERSATION_ID" not in line
    )

zstd = subprocess.Popen(
    ["zstd", "-T4", "-3", "-f", "-o", out_path],
    stdin=subprocess.PIPE,
)

inodes = {}
file_count = 0
skipped_count = 0
error_count = 0

try:
    with tarfile.open(fileobj=zstd.stdin, mode="w|", format=tarfile.PAX_FORMAT) as tf:
        def add_bytes(arcname: str, data: bytes, mode: int, uid: int = 0, gid: int = 0):
            ti = tarfile.TarInfo(name=arcname)
            ti.size = len(data)
            ti.mode = mode
            ti.uid = uid
            ti.gid = gid
            ti.uname = ""
            ti.gname = ""
            tf.addfile(ti, io.BytesIO(data))

        # Add empty mountpoint stub directories
        for d, mode in EMPTY_STUB_DIRS:
            ti = tarfile.TarInfo(name=d)
            ti.type = tarfile.DIRTYPE
            ti.mode = mode
            ti.uid = 0
            ti.gid = 0
            ti.uname = ""
            ti.gname = ""
            tf.addfile(ti)

        def walk_and_add(full_path: str, rel_path: str):
            global file_count, skipped_count, error_count
            if is_excluded(rel_path):
                skipped_count += 1
                return
            try:
                st = os.lstat(full_path)
            except OSError:
                error_count += 1
                return

            mode = st.st_mode
            if stat.S_ISSOCK(mode) or stat.S_ISFIFO(mode) or stat.S_ISBLK(mode) or stat.S_ISCHR(mode):
                skipped_count += 1
                return

            ti = tarfile.TarInfo(name=rel_path)
            ti.mode = stat.S_IMODE(mode)
            ti.uid = st.st_uid
            ti.gid = st.st_gid
            ti.uname = ""
            ti.gname = ""
            ti.mtime = int(st.st_mtime)

            if stat.S_ISLNK(mode):
                ti.type = tarfile.SYMTYPE
                ti.linkname = os.readlink(full_path)
                tf.addfile(ti)
                file_count += 1
                return

            if stat.S_ISDIR(mode):
                ti.type = tarfile.DIRTYPE
                tf.addfile(ti)
                file_count += 1
                try:
                    entries = sorted(os.listdir(full_path))
                except OSError:
                    error_count += 1
                    return
                for name in entries:
                    walk_and_add(
                        os.path.join(full_path, name),
                        f"{rel_path}/{name}",
                    )
                return

            if stat.S_ISREG(mode):
                key = (st.st_dev, st.st_ino)
                if st.st_nlink > 1 and key in inodes:
                    ti.type = tarfile.LNKTYPE
                    ti.linkname = inodes[key]
                    ti.size = 0
                    tf.addfile(ti)
                    file_count += 1
                    return
                if st.st_nlink > 1:
                    inodes[key] = rel_path
                ti.type = tarfile.REGTYPE
                ti.size = st.st_size
                try:
                    with open(full_path, "rb") as fp:
                        tf.addfile(ti, fp)
                    file_count += 1
                except OSError:
                    error_count += 1
                return

        for top in TOP_DIRS:
            full = "/" + top
            if os.path.exists(full):
                walk_and_add(full, top)

        # Inject sanitized overrides
        add_bytes("etc/gitea/app.ini", gitea_ini.encode("utf-8"), 0o600, 0, 0)
        add_bytes("home/userland/.bashrc", bashrc.encode("utf-8"), 0o644, 2000, 2000)
finally:
    zstd.stdin.close()
    rc = zstd.wait()
    if rc != 0:
        sys.exit(rc)

print(f"Archived {file_count} entries (excluded/skipped: {skipped_count}, unreadable: {error_count})")
PYEOF

SIZE_BYTES="$(wc -c < "$OUT_DIR/$ARCHIVE_BASE")"
echo "==> Archive created: $OUT_DIR/$ARCHIVE_BASE ($SIZE_BYTES bytes)"

# GitHub Releases allows max 2 GiB per file; split into 1800 MiB chunks if > 1.85 GiB
MAX_SINGLE=1986422374
if [ "$SIZE_BYTES" -gt "$MAX_SINGLE" ]; then
    echo "==> Splitting archive into $CHUNK_SIZE parts for GitHub Release compatibility..."
    rm -f "$OUT_DIR/${ARCHIVE_BASE}.part"*
    split -b "$CHUNK_SIZE" -d -a 2 "$OUT_DIR/$ARCHIVE_BASE" "$OUT_DIR/${ARCHIVE_BASE}.part"
    rm -f "$OUT_DIR/$ARCHIVE_BASE"
    (cd "$OUT_DIR" && sha256sum "${ARCHIVE_BASE}.part"* > SHA256SUMS.txt)
else
    (cd "$OUT_DIR" && sha256sum "$ARCHIVE_BASE" > SHA256SUMS.txt)
fi

ls -lh "$OUT_DIR"
