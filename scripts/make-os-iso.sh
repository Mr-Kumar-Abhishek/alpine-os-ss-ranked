#!/bin/sh
# Build a sanitized, bootable UEFI aarch64 ISO 9660 image of alpine-os-ss-ranked.
#
# ISO layout:
#   /boot/vmlinuz-virt           Alpine Linux aarch64 kernel
#   /boot/initramfs-live         Live-boot initramfs (ISO9660 + SquashFS + OverlayFS)
#   /boot/grub/grub.cfg          GRUB UEFI boot menu
#   /boot/grub/efiboot.img       El Torito FAT EFI System Partition image
#   /EFI/BOOT/BOOTAA64.EFI       Standalone ARM64 UEFI GRUB bootloader
#   /live/filesystem.squashfs    Sanitized zstd-compressed full OS rootfs
#   /README.txt                  Boot, verification, and extraction instructions
#
# Strict sanitization guarantees (verified automatically before ISO creation):
#   - /home/userland contains ONLY an empty Documents/ directory, sanitized
#     .bashrc, and .bash_profile (no projects, caches, keys, or tool configs).
#   - /root is strictly empty.
#   - All SSH/Dropbear keys, /etc/shadow*, /etc/gshadow*, auth tokens, browser
#     data, shell histories, logs, and Gitea runtime data/secrets are excluded
#     or replaced with placeholders.
set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_DIR="$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)"
OUT_DIR="${1:-/tmp/alpine-os-iso}"
VERSION="${2:-v2.1}"
REUSE_SQUASHFS="${3:-}"
ISO_NAME="alpine-os-ss-ranked-${VERSION}-aarch64.iso"
VOLID="ALPINE_SS_OS"
CHUNK_SIZE="1800M"
WORK_DIR="${OUT_DIR}/.work"
ISO_ROOT="${WORK_DIR}/iso-root"
SQUASHFS="${ISO_ROOT}/live/filesystem.squashfs"

for cmd in python3 mksquashfs unsquashfs xorriso grub-mkstandalone mkfs.fat mmd mcopy cpio gzip; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Error: required tool '$cmd' not found. Install via apk:" >&2
        echo "  apk add xorriso squashfs-tools grub-efi mtools dosfstools linux-virt" >&2
        exit 1
    fi
done

KVER="$(ls -1 /lib/modules | head -n 1)"
KERNEL="/boot/vmlinuz-virt"
if [ ! -f "$KERNEL" ] || [ -z "$KVER" ]; then
    echo "Error: kernel ($KERNEL) or /lib/modules entry not found (install linux-virt)." >&2
    exit 1
fi

if [ "$REUSE_SQUASHFS" = "--reuse-squashfs" ] && [ -f "$SQUASHFS" ]; then
    echo "==> [1/5] Reusing existing SquashFS: $SQUASHFS"
    mkdir -p "$OUT_DIR" "$ISO_ROOT/boot/grub" "$ISO_ROOT/EFI/BOOT" "$ISO_ROOT/live"
else
    rm -rf "$WORK_DIR"
    mkdir -p "$OUT_DIR" "$ISO_ROOT/boot/grub" "$ISO_ROOT/EFI/BOOT" "$ISO_ROOT/live"
    echo "==> [1/5] Streaming sanitized OS rootfs into SquashFS (zstd, $(nproc) threads)..."
    python3 - "$SQUASHFS" "$REPO_DIR" "$(nproc)" <<'PYEOF'
import io
import os
import re
import stat
import subprocess
import sys
import tarfile

squashfs_path = sys.argv[1]
repo_dir = sys.argv[2]
procs = sys.argv[3]

# Real Alpine OS top-level dirs ONLY (never /home, /root, or Android/virtual mounts)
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

mksq = subprocess.Popen(
    [
        "mksquashfs",
        "-",
        squashfs_path,
        "-tar",
        "-comp",
        "zstd",
        "-Xcompression-level",
        "12",
        "-b",
        "1M",
        "-processors",
        procs,
        "-noappend",
        "-no-progress",
    ],
    stdin=subprocess.PIPE,
)

