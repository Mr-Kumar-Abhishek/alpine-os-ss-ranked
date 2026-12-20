#!/bin/sh
# Create a sanitized, full-OS rootfs tar.zst archive (chunked into <= 1800 MiB
# parts if needed for GitHub Release asset limits).
#
# Enforces a strict clean-home allowlist:
#   - /home/userland contains ONLY an empty Documents/ directory, sanitized
#     .bashrc, and .bash_profile (no projects, caches, keys, or tool configs).
#   - /root is strictly empty.
#   - Custom OS helper scripts (realtime-scanner, gitea-tools, sectools-setup)
#     are placed in /usr/local/lib/alpine-os so all /usr/local/bin symlinks
#     and OpenRC services work cleanly with an empty home directory.
set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_DIR="$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)"
OUT_DIR="${1:-/tmp/alpine-os-snapshot}"
ARCHIVE_BASE="alpine-os-ss-ranked-rootfs.tar.zst"
CHUNK_SIZE="1800M"

mkdir -p "$OUT_DIR"

python3 - "$OUT_DIR/$ARCHIVE_BASE" "$REPO_DIR" <<'PYEOF'
import io
import os
import re
import stat
import subprocess
import sys
import tarfile

out_path = sys.argv[1]
repo_dir = sys.argv[2]

# Only archive real Alpine Linux OS directories (never /home, /root, or Android/virtual mounts)
TOP_DIRS = ["bin", "boot", "etc", "lib", "media", "opt", "sbin", "srv", "usr", "var"]

EMPTY_STUB_DIRS = [
    ("dev", 0o755, 0, 0),
    ("mnt", 0o755, 0, 0),
    ("proc", 0o555, 0, 0),
    ("run", 0o755, 0, 0),
    ("sys", 0o555, 0, 0),
    ("tmp", 0o1777, 0, 0),
    ("root", 0o700, 0, 0),
    ("home", 0o755, 0, 0),
    ("home/userland", 0o750, 2000, 2000),
    ("home/userland/Documents", 0o750, 2000, 2000),
    ("var/log", 0o755, 0, 0),
    ("var/tmp", 0o1777, 0, 0),
    ("var/cache/apk", 0o755, 0, 0),
    ("var/quarantine", 0o700, 0, 0),
    ("var/lib/gitea/db", 0o750, 0, 0),
    ("var/lib/gitea/data", 0o750, 0, 0),
    ("var/lib/gitea/git", 0o750, 0, 0),
]

EXCLUDED_PREFIXES = (
    "etc/shadow",
    "etc/shadow-",
    "etc/gshadow",
    "etc/gshadow-",
    "etc/gitea/app.ini",
    "etc/conf.d/file-watch-scanner",
    "etc/init.d/file-watch-scanner",
    "etc/searchsploit_rc",
    "var/lib/gitea/db",
    "var/lib/gitea/data",
    "var/lib/gitea/git",
    "var/log",
    "var/cache/apk",
    "var/tmp",
    "var/quarantine",
    "usr/local/lib/alpine-os",
    "usr/local/bin/file-watch-scanner",
    "usr/local/bin/gitea-new-project",
    "usr/local/bin/sectools-upgrade",
    "usr/local/bin/apk-upgrade-all",
)


