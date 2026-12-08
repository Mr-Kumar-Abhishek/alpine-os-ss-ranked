#!/bin/sh
# Restore custom Alpine Linux OS configuration, packages, projects, dotfiles,
# man pages, and custom binaries from the alpine-os-ss-ranked repository.
#
# Usage:
#   sudo sh scripts/restore.sh [--with-sectools] [--skip-apk]
set -eu

REPO_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
TARGET_USER="${SUDO_USER:-userland}"
TARGET_HOME="$(awk -F: -v u="$TARGET_USER" '$1 == u { print $6 }' /etc/passwd 2>/dev/null || echo "/home/$TARGET_USER")"

WITH_SECTOOLS=0
SKIP_APK=0
for arg in "$@"; do
    case "$arg" in
        --with-sectools) WITH_SECTOOLS=1 ;;
        --skip-apk)      SKIP_APK=1 ;;
        -h|--help)
            echo "Usage: sudo sh scripts/restore.sh [--with-sectools] [--skip-apk]"
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

echo "==> Restoring Alpine OS configuration from $REPO_DIR"
echo "    Target user: $TARGET_USER ($TARGET_HOME)"

# 1. APK repositories and package world
if [ "$SKIP_APK" -eq 0 ]; then
    echo "==> [1/7] Installing APK repositories and packages from manifests/apk-world"
    cp "$REPO_DIR/manifests/apk-repositories" /etc/apk/repositories
    apk update
    # Install all packages listed in apk-world (ignoring blank/comment lines)
    # shellcheck disable=SC2046
    apk add --no-cache $(grep -v '^[[:space:]]*$' "$REPO_DIR/manifests/apk-world" | grep -v '^#')
else
    echo "==> [1/7] Skipping APK package installation (--skip-apk)"
fi

# 2. System hardening, init services, hooks, and /etc configs
echo "==> [2/7] Applying /etc hardening, init services, and APK hooks"
install -d /etc/profile.d /etc/modprobe.d /etc/security /etc/aide /etc/apk/commit_hooks.d /etc/conf.d /etc/init.d /etc/gitea

cp "$REPO_DIR/etc/profile" /etc/profile
cp "$REPO_DIR/etc/profile.d/hardening.sh" /etc/profile.d/hardening.sh
cp "$REPO_DIR/etc/modprobe.d/hardening.conf" /etc/modprobe.d/hardening.conf
cp "$REPO_DIR/etc/login.defs" /etc/login.defs
cp "$REPO_DIR/etc/security/limits.conf" /etc/security/limits.conf
cp "$REPO_DIR/etc/issue" /etc/issue
cp "$REPO_DIR/etc/issue.net" /etc/issue.net
cp "$REPO_DIR/etc/gitconfig" /etc/gitconfig
cp "$REPO_DIR/etc/aide/aide.conf" /etc/aide/aide.conf
cp "$REPO_DIR/etc/rkhunter.conf" /etc/rkhunter.conf
chmod 600 /etc/rkhunter.conf
cp "$REPO_DIR/etc/searchsploit_rc" /etc/searchsploit_rc

install -m 755 "$REPO_DIR/etc/apk/commit_hooks.d/90-sectools-upgrade" /etc/apk/commit_hooks.d/90-sectools-upgrade
cp "$REPO_DIR/etc/conf.d/file-watch-scanner" /etc/conf.d/file-watch-scanner
cp "$REPO_DIR/etc/conf.d/gitea" /etc/conf.d/gitea
cp "$REPO_DIR/etc/conf.d/sectools-upgrade" /etc/conf.d/sectools-upgrade
install -m 755 "$REPO_DIR/etc/init.d/file-watch-scanner" /etc/init.d/file-watch-scanner
install -m 755 "$REPO_DIR/etc/init.d/gitea" /etc/init.d/gitea