inodes = {}
file_count = 0
skipped_count = 0
error_count = 0

try:
    with tarfile.open(fileobj=mksq.stdin, mode="w|", format=tarfile.PAX_FORMAT) as tf:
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

        # Install system helper scripts under /usr/local/lib/alpine-os
        add_dir("usr/local/lib/alpine-os", 0o755, 0, 0)
        for proj in ("realtime-scanner", "gitea-tools", "sectools-setup"):
            add_tree(os.path.join(repo_dir, "projects", proj), f"usr/local/lib/alpine-os/{proj}")
        add_symlink("usr/local/bin/file-watch-scanner", "/usr/local/lib/alpine-os/realtime-scanner/file-watch-scanner.sh")
        add_symlink("usr/local/bin/gitea-new-project", "/usr/local/lib/alpine-os/gitea-tools/gitea-new-project.sh")
        add_symlink("usr/local/bin/sectools-upgrade", "/usr/local/lib/alpine-os/sectools-setup/sectools-upgrade.sh")
        add_symlink("usr/local/bin/apk-upgrade-all", "/usr/local/lib/alpine-os/sectools-setup/sectools-upgrade.sh")
finally:
    mksq.stdin.close()
    rc = mksq.wait()
    if rc != 0:
        sys.exit(rc)

print(f"SquashFS built from {file_count} entries (excluded/skipped: {skipped_count}, unreadable: {error_count})")
PYEOF
fi

echo "==> [2/5] Auditing SquashFS for strict clean-home & zero-leak compliance..."
python3 - "$SQUASHFS" <<'PYEOF'
import subprocess
import sys

squashfs_path = sys.argv[1]
out = subprocess.check_output(["unsquashfs", "-l", "-d", "", squashfs_path], text=True)
paths = [line.strip().lstrip("/") for line in out.splitlines() if line.strip() and line.strip() != "/"]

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
    print("FAIL: unexpected /home entries:", home_paths, file=sys.stderr)
    sys.exit(1)
if root_paths != expected_root:
    print("FAIL: unexpected /root entries:", root_paths, file=sys.stderr)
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
        or (
            "antigravity" in low
            and not p.startswith("usr/lib/python")
        )
        or (p.startswith("etc/") and base.endswith(".apk-new"))
        or base.startswith(("agy-", "agy."))
        or base in ("agy", "transcript.jsonl", "transcript_full.jsonl", "authorized_keys", "known_hosts", ".git-credentials", ".netrc")
        or base.startswith(("id_rsa", "id_ed25519", "id_ecdsa"))
        or ".bash_history" in p
        or "gh/hosts.yml" in p
    ):
        forbidden.append(p)

if forbidden:
    print("FAIL: forbidden paths found:", forbidden[:20], file=sys.stderr)
    sys.exit(1)

required_bins = ("usr/local/bin/os-desktop", "usr/local/bin/tui")
path_set = set(paths)
missing_bins = [b for b in required_bins if b not in path_set]
if missing_bins:
    print("FAIL: missing required TUI binaries in SquashFS:", missing_bins, file=sys.stderr)
    sys.exit(1)

print(f"AUDIT PASSED: {len(paths)} SquashFS entries verified.")
print(f"  /home entries ({len(home_paths)}): {home_paths}")
print(f"  /root entries ({len(root_paths)}): {root_paths}")
print(f"  TUI binaries verified: {list(required_bins)}")
print("  Forbidden paths: 0")
PYEOF

echo "==> [3/5] Building live-boot initramfs (/boot/initramfs-live) for kernel ${KVER}..."
INITRD_DIR="${WORK_DIR}/initrd"
mkdir -p \
    "$INITRD_DIR/bin" "$INITRD_DIR/sbin" "$INITRD_DIR/lib" "$INITRD_DIR/usr/lib" \
    "$INITRD_DIR/proc" "$INITRD_DIR/sys" "$INITRD_DIR/dev" "$INITRD_DIR/run" \
    "$INITRD_DIR/media/iso" "$INITRD_DIR/media/ro" "$INITRD_DIR/media/rw" "$INITRD_DIR/newroot" \
    "$INITRD_DIR/lib/modules/$KVER"

