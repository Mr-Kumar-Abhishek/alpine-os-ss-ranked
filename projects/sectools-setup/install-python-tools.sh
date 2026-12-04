#!/usr/bin/env bash
set -uo pipefail

VENV="/opt/sectools/venv"
mkdir -p /opt/sectools

if [ ! -d "$VENV" ]; then
  python3 -m venv --system-site-packages "$VENV"
fi

"$VENV/bin/pip" install --upgrade pip setuptools wheel

# Install Python-based Kali/Parrot CLI security tools individually so one failure doesn't stop the rest
PY_PKGS=(
  "impacket"
  "dirsearch"
  "wafw00f"
  "arjun"
  "commix"
  "sherlock-project"
  "fierce"
  "bandit"
  "volatility3"
  "bloodhound"
  "certipy-ad"
  "coercer"
  "hashid"
  "name-that-hash"
  "uro"
  "holehe"
  "sslyze"
  "wfuzz"
  "git+https://github.com/laramies/theHarvester.git"
  "git+https://github.com/Pennyw0rth/NetExec.git"
  "pycryptodomex"
  "termcolor"
  "cprint"
  "ldap3"
  "smbprotocol"
  "impacket"
)

FAILED=()
for pkg in "${PY_PKGS[@]}"; do
  echo "=== Installing Python tool: $pkg ==="
  if "$VENV/bin/pip" install --no-cache-dir "$pkg"; then
    echo "[OK] $pkg"
  else
    echo "[FAIL] $pkg"
    FAILED+=("$pkg")
  fi
done

echo "=== Symlinking Python CLI tools into /usr/local/bin ==="
SKIP_RE='^(python|python3|python3\.[0-9]+|pip|pip3|pip3\.[0-9]+|wheel|activate.*|httpx|pytest|normalizer|pygmentize|markdown-it|chardetect|dotenv|tqdm|tabulate|wsdump|distro|f2py|numpy-config)$'

for bin in "$VENV/bin"/*; do
  [ -x "$bin" ] && [ -f "$bin" ] || continue
  name="$(basename "$bin")"
  if echo "$name" | grep -qE "$SKIP_RE"; then
    continue
  fi
  # Don't clobber existing system binaries or Go binaries in /usr/local/bin
  if [ -e "/usr/local/bin/$name" ] && [ ! -L "/usr/local/bin/$name" ]; then
    continue
  fi
  if [ -L "/usr/local/bin/$name" ]; then
    target="$(readlink "/usr/local/bin/$name")"
    case "$target" in
      /opt/sectools/go/bin/*) continue ;;
    esac
  fi
  sudo ln -sf "$bin" "/usr/local/bin/$name"
  echo "  linked: /usr/local/bin/$name -> $bin"
done

echo "=== Python tools summary ==="
if [ "${#FAILED[@]}" -gt 0 ]; then
  echo "FAILED (${#FAILED[@]}): ${FAILED[*]}"
else
  echo "ALL PYTHON TOOLS INSTALLED SUCCESSFULLY!"
fi
