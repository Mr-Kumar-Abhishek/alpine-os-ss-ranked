#!/usr/bin/env bash
set -uo pipefail

export GOPATH="/opt/sectools/go"
export GOBIN="/opt/sectools/go/bin"
export GOCACHE="/tmp/go-build-cache"
mkdir -p "$GOBIN" "$GOCACHE"

TMPDIR="/tmp/sectools-dl"
rm -rf "$TMPDIR" && mkdir -p "$TMPDIR"

FAILED=()

# Check if a binary is static or musl-compatible (not glibc-only)
is_alpine_runnable() {
  local bin="$1"
  [ -f "$bin" ] || return 1
  chmod +x "$bin"
  if readelf -l "$bin" 2>/dev/null | grep -q 'ld-linux-aarch64'; then
    return 1
  fi
  return 0
}

install_gh_release() {
  local repo="$1"
  local bin_name="$2"
  local pattern="$3"

  if [ -x "$GOBIN/$bin_name" ] && is_alpine_runnable "$GOBIN/$bin_name"; then
    echo "[SKIP] $bin_name already installed in $GOBIN"
    return 0
  fi

  echo "=== Fetching latest GitHub release: $repo ($bin_name) ==="
  local url
  url="$(curl -fsSL -H 'Accept: application/vnd.github+json' "https://api.github.com/repos/${repo}/releases/latest" \
    | jq -r '.assets[].browser_download_url' \
    | grep -iE "$pattern" \
    | grep -ivE '(\.sha256|\.sig|\.asc|\.sbom|\.deb|\.rpm|\.apk|\.msi|\.exe|\.dmg|darwin|windows|freebsd|openbsd|netbsd|checksum)' \
    | head -n 1)"

  if [ -z "$url" ]; then
    echo "[MISS] No matching arm64 release asset for $repo"
    return 1
  fi

  echo "  Downloading: $url"
  local work="$TMPDIR/$bin_name"
  rm -rf "$work" && mkdir -p "$work"
  local fname="$work/$(basename "$url")"
  if ! curl -fsSL -o "$fname" "$url"; then
    echo "[FAIL] Download failed: $url"
    return 1
  fi

  case "$fname" in
    *.tar.gz|*.tgz)
      tar -xzf "$fname" -C "$work"
      ;;
    *.tar.xz)
      tar -xJf "$fname" -C "$work"
      ;;
    *.tar.bz2)
      tar -xjf "$fname" -C "$work"
      ;;
    *.zip)
      unzip -qo "$fname" -d "$work"
      ;;
    *.gz)
      gunzip -f "$fname"
      ;;
  esac

  local found=""
  found="$(find "$work" -type f \( -name "$bin_name" -o -name "${bin_name}_*" -o -name "${bin_name}-*" \) ! -name "*.tar*" ! -name "*.zip" ! -name "*.gz" ! -name "*.md" ! -name "*.txt" ! -name "LICENSE*" | head -n 1)"
  if [ -z "$found" ]; then
    # Fallback: largest ELF binary in $work
    found="$(find "$work" -type f -exec sh -c 'file "$1" | grep -q ELF && echo "$1"' _ {} \; | head -n 1)"
  fi

  if [ -z "$found" ]; then
    echo "[FAIL] Could not locate extracted binary for $bin_name"
    return 1
  fi

  if ! is_alpine_runnable "$found"; then
    echo "[WARN] Release binary for $bin_name requires glibc; will fallback"
    return 1
  fi

  cp "$found" "$GOBIN/$bin_name"
  chmod 755 "$GOBIN/$bin_name"
  echo "[OK] Installed prebuilt $bin_name -> $GOBIN/$bin_name"
  return 0
}

# 1. Heavy Go & Rust tools via prebuilt static Linux arm64 releases (fast!)
install_gh_release "OJ/gobuster" "gobuster" "linux.*(arm64|aarch64)" || FAILED+=("gobuster")
install_gh_release "projectdiscovery/subfinder" "subfinder" "linux.*arm64" || FAILED+=("subfinder")
install_gh_release "projectdiscovery/httpx" "httpx" "linux.*arm64" || FAILED+=("httpx")
install_gh_release "projectdiscovery/nuclei" "nuclei" "linux.*arm64" || FAILED+=("nuclei")
install_gh_release "projectdiscovery/katana" "katana" "linux.*arm64" || FAILED+=("katana")
install_gh_release "projectdiscovery/dnsx" "dnsx" "linux.*arm64" || FAILED+=("dnsx")
install_gh_release "projectdiscovery/naabu" "naabu" "linux.*arm64" || FAILED+=("naabu")
install_gh_release "projectdiscovery/interactsh" "interactsh-client" "interactsh-client.*linux.*arm64" || FAILED+=("interactsh-client")
install_gh_release "hahwul/dalfox" "dalfox" "linux.*arm64" || FAILED+=("dalfox")
install_gh_release "jpillora/chisel" "chisel" "linux_arm64" || FAILED+=("chisel")
install_gh_release "gitleaks/gitleaks" "gitleaks" "linux_arm64" || FAILED+=("gitleaks")
install_gh_release "trufflesecurity/trufflehog" "trufflehog" "linux_arm64" || FAILED+=("trufflehog")
install_gh_release "lc/gau" "gau" "linux_arm64" || FAILED+=("gau")
install_gh_release "ropnop/kerbrute" "kerbrute" "linux_arm64" || FAILED+=("kerbrute")
install_gh_release "owasp-amass/amass" "amass" "linux_arm64" || FAILED+=("amass")
install_gh_release "epi052/feroxbuster" "feroxbuster" "aarch64.*linux.*(musl|feroxbuster)" || FAILED+=("feroxbuster")
install_gh_release "bee-san/RustScan" "rustscan" "(aarch64|arm64).*linux" || FAILED+=("rustscan")

# 2. Small single-file Go recon tools (compile in seconds with CGO_ENABLED=0)
SMALL_GO_TOOLS=(
  "github.com/tomnomnom/assetfinder@latest"
  "github.com/tomnomnom/waybackurls@latest"
  "github.com/tomnomnom/httprobe@latest"
  "github.com/tomnomnom/anew@latest"
  "github.com/tomnomnom/qsreplace@latest"
  "github.com/tomnomnom/gf@latest"
  "github.com/hakluke/hakrawler@latest"
)

for pkg in "${SMALL_GO_TOOLS[@]}"; do
  echo "=== go install (small): $pkg ==="
  if CGO_ENABLED=0 go install "$pkg"; then
    echo "[OK] $pkg"
  else
    echo "[FAIL] $pkg"
    FAILED+=("$pkg")
  fi
done

echo "=== Symlinking binaries into /usr/local/bin ==="
for bin in "$GOBIN"/*; do
  [ -x "$bin" ] || continue
  name="$(basename "$bin")"
  sudo ln -sf "$bin" "/usr/local/bin/$name"
  echo "  linked: /usr/local/bin/$name -> $bin"
done

rm -rf "$TMPDIR" "$GOCACHE" "$GOPATH/pkg"

echo "=== Go/Rust prebuilt & small tools summary ==="
ls -1 "$GOBIN"
if [ "${#FAILED[@]}" -gt 0 ]; then
  echo "NEEDS FALLBACK (${#FAILED[@]}): ${FAILED[*]}"
else
  echo "ALL GO/RUST TOOLS INSTALLED SUCCESSFULLY!"
fi