cp /bin/busybox "$INITRD_DIR/bin/busybox"
cp /bin/kmod "$INITRD_DIR/bin/kmod"
for lib in /lib/ld-musl-aarch64.so.1 /usr/lib/libzstd.so.1 /usr/lib/liblzma.so.5 /usr/lib/libz.so.1 /usr/lib/libcrypto.so.3; do
    [ -f "$lib" ] && cp -L "$lib" "$INITRD_DIR$lib"
done

for app in sh ash mount umount switch_root mkdir mdev blkid sleep cat ls echo grep awk tr seq dmesg setsid cttyhack losetup; do
    ln -sf busybox "$INITRD_DIR/bin/$app"
done
for app in modprobe insmod rmmod depmod lsmod; do
    ln -sf ../bin/kmod "$INITRD_DIR/sbin/$app"
done

# Copy module metadata + transitive dependencies of live-boot storage & filesystem modules
cp /lib/modules/"$KVER"/modules.* "$INITRD_DIR/lib/modules/$KVER/" 2>/dev/null || true
python3 - "$KVER" "$INITRD_DIR/lib/modules/$KVER" <<'PYEOF'
import os
import shutil
import sys

kver = sys.argv[1]
dst_base = sys.argv[2]
src_base = f"/lib/modules/{kver}"
dep_file = os.path.join(src_base, "modules.dep")

deps = {}
by_name = {}
with open(dep_file, "r", encoding="utf-8") as f:
    for line in f:
        line = line.strip()
        if not line or ":" not in line:
            continue
        mod, reqs = line.split(":", 1)
        mod = mod.strip()
        req_list = [r.strip() for r in reqs.split() if r.strip()]
        deps[mod] = req_list
        stem = os.path.basename(mod).split(".")[0]
        by_name[stem] = mod
        by_name[stem.replace("-", "_")] = mod
        by_name[stem.replace("_", "-")] = mod

wanted = [
    "loop", "isofs", "squashfs", "overlay", "vfat", "ext4",
    "virtio_blk", "virtio_scsi", "virtio_pci", "virtio_mmio",
    "virtio_gpu", "virtio_input", "virtio_net",
    "sr_mod", "sd_mod", "cdrom", "ahci", "nvme",
    "xhci_hcd", "xhci_pci", "ehci_hcd", "usb_storage", "uas",
    "nls_cp437", "nls_iso8859_1", "nls_utf8",
]

visited = set()
queue = []
for w in wanted:
    m = by_name.get(w) or by_name.get(w.replace("_", "-"))
    if m and m not in visited:
        visited.add(m)
        queue.append(m)

while queue:
    cur = queue.pop(0)
    for r in deps.get(cur, []):
        if r not in visited:
            visited.add(r)
            queue.append(r)

for rel in sorted(visited):
    src = os.path.join(src_base, rel)
    dst = os.path.join(dst_base, rel)
    if os.path.exists(src):
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copy2(src, dst)

print(f"Packed {len(visited)} kernel modules into initramfs-live")
PYEOF

cat > "$INITRD_DIR/init" <<'INITEOF'
#!/bin/sh
export PATH=/bin:/sbin:/usr/bin:/usr/sbin

mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev 2>/dev/null || mount -t tmpfs tmpfs /dev
mkdir -p /dev/pts
mount -t devpts devpts /dev/pts 2>/dev/null || true

echo "==> alpine-os-ss-ranked live boot (aarch64)"
for mod in virtio_pci virtio_mmio virtio_blk virtio_scsi virtio_gpu virtio_input ahci nvme xhci_pci xhci_hcd usb-storage uas sd_mod sr_mod cdrom loop isofs vfat ext4 squashfs overlay; do
    modprobe -q "$mod" 2>/dev/null || true