def is_excluded(relpath: str) -> bool:
    for pref in EXCLUDED_PREFIXES:
        if pref.endswith("/"):
            if relpath.startswith(pref):
                return True
        else:
            if relpath == pref or relpath.startswith(pref + "/"):
                return True

    base = os.path.basename(relpath)
    low = relpath.lower()
    if relpath.startswith("etc/dropbear/") and "_host_key" in base:
        return True
    if relpath.startswith("etc/ssh/") and "_key" in base:
        return True
    if (
        "/.ssh" in relpath
        or "/.gnupg" in relpath
        or "/.gemini" in relpath
        or relpath.startswith((".gemini", ".ssh", ".gnupg"))
        or "antigravity-cli" in low
        or "antigravity/brain" in low
        or ".system_generated/logs" in low
        or (relpath.startswith("etc/") and base.endswith(".apk-new"))
        or base.startswith(("agy-", "agy."))
        or base in ("agy", "transcript.jsonl", "transcript_full.jsonl", "authorized_keys", "known_hosts", ".git-credentials", ".netrc")
        or base.startswith(("id_rsa", "id_ed25519", "id_ecdsa"))
        or "gh/hosts.yml" in relpath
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

with open(os.path.join(repo_dir, "home/.bashrc"), "r", encoding="utf-8") as f:
    bashrc = f.read()
with open(os.path.join(repo_dir, "home/.bash_profile"), "r", encoding="utf-8") as f:
    bash_profile = f.read()
with open(os.path.join(repo_dir, "etc/conf.d/file-watch-scanner"), "r", encoding="utf-8") as f:
    fws_confd = f.read()
with open(os.path.join(repo_dir, "etc/init.d/file-watch-scanner"), "r", encoding="utf-8") as f:
    fws_initd = f.read()
with open(os.path.join(repo_dir, "etc/searchsploit_rc"), "r", encoding="utf-8") as f:
    searchsploit_rc = f.read()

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
        def add_dir(arcname: str, mode: int, uid: int = 0, gid: int = 0):
            ti = tarfile.TarInfo(name=arcname)
            ti.type = tarfile.DIRTYPE
            ti.mode = mode
            ti.uid = uid
            ti.gid = gid
            ti.uname = ""
            ti.gname = ""
            tf.addfile(ti)

        def add_bytes(arcname: str, data: bytes, mode: int, uid: int = 0, gid: int = 0):
            ti = tarfile.TarInfo(name=arcname)
            ti.size = len(data)
            ti.mode = mode
            ti.uid = uid
            ti.gid = gid
            ti.uname = ""
            ti.gname = ""
            tf.addfile(ti, io.BytesIO(data))

        def add_symlink(arcname: str, target: str):
            ti = tarfile.TarInfo(name=arcname)
            ti.type = tarfile.SYMTYPE
            ti.linkname = target
            ti.mode = 0o777
            ti.uid = 0
            ti.gid = 0
            ti.uname = ""
            ti.gname = ""
            tf.addfile(ti)

        def add_tree(src_root: str, dst_rel: str):
            global file_count
            for dirpath, dirnames, filenames in os.walk(src_root):
                dirnames[:] = sorted(d for d in dirnames if d not in (".git", "__pycache__"))
                rel = os.path.relpath(dirpath, src_root)
                arc_dir = dst_rel if rel == "." else f"{dst_rel}/{rel}"
                add_dir(arc_dir, 0o755, 0, 0)
                file_count += 1
                for fname in sorted(filenames):
                    if fname.endswith((".o", ".pyc")):
                        continue
                    full = os.path.join(dirpath, fname)
                    st = os.lstat(full)
                    arc = f"{arc_dir}/{fname}"
                    if stat.S_ISLNK(st.st_mode):
                        add_symlink(arc, os.readlink(full))
                    elif stat.S_ISREG(st.st_mode):
                        with open(full, "rb") as fp:
                            data = fp.read()
                        add_bytes(arc, data, stat.S_IMODE(st.st_mode), 0, 0)
                    file_count += 1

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
                    walk_and_add(os.path.join(full_path, name), f"{rel_path}/{name}")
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

        for d, mode, uid, gid in EMPTY_STUB_DIRS:
            add_dir(d, mode, uid, gid)

        # Inject sanitized system configs & clean home terminal configuration only
        add_bytes("etc/gitea/app.ini", gitea_ini.encode("utf-8"), 0o600, 0, 0)
        add_bytes("etc/conf.d/file-watch-scanner", fws_confd.encode("utf-8"), 0o644, 0, 0)
        add_bytes("etc/init.d/file-watch-scanner", fws_initd.encode("utf-8"), 0o755, 0, 0)
        add_bytes("etc/searchsploit_rc", searchsploit_rc.encode("utf-8"), 0o644, 0, 0)
        add_bytes("home/userland/.bashrc", bashrc.encode("utf-8"), 0o644, 2000, 2000)
        add_bytes("home/userland/.bash_profile", bash_profile.encode("utf-8"), 0o644, 2000, 2000)

        # Install system helper scripts in /usr/local/lib/alpine-os and point /usr/local/bin symlinks there
        add_dir("usr/local/lib/alpine-os", 0o755, 0, 0)
        for proj in ("realtime-scanner", "gitea-tools", "sectools-setup"):
            add_tree(os.path.join(repo_dir, "projects", proj), f"usr/local/lib/alpine-os/{proj}")
        add_symlink("usr/local/bin/file-watch-scanner", "/usr/local/lib/alpine-os/realtime-scanner/file-watch-scanner.sh")
        add_symlink("usr/local/bin/gitea-new-project", "/usr/local/lib/alpine-os/gitea-tools/gitea-new-project.sh")
        add_symlink("usr/local/bin/sectools-upgrade", "/usr/local/lib/alpine-os/sectools-setup/sectools-upgrade.sh")
        add_symlink("usr/local/bin/apk-upgrade-all", "/usr/local/lib/alpine-os/sectools-setup/sectools-upgrade.sh")
finally:
    zstd.stdin.close()
    rc = zstd.wait()
    if rc != 0:
        sys.exit(rc)

print(f"Archived {file_count} entries (excluded/skipped: {skipped_count}, unreadable: {error_count})")
PYEOF

echo "==> Auditing rootfs snapshot for strict clean-home & zero-leak compliance..."
python3 - "$OUT_DIR/$ARCHIVE_BASE" <<'PYEOF'
import subprocess
import sys

archive_path = sys.argv[1]
out = subprocess.check_output(
    ["sh", "-c", 'zstd -dc "$1" | tar -tf -', "sh", archive_path],
    text=True,
)
paths = [line.strip().lstrip("./").rstrip("/") for line in out.splitlines() if line.strip()]

home_paths = sorted(p for p in paths if p == "home" or p.startswith("home/"))
root_paths = sorted(p for p in paths if p == "root" or p.startswith("root/"))
expected_home = [
    "home",
    "home/userland",
    "home/userland/.bash_profile",
    "home/userland/.bashrc",
    "home/userland/Documents",
]
expected_root = ["root"]

if home_paths != expected_home:
    print("FAIL: unexpected /home entries in snapshot:", home_paths, file=sys.stderr)
    sys.exit(1)
if root_paths != expected_root:
    print("FAIL: unexpected /root entries in snapshot:", root_paths, file=sys.stderr)
    sys.exit(1)

forbidden = []
for p in paths:
    low = p.lower()
    base = p.rsplit("/", 1)[-1]
    if (
        p in ("etc/shadow", "etc/shadow-", "etc/gshadow", "etc/gshadow-")
        or (p.startswith("etc/dropbear/") and "_host_key" in p)
        or (p.startswith("etc/ssh/") and "_key" in p)
        or "/.ssh" in p
        or "/.gnupg" in p
        or "/.gemini" in p
        or "antigravity-cli" in low
        or "antigravity/brain" in low
        or ".system_generated/logs" in low
        or ("antigravity" in low and not p.startswith("usr/lib/python"))
        or (p.startswith("etc/") and base.endswith(".apk-new"))
        or base.startswith(("agy-", "agy."))
        or base in ("agy", "transcript.jsonl", "transcript_full.jsonl", "authorized_keys", "known_hosts", ".git-credentials", ".netrc")
        or base.startswith(("id_rsa", "id_ed25519", "id_ecdsa"))
        or ".bash_history" in p
        or "gh/hosts.yml" in p
    ):
        forbidden.append(p)
if forbidden:
    print("FAIL: forbidden paths found in snapshot:", forbidden[:20], file=sys.stderr)
    sys.exit(1)
print(f"SNAPSHOT AUDIT PASSED: {len(paths)} entries verified, Forbidden paths: 0")
PYEOF

SIZE_BYTES="$(wc -c < "$OUT_DIR/$ARCHIVE_BASE")"
echo "==> Archive created: $OUT_DIR/$ARCHIVE_BASE ($SIZE_BYTES bytes)"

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
