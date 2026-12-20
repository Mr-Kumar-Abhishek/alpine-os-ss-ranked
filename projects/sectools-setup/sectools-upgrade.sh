#!/usr/bin/env bash
# sectools-upgrade - Unified upgrader for Alpine apk packages and all manual installations.
# Integrates with /etc/apk/commit_hooks.d/90-sectools-upgrade so `apk upgrade` upgrades
# manually installed security tools alongside Alpine packages.

set -uo pipefail

CONF_FILE="/etc/conf.d/sectools-upgrade"
HOOK_FILE="/etc/apk/commit_hooks.d/90-sectools-upgrade"

HOOK_ENABLED="1"
HOOK_MODE="foreground"
MANUAL_LAYERS="lynis trivy aide chkrootkit rkhunter clamav git wordlists go python ruby metasploit nuclei man"
LOG_FILE="/var/log/sectools-upgrade.log"
LOCK_FILE="/var/run/sectools-upgrade.lock"
TOOLS_USER="userland"
TOOLS_HOME="/home/userland"
SECTOOLS_DIR="/opt/sectools"

# shellcheck disable=SC1090
[ -f "$CONF_FILE" ] && . "$CONF_FILE"

VERSIONS_FILE="$SECTOOLS_DIR/.release-versions"
FAILED_LAYERS=()

log() {
  local msg="[$(date -u '+%Y-%m-%dT%H:%M:%SZ')] $*"
  echo "$msg"
  if [ -w "$(dirname "$LOG_FILE")" ] || [ -w "$LOG_FILE" ]; then
    echo "$msg" >> "$LOG_FILE" 2>/dev/null || true
  fi
}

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

run_as_user() {
  if [ "$(id -u)" -eq 0 ]; then
    su -s /bin/bash "$TOOLS_USER" -c "$1"
  else
    bash -c "$1"
  fi
}

usage() {
  cat <<EOF
Usage: sectools-upgrade [COMMAND | LAYER...]

Commands:
  all                 Upgrade Alpine apk packages AND all manual installations (default)
  manual              Upgrade all manual (non-apk) installations only
  status | --check    Show installed versions, git commits, and apk hook status (read-only)
  hook status         Show /etc/apk/commit_hooks.d/90-sectools-upgrade status
  hook enable         Enable automatic manual upgrades on 'apk upgrade'
  hook disable        Disable automatic manual upgrades on 'apk upgrade'
  -h | --help         Show this help message

Individual Layers (can pass one or more):
  apk         sudo apk update && sudo apk upgrade
  lynis       /usr/local/lynis (CISOfy/lynis git pull)
  trivy       /usr/local/bin/trivy (GitHub release aquasecurity/trivy arm64)
  aide        /usr/local/bin/aide (GitHub release aide/aide source rebuild if newer)
  chkrootkit  /usr/local/lib/chkrootkit (upstream tarball rebuild if newer)
  rkhunter    rkhunter --update && --propupd
  clamav      freshclam signature DB update
  git         sqlmap, testssl.sh, exploitdb, WhatWeb, Responder, enum4linux-ng, jwt_tool, PEASS-ng
  wordlists   SecLists & PayloadsAllTheThings
  go          22 Go CLI security tools (GitHub arm64 releases + go install @latest)
  python      Python venv CLI tools in /opt/sectools/venv
  ruby        Ruby CLI gems (wpscan, evil-winrm, zsteg)
  metasploit  /opt/sectools/metasploit-framework (git pull + bundle install if Gemfile.lock changed)
  nuclei      nuclei -ut (update official Nuclei templates)
  man         sync upstream man pages and rebuild man-db (mandb -q)

Configuration: $CONF_FILE
APK hook:      $HOOK_FILE
Log file:      $LOG_FILE
EOF
}

get_saved_ver() {
  local key="$1"
  [ -f "$VERSIONS_FILE" ] || return 0
  awk -F= -v k="$key" '$1 == k { print $2; exit }' "$VERSIONS_FILE"
}