done

mdev -s 2>/dev/null || true

LIVE_FOUND=""
for _ in 1 2 3 4 5 6 7 8 9 10; do
    mdev -s 2>/dev/null || true
    for dev in /dev/sr* /dev/vd* /dev/sd* /dev/nvme*n* /dev/mmcblk*; do
        [ -b "$dev" ] || continue
        if mount -o ro "$dev" /media/iso 2>/dev/null; then
            if [ -f /media/iso/live/filesystem.squashfs ]; then
                LIVE_FOUND="$dev"
                break 2
            fi
            umount /media/iso 2>/dev/null || true
        fi
    done
    sleep 1
done

if [ -z "$LIVE_FOUND" ]; then
    echo "ERROR: Could not locate /live/filesystem.squashfs on any block device."
    echo "Dropping to emergency initramfs shell."
    exec /bin/sh
fi

echo "==> Found live ISO on ${LIVE_FOUND}; mounting SquashFS + OverlayFS..."
mount -t squashfs -o ro,loop /media/iso/live/filesystem.squashfs /media/ro || exec /bin/sh
mount -t tmpfs -o mode=755 tmpfs /media/rw
mkdir -p /media/rw/upper /media/rw/work
mount -t overlay overlay -o lowerdir=/media/ro,upperdir=/media/rw/upper,workdir=/media/rw/work /newroot || exec /bin/sh

mkdir -p /newroot/media/iso
mount --move /media/iso /newroot/media/iso 2>/dev/null || true

if grep -qw "live_shell" /proc/cmdline; then
    exec switch_root /newroot /bin/bash -l
fi

exec switch_root /newroot /sbin/init
INITEOF
chmod 755 "$INITRD_DIR/init"

(cd "$INITRD_DIR" && find . | cpio -o -H newc --quiet | gzip -9 > "$ISO_ROOT/boot/initramfs-live")
cp "$KERNEL" "$ISO_ROOT/boot/vmlinuz-virt"

echo "==> [4/5] Building ARM64 UEFI GRUB bootloader & El Torito EFI boot image..."
cat > "$WORK_DIR/grub-early.cfg" <<'EOF'
search --no-floppy --set=root --file /live/filesystem.squashfs
set prefix=($root)/boot/grub
configfile ($root)/boot/grub/grub.cfg
EOF

cat > "$ISO_ROOT/boot/grub/grub.cfg" <<'EOF'
set timeout=5
set default=0

menuentry "Alpine OS SS-Ranked (aarch64 Live - OpenRC)" {
    linux /boot/vmlinuz-virt console=ttyAMA0,115200 console=tty0 quiet
    initrd /boot/initramfs-live
}

menuentry "Alpine OS SS-Ranked (aarch64 Live - Direct Bash / TUI Desktop)" {
    linux /boot/vmlinuz-virt console=ttyAMA0,115200 console=tty0 live_shell
    initrd /boot/initramfs-live
}
EOF

grub-mkstandalone \
    -O arm64-efi \
    -o "$ISO_ROOT/EFI/BOOT/BOOTAA64.EFI" \
    --modules="part_gpt part_msdos fat iso9660 normal boot linux search search_fs_file configfile echo test ls" \
    "boot/grub/grub.cfg=$WORK_DIR/grub-early.cfg"

# Create 16 MiB FAT16 EFI System Partition image entirely in userspace (no loop mount required)
EFI_IMG="$ISO_ROOT/boot/grub/efiboot.img"
dd if=/dev/zero of="$EFI_IMG" bs=1M count=16 status=none
mkfs.fat -F 16 -n "EFIBOOT" "$EFI_IMG" >/dev/null
mmd -i "$EFI_IMG" ::/EFI ::/EFI/BOOT
mcopy -i "$EFI_IMG" "$ISO_ROOT/EFI/BOOT/BOOTAA64.EFI" ::/EFI/BOOT/BOOTAA64.EFI

