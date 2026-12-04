#!/usr/bin/env bash
set -uo pipefail

BASE="/opt/sectools"
VENV_PY="$BASE/venv/bin/python3"
mkdir -p "$BASE" "$BASE/wordlists" "$BASE/bin"

FAILED=()

clone_or_update() {
  local repo="$1"
  local dest="$2"
  if [ -d "$dest/.git" ]; then
    echo "=== Updating $dest ==="
    git -C "$dest" pull --ff-only || true
  else
    echo "=== Cloning $repo -> $dest ==="
    if ! git clone --depth 1 "$repo" "$dest"; then
      echo "[FAIL] git clone $repo"
      FAILED+=("$repo")
      return 1
    fi
  fi
  return 0
}

# 1. Git-based CLI tools & heavy wordlists/collections
if clone_or_update "https://github.com/sqlmapproject/sqlmap.git" "$BASE/sqlmap"; then
  cat <<'EOF' > "$BASE/bin/sqlmap"
#!/bin/sh
exec /opt/sectools/venv/bin/python3 /opt/sectools/sqlmap/sqlmap.py "$@"
EOF
  chmod +x "$BASE/bin/sqlmap"
  sudo ln -sf "$BASE/bin/sqlmap" /usr/local/bin/sqlmap
fi

if clone_or_update "https://github.com/drwetter/testssl.sh.git" "$BASE/testssl.sh"; then
  chmod +x "$BASE/testssl.sh/testssl.sh"
  sudo ln -sf "$BASE/testssl.sh/testssl.sh" /usr/local/bin/testssl.sh
  sudo ln -sf "$BASE/testssl.sh/testssl.sh" /usr/local/bin/testssl
fi

if clone_or_update "https://gitlab.com/exploit-database/exploitdb.git" "$BASE/exploitdb"; then
  chmod +x "$BASE/exploitdb/searchsploit"
  sed 's|/opt/exploitdb|/opt/sectools/exploitdb|g' "$BASE/exploitdb/.searchsploit_rc" > "$BASE/exploitdb/.searchsploit_rc.local"
  cp "$BASE/exploitdb/.searchsploit_rc.local" "$HOME/.searchsploit_rc"
  sudo ln -sf "$BASE/exploitdb/searchsploit" /usr/local/bin/searchsploit
fi

if clone_or_update "https://github.com/urbanadventurer/WhatWeb.git" "$BASE/WhatWeb"; then
  chmod +x "$BASE/WhatWeb/whatweb"
  cat <<'EOF' > "$BASE/bin/whatweb"
#!/bin/sh
exec ruby /opt/sectools/WhatWeb/whatweb "$@"
EOF
  chmod +x "$BASE/bin/whatweb"
  sudo ln -sf "$BASE/bin/whatweb" /usr/local/bin/whatweb
fi

if clone_or_update "https://github.com/lgandx/Responder.git" "$BASE/Responder"; then
  cat <<'EOF' > "$BASE/bin/responder"
#!/bin/sh
exec /opt/sectools/venv/bin/python3 /opt/sectools/Responder/Responder.py "$@"
EOF
  chmod +x "$BASE/bin/responder"
  sudo ln -sf "$BASE/bin/responder" /usr/local/bin/responder
fi

if clone_or_update "https://github.com/cddmp/enum4linux-ng.git" "$BASE/enum4linux-ng"; then
  cat <<'EOF' > "$BASE/bin/enum4linux-ng"
#!/bin/sh
exec /opt/sectools/venv/bin/python3 /opt/sectools/enum4linux-ng/enum4linux-ng.py "$@"
EOF
  chmod +x "$BASE/bin/enum4linux-ng"
  sudo ln -sf "$BASE/bin/enum4linux-ng" /usr/local/bin/enum4linux-ng
fi

if clone_or_update "https://github.com/ticarpi/jwt_tool.git" "$BASE/jwt_tool"; then
  cat <<'EOF' > "$BASE/bin/jwt_tool"
#!/bin/sh
exec /opt/sectools/venv/bin/python3 /opt/sectools/jwt_tool/jwt_tool.py "$@"
EOF
  chmod +x "$BASE/bin/jwt_tool"
  sudo ln -sf "$BASE/bin/jwt_tool" /usr/local/bin/jwt_tool
fi

# Heavy wordlists & payload collections (Kali/Parrot standard paths)
clone_or_update "https://github.com/danielmiessler/SecLists.git" "$BASE/wordlists/SecLists" || true
clone_or_update "https://github.com/swisskyrepo/PayloadsAllTheThings.git" "$BASE/wordlists/PayloadsAllTheThings" || true
clone_or_update "https://github.com/peass-ng/PEASS-ng.git" "$BASE/PEASS-ng" || true

sudo mkdir -p /usr/share/wordlists
if [ -d "$BASE/wordlists/SecLists" ]; then
  sudo ln -sfn "$BASE/wordlists/SecLists" /usr/share/wordlists/seclists
  sudo ln -sfn "$BASE/wordlists/SecLists" /usr/share/seclists
fi
if [ -d "$BASE/wordlists/PayloadsAllTheThings" ]; then
  sudo ln -sfn "$BASE/wordlists/PayloadsAllTheThings" /usr/share/wordlists/payloadsallthethings
fi

# 2. Ruby CLI security gems (wpscan, evil-winrm, zsteg)
echo "=== Installing Ruby CLI gems (wpscan, evil-winrm, zsteg) ==="
for gem_pkg in wpscan evil-winrm zsteg; do
  echo "--- gem install $gem_pkg ---"
  if sudo gem install --no-document "$gem_pkg"; then
    echo "[OK] gem:$gem_pkg"
  else
    echo "[FAIL] gem:$gem_pkg"
    FAILED+=("gem:$gem_pkg")
  fi
done

# 3. Metasploit Framework (cloned & bundled into /opt/sectools/metasploit-framework)
if clone_or_update "https://github.com/rapid7/metasploit-framework.git" "$BASE/metasploit-framework"; then
  echo "=== Bundling Metasploit Framework dependencies ==="
  (
    cd "$BASE/metasploit-framework"
    bundle config set --local path vendor/bundle
    bundle config set --local without 'development test coverage'
    bundle config set --local build.nokogiri --use-system-libraries
    if bundle install --jobs=2 --retry=3; then
      echo "[OK] metasploit-framework bundle install"
    else
      echo "[FAIL] metasploit-framework bundle install"
      exit 1
    fi
  ) || FAILED+=("metasploit-bundle")

  for msf_cmd in msfconsole msfvenom msfdb msfrpcd msfrpc; do
    if [ -f "$BASE/metasploit-framework/$msf_cmd" ]; then
      cat <<EOF > "$BASE/bin/$msf_cmd"
#!/bin/sh
export BUNDLE_GEMFILE=/opt/sectools/metasploit-framework/Gemfile
exec bundle exec /opt/sectools/metasploit-framework/$msf_cmd "\$@"
EOF
      chmod +x "$BASE/bin/$msf_cmd"
      sudo ln -sf "$BASE/bin/$msf_cmd" "/usr/local/bin/$msf_cmd"
    fi
  done
fi

echo "=== Ruby & Git heavy extras summary ==="
if [ "${#FAILED[@]}" -gt 0 ]; then
  echo "FAILED (${#FAILED[@]}): ${FAILED[*]}"
else
  echo "ALL RUBY & GIT HEAVY EXTRAS INSTALLED SUCCESSFULLY!"
fi