set_saved_ver() {
  local key="$1"
  local val="$2"
  run_as_user "touch '$VERSIONS_FILE'"
  local tmp="/tmp/sectools-ver.$$"
  if [ -f "$VERSIONS_FILE" ]; then
    grep -v "^${key}=" "$VERSIONS_FILE" > "$tmp" || true
  else
    : > "$tmp"
  fi
  echo "${key}=${val}" >> "$tmp"
  cp "$tmp" "$VERSIONS_FILE" && rm -f "$tmp"
  run_as_root chown "$TOOLS_USER:$TOOLS_USER" "$VERSIONS_FILE" 2>/dev/null || true
}

gh_latest_tag() {
  local repo="$1"
  curl -fsSL -H 'Accept: application/vnd.github+json' "https://api.github.com/repos/${repo}/releases/latest" \
    | jq -r '.tag_name // empty'
}

upgrade_apk() {
  log "=== [apk] Updating & upgrading Alpine packages ==="
  # Prevent post-commit hook recursion when invoked via sectools-upgrade
  if SECTOOLS_UPGRADE_ACTIVE=1 run_as_root apk update && SECTOOLS_UPGRADE_ACTIVE=1 run_as_root apk upgrade; then
    log "[OK] apk"
  else
    log "[FAIL] apk"
    FAILED_LAYERS+=("apk")
  fi
}

upgrade_lynis() {
  log "=== [lynis] Updating /usr/local/lynis ==="
  if [ -d /usr/local/lynis/.git ]; then
    if run_as_root git -C /usr/local/lynis pull --ff-only; then
      run_as_root chown -R root:root /usr/local/lynis
      log "[OK] lynis ($(run_as_root lynis show version 2>/dev/null | tail -n 1))"
    else
      log "[FAIL] lynis"
      FAILED_LAYERS+=("lynis")
    fi
  else
    log "[SKIP] /usr/local/lynis is not a git repository"
  fi
}

upgrade_trivy() {
  log "=== [trivy] Checking aquasecurity/trivy latest release ==="
  local current latest url work
  current="$(/usr/local/bin/trivy --version 2>/dev/null | awk '/^Version:/ {print $2; exit}')"
  latest="$(gh_latest_tag "aquasecurity/trivy" | sed 's/^v//')"
  if [ -z "$latest" ]; then
    log "[WARN] Could not query GitHub latest tag for trivy"
    FAILED_LAYERS+=("trivy")
    return
  fi
  if [ "$current" = "$latest" ]; then
    log "[OK] trivy already up to date ($current)"
    return
  fi
  log "Upgrading trivy: ${current:-none} -> $latest"
  url="$(curl -fsSL -H 'Accept: application/vnd.github+json' "https://api.github.com/repos/aquasecurity/trivy/releases/latest" \
    | jq -r '.assets[].browser_download_url' \
    | grep -iE 'Linux-ARM64\.tar\.gz$' | head -n 1)"
  if [ -z "$url" ]; then
    log "[FAIL] No Linux-ARM64.tar.gz asset found for trivy $latest"
    FAILED_LAYERS+=("trivy")
    return
  fi
  work="/tmp/upgrade-trivy.$$"
  rm -rf "$work" && mkdir -p "$work"
  if curl -fsSL -o "$work/trivy.tar.gz" "$url" && tar -xzf "$work/trivy.tar.gz" -C "$work" trivy; then
    run_as_root install -m 755 "$work/trivy" /usr/local/bin/trivy
    log "[OK] trivy upgraded to $latest"
  else
    log "[FAIL] trivy download/extract failed"
    FAILED_LAYERS+=("trivy")
  fi
  rm -rf "$work"
}