cat > "$ISO_ROOT/README.txt" <<EOF
alpine-os-ss-ranked (${VERSION}) — Sanitized Bootable Alpine Linux 3.24.4 (aarch64) ISO
======================================================================================

Contents:
  /boot/vmlinuz-virt           Alpine Linux ${KVER} (aarch64) kernel
  /boot/initramfs-live         Live-boot initramfs (ISO9660 + SquashFS + OverlayFS)
  /EFI/BOOT/BOOTAA64.EFI       UEFI ARM64 GRUB bootloader
  /boot/grub/efiboot.img       El Torito UEFI boot partition
  /live/filesystem.squashfs    Complete sanitized OS rootfs (zstd SquashFS)

Sanitization Guarantee:
  - /home/userland contains ONLY an empty Documents/ directory, sanitized
    .bashrc, and .bash_profile.
  - /root is strictly empty.
  - All SSH/Dropbear keys, /etc/shadow*, /etc/gshadow*, auth tokens, browser
    profiles, logs, caches, histories, and Gitea secrets are excluded or
    replaced with placeholders.

Option 1 — Boot as UEFI ARM64 VM (QEMU/UTM/KVM):
  qemu-system-aarch64 -M virt -cpu cortex-a72 -m 4096 -nographic \\
    -bios /usr/share/AAVMF/AAVMF_CODE.fd \\
    -cdrom ${ISO_NAME}

Option 2 — Extract Full RootFS (UserLAnd / chroot / proot / container):
  xorriso -osirrox on -indev ${ISO_NAME} -extract /live/filesystem.squashfs ./filesystem.squashfs
  unsquashfs -d ./alpine-os-rootfs ./filesystem.squashfs

Post-extract note:
  Set passwords for root and userland (passwd root && passwd userland), since
  /etc/shadow is intentionally omitted.
EOF

echo "==> [5/5] Mastering ISO 9660 image with xorriso..."
ISO_PATH="$OUT_DIR/$ISO_NAME"
rm -f "$ISO_PATH" "$OUT_DIR/${ISO_NAME}.part"* "$OUT_DIR/SHA256SUMS.txt"

xorriso -as mkisofs \
    -iso-level 3 \
    -full-iso9660-filenames \
    -volid "$VOLID" \
    -R -J -joliet-long \
    -eltorito-alt-boot \
    -e boot/grub/efiboot.img \
    -no-emul-boot \
    -isohybrid-gpt-basdat \
    -output "$ISO_PATH" \
    "$ISO_ROOT"

SIZE_BYTES="$(wc -c < "$ISO_PATH")"
FULL_SHA="$(sha256sum "$ISO_PATH" | awk '{print $1}')"
echo "==> ISO created: $ISO_PATH ($SIZE_BYTES bytes, sha256: $FULL_SHA)"

# Remove intermediate work dir before chunking to save space
rm -rf "$WORK_DIR"

# GitHub Releases enforces a hard 2 GiB per-asset limit; split into 1800 MiB parts if > 1.85 GiB
MAX_SINGLE=1986422374
if [ "$SIZE_BYTES" -gt "$MAX_SINGLE" ]; then
    echo "==> ISO exceeds GitHub Release 2 GiB single-asset limit; splitting into ${CHUNK_SIZE} parts..."
    split -b "$CHUNK_SIZE" -d -a 2 "$ISO_PATH" "${ISO_PATH}.part"
    (
        cd "$OUT_DIR"
        echo "${FULL_SHA}  ${ISO_NAME}" > SHA256SUMS.txt
        sha256sum "${ISO_NAME}.part"* >> SHA256SUMS.txt
    )
    rm -f "$ISO_PATH"
else
    (cd "$OUT_DIR" && echo "${FULL_SHA}  ${ISO_NAME}" > SHA256SUMS.txt)
fi

ls -lh "$OUT_DIR"
cat "$OUT_DIR/SHA256SUMS.txt"