if [ ! -f /etc/gitea/app.ini ]; then
    echo "    Generating fresh Gitea secrets into /etc/gitea/app.ini"
    SECRET_KEY="$(openssl rand -hex 32)"
    INTERNAL_TOKEN="$(openssl rand -hex 32)"
    JWT_SECRET="$(openssl rand -base64 32 | tr '+/' '-_' | tr -d '=')"
    LFS_JWT_SECRET="$(openssl rand -base64 32 | tr '+/' '-_' | tr -d '=')"
    sed \
        -e "s|REPLACE_ME_SECRET_KEY|$SECRET_KEY|g" \
        -e "s|REPLACE_ME_INTERNAL_TOKEN|$INTERNAL_TOKEN|g" \
        -e "s|REPLACE_ME_JWT_SECRET|$JWT_SECRET|g" \
        -e "s|REPLACE_ME_LFS_JWT_SECRET|$LFS_JWT_SECRET|g" \
        "$REPO_DIR/etc/gitea/app.ini.template" > /etc/gitea/app.ini
    chmod 600 /etc/gitea/app.ini
fi

# 3. Clean user home (empty Documents/ + terminal configuration only)
echo "==> [3/7] Installing terminal dotfiles and empty Documents/ into $TARGET_HOME"
install -d -m 750 "$TARGET_HOME/Documents"
cp "$REPO_DIR/home/.bashrc" "$TARGET_HOME/.bashrc"
cp "$REPO_DIR/home/.bash_profile" "$TARGET_HOME/.bash_profile"

# 4. System helper scripts under /usr/local/lib/alpine-os (keeps $TARGET_HOME clean)
echo "==> [4/7] Installing custom OS scripts into /usr/local/lib/alpine-os"
install -d /usr/local/lib/alpine-os
for proj in realtime-scanner gitea-tools sectools-setup; do
    if [ -d "$REPO_DIR/projects/$proj" ]; then
        rm -rf "/usr/local/lib/alpine-os/$proj"
        cp -a "$REPO_DIR/projects/$proj" "/usr/local/lib/alpine-os/$proj"
    fi
done

# 5. Build/install os-desktop and install custom binaries
echo "==> [5/7] Installing custom binaries into /usr/local/bin"
install -d /usr/local/bin /usr/local/share/man
if [ -f "$REPO_DIR/projects/alpine-tui-desktop/Makefile" ] && command -v cc >/dev/null 2>&1; then
    make -C "$REPO_DIR/projects/alpine-tui-desktop" clean all install || true
fi
for bin in trivy aide rkhunter; do
    if [ -f "$REPO_DIR/binaries/$bin" ]; then
        install -m 755 "$REPO_DIR/binaries/$bin" "/usr/local/bin/$bin"
    fi
done
if [ -f "$REPO_DIR/binaries/chkrootkit-wrapper" ]; then
    install -m 755 "$REPO_DIR/binaries/chkrootkit-wrapper" /usr/local/bin/chkrootkit
fi
ln -sf /usr/local/lib/alpine-os/realtime-scanner/file-watch-scanner.sh /usr/local/bin/file-watch-scanner
ln -sf /usr/local/lib/alpine-os/gitea-tools/gitea-new-project.sh /usr/local/bin/gitea-new-project
ln -sf /usr/local/lib/alpine-os/sectools-setup/sectools-upgrade.sh /usr/local/bin/sectools-upgrade
ln -sf /usr/local/lib/alpine-os/sectools-setup/sectools-upgrade.sh /usr/local/bin/apk-upgrade-all

# 6. Man pages
echo "==> [6/7] Installing custom man pages and updating mandb"
cp -a "$REPO_DIR/usr/local/share/man/." /usr/local/share/man/
command -v mandb >/dev/null 2>&1 && mandb -q || true

# 7. Optional full /opt/sectools installation
if [ "$WITH_SECTOOLS" -eq 1 ]; then
    echo "==> [7/7] Running sectools-setup installers (--with-sectools)"
    sh /usr/local/lib/alpine-os/sectools-setup/install-go-tools.sh
    sh /usr/local/lib/alpine-os/sectools-setup/install-python-tools.sh
    sh /usr/local/lib/alpine-os/sectools-setup/install-ruby-git-tools.sh
else
    echo "==> [7/7] Skipping /opt/sectools rebuild (pass --with-sectools to install Go/Python/Ruby security tools)"
fi

if id "$TARGET_USER" >/dev/null 2>&1; then
    chown -R "$TARGET_USER" "$TARGET_HOME/.bashrc" "$TARGET_HOME/.bash_profile" \
        "$TARGET_HOME/Documents" 2>/dev/null || true
fi

echo "==> Done! For a full sanitized OS image (including /opt/sectools), download the latest ISO GitHub Release."