upgrade_aide() {
  log "=== [aide] Checking aide/aide latest release ==="
  local current latest url work
  current="$(/usr/local/bin/aide --version 2>&1 | awk 'BEGIN{IGNORECASE=1} /^aide / {print $2; exit}')"
  latest="$(gh_latest_tag "aide/aide" | sed 's/^v//')"
  if [ -z "$latest" ]; then
    log "[WARN] Could not query GitHub latest tag for aide"
    FAILED_LAYERS+=("aide")
    return
  fi
  if [ "$current" = "$latest" ]; then
    log "[OK] aide already up to date ($current)"
    return
  fi
  log "Upgrading aide from source: ${current:-none} -> $latest"
  url="$(curl -fsSL -H 'Accept: application/vnd.github+json' "https://api.github.com/repos/aide/aide/releases/latest" \
    | jq -r '.assets[].browser_download_url' \
    | grep -E '\.tar\.gz$' | head -n 1)"
  work="/tmp/upgrade-aide.$$"
  rm -rf "$work" && mkdir -p "$work"
  if [ -n "$url" ] && curl -fsSL -o "$work/aide.tar.gz" "$url" && tar -xzf "$work/aide.tar.gz" -C "$work"; then
    local srcdir
    srcdir="$(find "$work" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
    if (cd "$srcdir" && ./configure --prefix=/usr/local --sysconfdir=/etc/aide --with-zlib --without-audit && make -j"$(nproc)" && run_as_root make install); then
      log "[OK] aide upgraded to $latest"
    else
      log "[FAIL] aide source build failed"
      FAILED_LAYERS+=("aide")
    fi
  else
    log "[FAIL] aide download failed"
    FAILED_LAYERS+=("aide")
  fi
  rm -rf "$work"
}

chkrootkit_installed_ver() {
  local v=""
  if [ -r /usr/local/lib/chkrootkit/chkrootkit ]; then
    v="$(grep -m1 -oE '\$Id: chkrootkit, v [0-9]+\.[0-9]+[a-z]?' /usr/local/lib/chkrootkit/chkrootkit 2>/dev/null | awk '{print $4}')"
  fi
  if [ -z "$v" ]; then
    v="$(/usr/local/bin/chkrootkit -V 2>&1 | awk '{for(i=1;i<=NF;i++) if($i ~ /^[0-9]+\.[0-9]+/) {print $i; exit}}')"
  fi
  echo "$v"
}

upgrade_chkrootkit() {
  log "=== [chkrootkit] Checking upstream chkrootkit version ==="
  local current latest work
  current="$(chkrootkit_installed_ver)"
  latest="$(curl -fsSL "https://www.chkrootkit.org/" 2>/dev/null | grep -oE 'chkrootkit [0-9]+\.[0-9]+[a-z]?' | head -n 1 | awk '{print $2}')"
  if [ -z "$latest" ]; then
    log "[SKIP] Could not determine upstream chkrootkit version (installed: ${current:-unknown})"
    return
  fi
  if [ "$current" = "$latest" ]; then
    log "[OK] chkrootkit already up to date ($current)"
    return
  fi
  log "Upgrading chkrootkit: ${current:-none} -> $latest"
  work="/tmp/upgrade-chkrootkit.$$"
  rm -rf "$work" && mkdir -p "$work"
  if (curl -fsSL -o "$work/chkrootkit.tar.gz" "ftp://ftp.chkrootkit.org/pub/seg/pac/chkrootkit.tar.gz" || curl -fsSL -o "$work/chkrootkit.tar.gz" "https://ftp.chkrootkit.org/pub/seg/pac/chkrootkit.tar.gz") && tar -xzf "$work/chkrootkit.tar.gz" -C "$work"; then
    local srcdir
    srcdir="$(find "$work" -mindepth 1 -maxdepth 1 -type d -name 'chkrootkit-*' | head -n 1)"
    if (cd "$srcdir" && make sense); then
      run_as_root mkdir -p /usr/local/lib/chkrootkit
      run_as_root cp -a "$srcdir"/* /usr/local/lib/chkrootkit/
      log "[OK] chkrootkit upgraded to $latest"
    else
      log "[FAIL] chkrootkit build failed"
      FAILED_LAYERS+=("chkrootkit")
    fi
  else
    log "[FAIL] chkrootkit download failed"
    FAILED_LAYERS+=("chkrootkit")
  fi
  rm -rf "$work"
}

upgrade_rkhunter() {
  log "=== [rkhunter] Updating rkhunter data & file properties ==="
  if [ -x /usr/local/bin/rkhunter ]; then
    # rkhunter --update exits 0 (up to date) or 2 (updated/warnings)
    run_as_root /usr/local/bin/rkhunter --update --nocolors || true
    run_as_root /usr/local/bin/rkhunter --propupd --nocolors || true
    log "[OK] rkhunter updated"
  else
    log "[SKIP] rkhunter not installed"
  fi
}

upgrade_clamav() {
  log "=== [clamav] Updating ClamAV virus signatures (freshclam) ==="
  if command -v freshclam >/dev/null 2>&1; then
    if run_as_root freshclam --quiet; then
      log "[OK] freshclam updated"
    else
      log "[WARN] freshclam returned non-zero (may be rate-limited or already current)"
    fi
  else
    log "[SKIP] freshclam not installed"
  fi
}

upgrade_git_repos() {
  log "=== [git] Updating Git-cloned CLI security tools ==="
  local repos=(
    "$SECTOOLS_DIR/sqlmap"
    "$SECTOOLS_DIR/testssl.sh"
    "$SECTOOLS_DIR/exploitdb"
    "$SECTOOLS_DIR/WhatWeb"
    "$SECTOOLS_DIR/Responder"
    "$SECTOOLS_DIR/enum4linux-ng"
    "$SECTOOLS_DIR/jwt_tool"
    "$SECTOOLS_DIR/PEASS-ng"
  )
  for repo in "${repos[@]}"; do
    [ -d "$repo/.git" ] || continue
    local name
    name="$(basename "$repo")"
    if run_as_user "git -C '$repo' pull --ff-only --quiet"; then
      log "  [OK] $name ($(git -C "$repo" rev-parse --short HEAD 2>/dev/null))"
    else
      log "  [FAIL] $name"
      FAILED_LAYERS+=("git:$name")
    fi
  done
}

upgrade_wordlists() {
  log "=== [wordlists] Updating SecLists & PayloadsAllTheThings ==="
  for repo in "$SECTOOLS_DIR/wordlists/SecLists" "$SECTOOLS_DIR/wordlists/PayloadsAllTheThings"; do
    [ -d "$repo/.git" ] || continue
    local name
    name="$(basename "$repo")"
    if run_as_user "git -C '$repo' pull --ff-only --quiet"; then
      log "  [OK] $name ($(git -C "$repo" rev-parse --short HEAD 2>/dev/null))"
    else
      log "  [FAIL] $name"
      FAILED_LAYERS+=("wordlists:$name")
    fi
  done
}

upgrade_go() {
  log "=== [go] Updating Go CLI security tools ==="
  local gobin="$SECTOOLS_DIR/go/bin"
  local tmpdir="/tmp/sectools-go-up.$$"
  mkdir -p "$gobin" "$tmpdir"

  # Prebuilt static Linux arm64 GitHub release tools
  local gh_tools=(
    "OJ/gobuster|gobuster|linux.*(arm64|aarch64)"
    "projectdiscovery/subfinder|subfinder|linux.*arm64"
    "projectdiscovery/httpx|httpx|linux.*arm64"
    "projectdiscovery/nuclei|nuclei|linux.*arm64"
    "projectdiscovery/katana|katana|linux.*arm64"
    "projectdiscovery/dnsx|dnsx|linux.*arm64"
    "projectdiscovery/interactsh|interactsh-client|interactsh-client.*linux.*arm64"
    "jpillora/chisel|chisel|linux_arm64"
    "gitleaks/gitleaks|gitleaks|linux_arm64"
    "trufflesecurity/trufflehog|trufflehog|linux_arm64"
    "lc/gau|gau|linux_arm64"
    "owasp-amass/amass|amass|linux_arm64"
  )

  for spec in "${gh_tools[@]}"; do
    IFS='|' read -r repo bin_name pattern <<< "$spec"
    local latest saved url work fname found
    latest="$(gh_latest_tag "$repo")"
    if [ -z "$latest" ]; then
      log "  [WARN] Could not check release for $bin_name ($repo)"
      continue
    fi
    saved="$(get_saved_ver "gh_${bin_name}")"
    if [ "$saved" = "$latest" ] && [ -x "$gobin/$bin_name" ]; then
      log "  [OK] $bin_name up to date ($latest)"
      continue
    fi
    url="$(curl -fsSL -H 'Accept: application/vnd.github+json' "https://api.github.com/repos/${repo}/releases/latest" \
      | jq -r '.assets[].browser_download_url' \
      | grep -iE "$pattern" \
      | grep -ivE '(\.sha256|\.sig|\.asc|\.sbom|\.deb|\.rpm|\.apk|\.msi|\.exe|\.dmg|darwin|windows|freebsd|openbsd|netbsd|checksum)' \
      | head -n 1)"
    if [ -z "$url" ]; then
      log "  [WARN] No arm64 asset for $bin_name $latest"
      continue
    fi
    work="$tmpdir/$bin_name"
    rm -rf "$work" && mkdir -p "$work"
    fname="$work/$(basename "$url")"
    if curl -fsSL -o "$fname" "$url"; then
      case "$fname" in
        *.tar.gz|*.tgz) tar -xzf "$fname" -C "$work" ;;
        *.zip) unzip -qo "$fname" -d "$work" ;;
        *.gz) gunzip -f "$fname" ;;
      esac
      found="$(find "$work" -type f \( -name "$bin_name" -o -name "${bin_name}_*" -o -name "${bin_name}-*" \) ! -name "*.tar*" ! -name "*.zip" ! -name "*.gz" ! -name "*.md" ! -name "*.txt" ! -name "LICENSE*" | head -n 1)"
      if [ -n "$found" ] && ! readelf -l "$found" 2>/dev/null | grep -q 'ld-linux-aarch64'; then
        cp "$found" "$gobin/$bin_name"
        chmod 755 "$gobin/$bin_name"
        run_as_root chown "$TOOLS_USER:$TOOLS_USER" "$gobin/$bin_name" 2>/dev/null || true
        run_as_root ln -sf "$gobin/$bin_name" "/usr/local/bin/$bin_name"
        set_saved_ver "gh_${bin_name}" "$latest"
        log "  [UPDATED] $bin_name -> $latest"
      else
        log "  [FAIL] $bin_name ($latest) incompatible or binary not found"
        FAILED_LAYERS+=("go:$bin_name")
      fi
    else
      log "  [FAIL] download $bin_name $latest"
      FAILED_LAYERS+=("go:$bin_name")
    fi
  done

  # Source-built Go tools (small tools + dalfox/kerbrute/naabu)
  local src_tools=(
    "0|github.com/tomnomnom/assetfinder@latest"
    "0|github.com/tomnomnom/waybackurls@latest"
    "0|github.com/tomnomnom/httprobe@latest"
    "0|github.com/tomnomnom/anew@latest"
    "0|github.com/tomnomnom/qsreplace@latest"
    "0|github.com/tomnomnom/gf@latest"
    "0|github.com/hakluke/hakrawler@latest"
    "0|github.com/ropnop/kerbrute@latest"
    "0|github.com/hahwul/dalfox/v2@latest"
    "1|github.com/projectdiscovery/naabu/v2/cmd/naabu@latest"
  )

  for spec in "${src_tools[@]}"; do
    IFS='|' read -r cgo pkg <<< "$spec"
    if run_as_user "GOPATH='$SECTOOLS_DIR/go' GOBIN='$gobin' CGO_ENABLED='$cgo' go install '$pkg'"; then
      log "  [OK] go:$pkg"
    else
      log "  [FAIL] go:$pkg"
      FAILED_LAYERS+=("go:$pkg")
    fi
  done

  for bin in "$gobin"/*; do
    [ -x "$bin" ] || continue
    run_as_root ln -sf "$bin" "/usr/local/bin/$(basename "$bin")"
  done
  run_as_user "GOPATH='$SECTOOLS_DIR/go' go clean -modcache -cache" 2>/dev/null || true
  rm -rf "$tmpdir"
}

upgrade_python() {
  log "=== [python] Upgrading Python venv CLI security tools ==="
  local venv="$SECTOOLS_DIR/venv"
  if [ ! -x "$venv/bin/pip" ]; then
    log "[SKIP] $venv not found"
    return
  fi
  local pkgs=(
    impacket dirsearch wafw00f arjun commix sherlock-project fierce
    bandit volatility3 bloodhound certipy-ad coercer hashid
    name-that-hash uro holehe sslyze
  )
  for pkg in "${pkgs[@]}"; do
    if run_as_user "'$venv/bin/pip' install --upgrade --no-cache-dir -q '$pkg'"; then
      log "  [OK] pip:$pkg"
    else
      log "  [FAIL] pip:$pkg"
      FAILED_LAYERS+=("python:$pkg")
    fi
  done

  # Re-link any new entry points safely
  local skip_re='^(python|python3|python3\.[0-9]+|pip|pip3|pip3\.[0-9]+|wheel|activate.*|httpx|pytest|normalizer|pygmentize|markdown-it|chardetect|dotenv|tqdm|tabulate|wsdump|distro|f2py|numpy-config)$'
  for bin in "$venv/bin"/*; do
    [ -x "$bin" ] && [ -f "$bin" ] || continue
    local name
    name="$(basename "$bin")"
    echo "$name" | grep -qE "$skip_re" && continue
    if [ -e "/usr/local/bin/$name" ] && [ ! -L "/usr/local/bin/$name" ]; then
      continue
    fi
    if [ -L "/usr/local/bin/$name" ]; then
      case "$(readlink "/usr/local/bin/$name")" in
        /opt/sectools/go/bin/*) continue ;;
      esac
    fi
    run_as_root ln -sf "$bin" "/usr/local/bin/$name"
  done
}

upgrade_ruby() {
  log "=== [ruby] Upgrading Ruby CLI security gems ==="
  for gem_pkg in wpscan evil-winrm zsteg; do
    if run_as_root gem update --no-document "$gem_pkg"; then
      log "  [OK] gem:$gem_pkg"
    else
      log "  [FAIL] gem:$gem_pkg"
      FAILED_LAYERS+=("ruby:$gem_pkg")
    fi
  done
}

upgrade_metasploit() {
  log "=== [metasploit] Updating Metasploit Framework ==="
  local msf_dir="$SECTOOLS_DIR/metasploit-framework"
  if [ ! -d "$msf_dir/.git" ]; then
    log "[SKIP] $msf_dir not found"
    return
  fi
  local old_lock new_lock
  old_lock="$(sha256sum "$msf_dir/Gemfile.lock" 2>/dev/null | awk '{print $1}')"
  if run_as_user "git -C '$msf_dir' pull --ff-only --quiet"; then
    new_lock="$(sha256sum "$msf_dir/Gemfile.lock" 2>/dev/null | awk '{print $1}')"
    if [ "$old_lock" != "$new_lock" ]; then
      log "  Gemfile.lock changed — running bundle install..."
      if run_as_user "cd '$msf_dir' && bundle install --jobs=2 --retry=3"; then
        log "  [OK] metasploit bundle updated"
      else
        log "  [FAIL] metasploit bundle install"
        FAILED_LAYERS+=("metasploit:bundle")
      fi
    else
      log "  [OK] metasploit up to date ($(git -C "$msf_dir" rev-parse --short HEAD 2>/dev/null))"
    fi
  else
    log "  [FAIL] metasploit git pull"
    FAILED_LAYERS+=("metasploit:git")
  fi
}

upgrade_nuclei() {
  log "=== [nuclei] Updating official Nuclei templates ==="
  if command -v nuclei >/dev/null 2>&1; then
    if run_as_user "HOME='$TOOLS_HOME' nuclei -ut -silent"; then
      log "[OK] nuclei templates updated"
    else
      log "[FAIL] nuclei -ut"
      FAILED_LAYERS+=("nuclei")
    fi
  else
    log "[SKIP] nuclei not installed"
  fi
}

upgrade_man() {
  log "=== [man] Syncing upstream man pages & rebuilding man-db ==="
  [ -f "$SECTOOLS_DIR/WhatWeb/whatweb.1" ] && run_as_root install -m 644 "$SECTOOLS_DIR/WhatWeb/whatweb.1" /usr/local/share/man/man1/whatweb.1
  [ -f "$SECTOOLS_DIR/testssl.sh/doc/testssl.1" ] && run_as_root install -m 644 "$SECTOOLS_DIR/testssl.sh/doc/testssl.1" /usr/local/share/man/man1/testssl.1
  local local_man="$TOOLS_HOME/projects/sectools-setup/man"
  if [ -d "$local_man" ]; then
    for sec in 5 7 8; do
      for f in "$local_man"/*."$sec"; do
        [ -f "$f" ] && run_as_root install -m 644 "$f" "/usr/local/share/man/man${sec}/$(basename "$f")"
      done
    done
  fi
  if run_as_root mandb -q; then
    log "[OK] man-db updated"
  else
    log "[FAIL] mandb"
    FAILED_LAYERS+=("man")
  fi
}

show_status() {
  echo "=== Alpine & Manual Security Tools Upgrade Status ==="
  echo "Alpine Linux:   $(cat /etc/alpine-release 2>/dev/null || echo unknown) (apk-tools $(apk --version 2>/dev/null | awk '{gsub(/,$/,"",$2); print $2}'))"
  if [ -x "$HOOK_FILE" ] && [ "$HOOK_ENABLED" = "1" ]; then
    echo "APK commit hook: ENABLED ($HOOK_FILE, mode=$HOOK_MODE)"
  elif [ -x "$HOOK_FILE" ]; then
    echo "APK commit hook: INSTALLED but DISABLED in $CONF_FILE (HOOK_ENABLED=$HOOK_ENABLED)"
  else
    echo "APK commit hook: NOT INSTALLED"
  fi
  echo "Configured layers: $MANUAL_LAYERS"
  echo ""
  echo "--- Manual Installations Inventory ---"
  printf "  %-22s %s\n" "lynis:" "$(run_as_root /usr/local/bin/lynis show version 2>/dev/null | tail -n 1 || echo missing) (git $(git -C /usr/local/lynis rev-parse --short HEAD 2>/dev/null || echo n/a))"
  printf "  %-22s %s\n" "trivy:" "$(/usr/local/bin/trivy --version 2>/dev/null | awk '/^Version:/ {print $2; exit}' || echo missing)"
  printf "  %-22s %s\n" "aide:" "$(/usr/local/bin/aide --version 2>&1 | awk 'BEGIN{IGNORECASE=1} /^aide / {print $2; exit}')"
  printf "  %-22s %s\n" "chkrootkit:" "$(chkrootkit_installed_ver)"
  printf "  %-22s %s\n" "rkhunter:" "$(run_as_root /usr/local/bin/rkhunter --version 2>/dev/null | head -n 1 || echo missing)"
  printf "  %-22s %s\n" "Go CLI tools:" "$(find "$SECTOOLS_DIR/go/bin" -maxdepth 1 -type f 2>/dev/null | wc -l) binaries in $SECTOOLS_DIR/go/bin"
  printf "  %-22s %s\n" "Python venv tools:" "$("$SECTOOLS_DIR/venv/bin/pip" list --format=freeze 2>/dev/null | wc -l) packages in $SECTOOLS_DIR/venv"
  printf "  %-22s %s\n" "Ruby CLI gems:" "$(gem list --local wpscan evil-winrm zsteg 2>/dev/null | tr '\n' ' ')"
  printf "  %-22s %s\n" "metasploit-framework:" "git $(git -C "$SECTOOLS_DIR/metasploit-framework" rev-parse --short HEAD 2>/dev/null || echo n/a)"
  for r in sqlmap testssl.sh exploitdb WhatWeb Responder enum4linux-ng jwt_tool PEASS-ng wordlists/SecLists wordlists/PayloadsAllTheThings; do
    if [ -d "$SECTOOLS_DIR/$r/.git" ]; then
      printf "  %-22s git %s\n" "$(basename "$r"):" "$(git -C "$SECTOOLS_DIR/$r" rev-parse --short HEAD 2>/dev/null)"
    fi
  done
  printf "  %-22s %s\n" "nuclei-templates:" "$(find "$TOOLS_HOME/nuclei-templates" -name '*.yaml' 2>/dev/null | wc -l) YAML files in $TOOLS_HOME/nuclei-templates"
  echo ""
  echo "--- Pending Alpine apk upgrades (dry-run) ---"
  run_as_root apk upgrade --simulate 2>&1 || true
}

manage_hook() {
  local action="${1:-status}"
  case "$action" in
    status)
      if [ -x "$HOOK_FILE" ] && [ "$HOOK_ENABLED" = "1" ]; then
        echo "apk commit hook: ENABLED ($HOOK_FILE, HOOK_MODE=$HOOK_MODE)"
      elif [ -x "$HOOK_FILE" ]; then
        echo "apk commit hook: DISABLED ($HOOK_FILE present, HOOK_ENABLED=$HOOK_ENABLED in $CONF_FILE)"
      else
        echo "apk commit hook: NOT INSTALLED"
      fi
      ;;
    enable)
      run_as_root sed -i 's/^HOOK_ENABLED=.*/HOOK_ENABLED="1"/' "$CONF_FILE"
      echo "Enabled apk post-commit hook in $CONF_FILE"
      ;;
    disable)
      run_as_root sed -i 's/^HOOK_ENABLED=.*/HOOK_ENABLED="0"/' "$CONF_FILE"
      echo "Disabled apk post-commit hook in $CONF_FILE"
      ;;
    *)
      echo "Usage: sectools-upgrade hook {status|enable|disable}" >&2
      exit 1
      ;;
  esac
}

run_layer() {
  case "$1" in
    apk) upgrade_apk ;;
    lynis) upgrade_lynis ;;
    trivy) upgrade_trivy ;;
    aide) upgrade_aide ;;
    chkrootkit) upgrade_chkrootkit ;;
    rkhunter) upgrade_rkhunter ;;
    clamav) upgrade_clamav ;;
    git) upgrade_git_repos ;;
    wordlists) upgrade_wordlists ;;
    go) upgrade_go ;;
    python) upgrade_python ;;
    ruby) upgrade_ruby ;;
    metasploit) upgrade_metasploit ;;
    nuclei) upgrade_nuclei ;;
    man) upgrade_man ;;
    *)
      echo "Unknown layer: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
}

# Argument dispatch
if [ $# -eq 0 ]; then
  LAYERS=("apk" $MANUAL_LAYERS)
else
  case "$1" in
    -h|--help|help)
      usage
      exit 0
      ;;
    status|--check|check)
      show_status
      exit 0
      ;;
    hook)
      shift
      manage_hook "${1:-status}"
      exit 0
      ;;
    all)
      LAYERS=("apk" $MANUAL_LAYERS)
      ;;
    manual)
      # shellcheck disable=SC2206
      LAYERS=($MANUAL_LAYERS)
      ;;
    *)
      LAYERS=("$@")
      ;;
  esac
fi

# Acquire exclusive lock so concurrent runs don't collide
exec 9>"$LOCK_FILE" 2>/dev/null || exec 9>"/tmp/sectools-upgrade.lock"
if ! flock -n 9; then
  log "[WARN] Another sectools-upgrade instance is already running; skipping."
  exit 0
fi

export SECTOOLS_UPGRADE_ACTIVE=1
log "Starting sectools-upgrade for layers: ${LAYERS[*]}"
for layer in "${LAYERS[@]}"; do
  run_layer "$layer"
done

if [ "${#FAILED_LAYERS[@]}" -gt 0 ]; then
  log "Completed with warnings/failures (${#FAILED_LAYERS[@]}): ${FAILED_LAYERS[*]}"
  exit 1
else
  log "All requested upgrades completed cleanly!"
  exit 0
fi
