#!/usr/bin/env bash
# Real-time file creation/entry scanner with premature-termination watchdog
# Uses inotifywait + ClamAV + rkhunter + chkrootkit (+ optional Trivy)
#
# Usage:
#   sudo file-watch-scanner                          # Watch all OS dirs continuously
#   sudo file-watch-scanner --watch /tmp /home       # Watch custom directories
#   sudo file-watch-scanner --once /path/to/file     # Scan a single file immediately
#   sudo file-watch-scanner --status                 # Check daemon & utility health

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/scanner.conf"
ONCE_FILE=""
CLI_WATCH_DIRS=()
FORCE_ROOTKIT=0
ACTION="watch"

usage() {
    cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Options:
  --config FILE       Path to scanner.conf (default: ${CONFIG_FILE})
  --watch DIR [...]   Override directories to watch (repeatable)
  --once FILE         Scan a single file immediately with all scanners and exit
  --status            Check whether the watcher daemon and utilities are healthy
  --force-rootkit     Ignore ROOTKIT_COOLDOWN for rootkit sweeps
  -h, --help          Show this help message
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --config)
            CONFIG_FILE="$2"
            shift 2
            ;;
        --watch)
            shift
            while [ $# -gt 0 ] && [[ "$1" != --* ]]; do
                CLI_WATCH_DIRS+=("$1")
                shift
            done
            ;;
        --once)
            ONCE_FILE="$2"
            ACTION="once"
            shift 2
            ;;
        --status)
            ACTION="status"
            shift
            ;;
        --force-rootkit)
            FORCE_ROOTKIT=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
done

# Defaults (overridden by scanner.conf if present)
WATCH_DIRS="/home /tmp /var /etc /bin /sbin /usr /lib /opt /srv /media /root"
EXCLUDE_REGEX='(/var/log/|/var/lib/(clamav|rkhunter|aide)/|/var/quarantine/|/\.git/|/\.gemini/|/tmp/file-watch-scanner\.|/var/run/file-watch-scanner\.pid$)'
LOG_FILE="/var/log/file-watch-scanner.log"
PID_FILE="/var/run/file-watch-scanner.pid"
QUARANTINE_DIR="/var/quarantine"
QUARANTINE_ON_MATCH=1
ROOTKIT_COOLDOWN=0
WATCHER_RESTART_DELAY=2
ENABLE_CLAMAV=1
ENABLE_RKHUNTER=1
ENABLE_CHKROOTKIT=1
ENABLE_TRIVY=0
CHKROOTKIT_TESTS="aliens asp bindshell rexedcs sniffer w55808 scalper slapper"

if [ -f "$CONFIG_FILE" ]; then
    # shellcheck disable=SC1090
    source "$CONFIG_FILE"
fi

if [ ${#CLI_WATCH_DIRS[@]} -gt 0 ]; then
    WATCH_DIRS="${CLI_WATCH_DIRS[*]}"
fi

LOCK_DIR="/tmp/file-watch-scanner.rootkit.lock"
PENDING_FILE="/tmp/file-watch-scanner.rootkit.pending"
LAST_ROOTKIT_FILE="/tmp/file-watch-scanner.last_rootkit"
INOTIFY_PID_FILE="/tmp/file-watch-scanner.inotify.pid"
STOP_REQUESTED=0
INOTIFY_PID=""

mkdir -p "$(dirname "$LOG_FILE")" "$(dirname "$PID_FILE")" "$QUARANTINE_DIR" 2>/dev/null || true
chmod 700 "$QUARANTINE_DIR" 2>/dev/null || true

log() {
    local level="$1"
    shift
    local msg
    msg="[$(date -u '+%Y-%m-%dT%H:%M:%SZ')] [$level] $*"
    echo "$msg"
    echo "$msg" >> "$LOG_FILE" 2>/dev/null || true
}

describe_exit_code() {
    local rc="$1"
    if [ "$rc" -ge 128 ]; then
        local sig=$((rc - 128))
        echo "exit ${rc} (terminated by signal ${sig})"
    else
        echo "exit ${rc}"
    fi
}

check_status() {
    local healthy=0
    if [ -f "$PID_FILE" ]; then
        local pid
        pid="$(cat "$PID_FILE" 2>/dev/null || true)"
        if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
            echo "file-watch-scanner daemon: RUNNING (PID ${pid})"
        else
            echo "file-watch-scanner daemon: DEAD / PREMATURELY TERMINATED (stale PID ${pid:-none})"
            healthy=1
        fi
    else
        echo "file-watch-scanner daemon: NOT RUNNING"
        healthy=1
    fi

    if [ -f "$INOTIFY_PID_FILE" ]; then
        local ipid
        ipid="$(cat "$INOTIFY_PID_FILE" 2>/dev/null || true)"
        if [ -n "$ipid" ] && kill -0 "$ipid" 2>/dev/null; then
            echo "inotifywait backend:       RUNNING (PID ${ipid})"
        else
            echo "inotifywait backend:       DEAD / PREMATURELY TERMINATED (stale PID ${ipid:-none})"
            healthy=1
        fi
    else
        echo "inotifywait backend:       NOT RUNNING"
    fi

    if [ -d "$LOCK_DIR" ]; then
        local rpid
        rpid="$(cat "$LOCK_DIR/pid" 2>/dev/null || true)"
        if [ -n "$rpid" ] && kill -0 "$rpid" 2>/dev/null; then
            echo "rootkit sweep worker:      RUNNING (PID ${rpid})"
        else
            echo "rootkit sweep worker:      STALE LOCK (worker PID ${rpid:-unknown} terminated prematurely)"
            healthy=1
        fi
    else
        echo "rootkit sweep worker:      IDLE"
    fi

    return $healthy
}

if [ "$ACTION" = "status" ]; then
    check_status
    exit $?
fi

quarantine_file() {
    local filepath="$1"
    local reason="$2"
    if [ "${QUARANTINE_ON_MATCH}" -ne 1 ] || [ ! -f "$filepath" ]; then
        return 0
    fi
    local ts base dest
    ts="$(date -u '+%Y%m%dT%H%M%SZ')"
    base="$(basename "$filepath")"
    dest="${QUARANTINE_DIR}/${ts}_${base}"
    if mv -f "$filepath" "$dest" 2>/dev/null; then
        chmod 000 "$dest" 2>/dev/null || true
        log "QUARANTINE" "Moved '${filepath}' -> '${dest}' (reason: ${reason})"
    else
        log "ERROR" "Failed to quarantine '${filepath}'"
    fi
}

scan_clamav() {
    local filepath="$1"
    [ "${ENABLE_CLAMAV}" -eq 1 ] || return 0
    [ -f "$filepath" ] || return 0

    local output rc
    if command -v clamdscan >/dev/null 2>&1 && [ -S /run/clamav/clamd.sock ]; then
        output="$(clamdscan --no-summary --infected "$filepath" 2>&1)"
        rc=$?
    elif command -v clamscan >/dev/null 2>&1; then
        output="$(clamscan --no-summary --infected "$filepath" 2>&1)"
        rc=$?
    else
        log "WARN" "ClamAV not found; skipping malware scan for '${filepath}'"
        return 0
    fi

    if [ $rc -eq 0 ]; then
        log "CLEAN" "[ClamAV] '${filepath}' — no malware found"
        return 0
    elif [ $rc -eq 1 ]; then
        log "ALERT" "[ClamAV] MALWARE DETECTED in '${filepath}': ${output}"
        quarantine_file "$filepath" "ClamAV: ${output}"
        return 1
    elif [ $rc -ge 128 ]; then
        log "ERROR" "[ClamAV] Premature termination on '${filepath}': $(describe_exit_code "$rc") — ${output}"
        return "$rc"
    else
        log "WARN" "[ClamAV] Scanner error ($(describe_exit_code "$rc")) on '${filepath}': ${output}"
        return "$rc"
    fi
}

scan_trivy() {
    local filepath="$1"
    [ "${ENABLE_TRIVY}" -eq 1 ] || return 0
    [ -f "$filepath" ] || return 0
    command -v trivy >/dev/null 2>&1 || return 0

    local output rc
    output="$(trivy fs --scanners vuln,secret --quiet --exit-code 1 "$filepath" 2>&1)"
    rc=$?
    if [ $rc -eq 0 ]; then
        log "CLEAN" "[Trivy] '${filepath}' — no vulnerabilities/secrets detected"
    elif [ $rc -eq 1 ]; then
        log "ALERT" "[Trivy] Findings in '${filepath}': ${output}"
    elif [ $rc -ge 128 ]; then
        log "ERROR" "[Trivy] Premature termination on '${filepath}': $(describe_exit_code "$rc")"
    fi
}

acquire_rootkit_lock() {
    if mkdir "$LOCK_DIR" 2>/dev/null; then
        return 0
    fi
    # Check if existing lock belongs to a dead/prematurely-terminated worker
    local old_pid
    old_pid="$(cat "$LOCK_DIR/pid" 2>/dev/null || true)"
    if [ -n "$old_pid" ] && ! kill -0 "$old_pid" 2>/dev/null; then
        log "WARN" "[Rootkit] Detected prematurely terminated worker (PID ${old_pid}); reclaiming stale lock"
        rm -rf "$LOCK_DIR" 2>/dev/null || true
        if mkdir "$LOCK_DIR" 2>/dev/null; then
            return 0
        fi
    fi
    return 1
}

execute_one_rootkit_sweep() {
    local trigger_file="$1"
    date +%s > "$LAST_ROOTKIT_FILE"

    # 1. Rootkit Hunter (targeted rootkits + malware checks)
    if [ "${ENABLE_RKHUNTER}" -eq 1 ] && command -v rkhunter >/dev/null 2>&1; then
        log "INFO" "[rkhunter] Starting rootkit/malware sweep (triggered by '${trigger_file}')"
        local rk_out rk_rc
        rk_out="$(rkhunter --check --enable rootkits,malware --skip-keypress --nocolors --report-warnings-only 2>&1)"
        rk_rc=$?
        if [ $rk_rc -ge 128 ]; then
            log "ERROR" "[rkhunter] Terminated prematurely: $(describe_exit_code "$rk_rc")"
        else
            # Filter known Alpine BusyBox (/bin/login -> busybox) & Android/proot /proc/modules warnings
            local filtered_rk
            filtered_rk="$(echo "$rk_out" | grep -vE \
                "Found string 'sendmail' in file '/bin/login'|Checking for possible rootkit strings|The modules file '/proc/modules' is missing|The kernel modules directory '/lib/modules' is missing|^$" \
                || true)"
            if [ -z "$filtered_rk" ] && [ $rk_rc -le 1 ]; then
                log "CLEAN" "[rkhunter] Rootkit/malware sweep clean (trigger: '${trigger_file}')"
            else
                log "ALERT" "[rkhunter] Warnings detected ($(describe_exit_code "$rk_rc")): ${filtered_rk}"
            fi
        fi
    fi

    # 2. chkrootkit (excluding 'lkm' which hangs under proot)
    if [ "${ENABLE_CHKROOTKIT}" -eq 1 ] && command -v chkrootkit >/dev/null 2>&1; then
        log "INFO" "[chkrootkit] Starting rootkit sweep (triggered by '${trigger_file}')"
        local chk_out chk_rc chk_hits
        # shellcheck disable=SC2086
        chk_out="$(chkrootkit -q ${CHKROOTKIT_TESTS} 2>/dev/null)"
        chk_rc=$?
        if [ $chk_rc -ge 128 ]; then
            log "ERROR" "[chkrootkit] Terminated prematurely: $(describe_exit_code "$chk_rc")"
        else
            chk_hits="$(echo "$chk_out" | grep -E "INFECTED|Warning:|Possible" || true)"
            if [ -z "$chk_hits" ]; then
                log "CLEAN" "[chkrootkit] Rootkit sweep clean (trigger: '${trigger_file}')"
            else
                log "ALERT" "[chkrootkit] Potential threats found: ${chk_hits}"
            fi
        fi
    fi
}

run_rootkit_sweeps() {
    local trigger_file="$1"
    local now last_run=0
    now="$(date +%s)"

    if [ "${FORCE_ROOTKIT}" -ne 1 ] && [ "${ROOTKIT_COOLDOWN}" -gt 0 ] && [ -f "$LAST_ROOTKIT_FILE" ]; then
        last_run="$(cat "$LAST_ROOTKIT_FILE" 2>/dev/null || echo 0)"
        if [ $((now - last_run)) -lt "${ROOTKIT_COOLDOWN}" ]; then
            log "INFO" "[Rootkit] Skipping sweep for '${trigger_file}' (cooldown ${ROOTKIT_COOLDOWN}s active)"
            return 0
        fi
    fi

    if ! acquire_rootkit_lock; then
        # Queue a follow-up sweep so files created mid-sweep are never skipped
        echo "$trigger_file" > "$PENDING_FILE"
        log "INFO" "[Rootkit] Sweep already active; queued follow-up sweep for '${trigger_file}'"
        return 0
    fi

    (
        echo "${BASHPID}" > "$LOCK_DIR/pid"
        trap 'rm -rf "$LOCK_DIR" 2>/dev/null || true' EXIT

        execute_one_rootkit_sweep "$trigger_file"

        # If any new files arrived during the sweep, run one coalesced follow-up sweep
        while [ -f "$PENDING_FILE" ]; do
            local next_trigger
            next_trigger="$(cat "$PENDING_FILE" 2>/dev/null || echo "queued-file")"
            rm -f "$PENDING_FILE"
            log "INFO" "[Rootkit] Running queued follow-up sweep (latest trigger: '${next_trigger}')"
            execute_one_rootkit_sweep "$next_trigger"
        done
    )
}

LAST_SCANNED_FILE=""
LAST_SCANNED_SIG=""

scan_file() {
    local filepath="$1"
    local event="${2:-MANUAL}"

    # Ignore non-regular files (directories, sockets, deleted temp files)
    if [ ! -f "$filepath" ]; then
        return 0
    fi

    # Double-check exclusions
    if echo "$filepath" | grep -qE "$EXCLUDE_REGEX"; then
        return 0
    fi

    # Brief pause on CREATE so fast writers flush content before scanning
    if [ "$event" = "CREATE" ]; then
        sleep 0.2
        [ -f "$filepath" ] || return 0
    fi

    # Deduplicate back-to-back CREATE + CLOSE_WRITE on the same unchanged file
    local file_sig
    file_sig="$(stat -c '%Y:%s' "$filepath" 2>/dev/null || echo "")"
    if [ -n "$file_sig" ] && [ "$filepath" = "$LAST_SCANNED_FILE" ] && [ "$file_sig" = "$LAST_SCANNED_SIG" ]; then
        return 0
    fi

    LAST_SCANNED_FILE="$filepath"
    LAST_SCANNED_SIG="$file_sig"

    log "EVENT" "${event} detected: '${filepath}'"

    # Per-file malware scan (immediate)
    scan_clamav "$filepath"
    scan_trivy "$filepath"

    # System-wide rootkit checks (serialized + pending-rescan queue)
    if [ "${ENABLE_RKHUNTER}" -eq 1 ] || [ "${ENABLE_CHKROOTKIT}" -eq 1 ]; then
        if [ "$ACTION" = "once" ]; then
            run_rootkit_sweeps "$filepath"
        else
            run_rootkit_sweeps "$filepath" &
        fi
    fi
}

# Single-file mode (--once)
if [ "$ACTION" = "once" ]; then
    if [ ! -f "$ONCE_FILE" ]; then
        echo "Error: file not found: $ONCE_FILE" >&2
        exit 1
    fi
    scan_file "$ONCE_FILE" "ONCE"
    exit 0
fi

# Continuous watch mode with premature-termination supervisor
if ! command -v inotifywait >/dev/null 2>&1; then
    echo "Error: inotifywait not installed. Run: sudo apk add inotify-tools" >&2
    exit 1
fi

VALID_DIRS=()
for d in $WATCH_DIRS; do
    if [ -d "$d" ]; then
        VALID_DIRS+=("$d")
    fi
done

if [ ${#VALID_DIRS[@]} -eq 0 ]; then
    echo "Error: no valid directories to watch." >&2
    exit 1
fi

cleanup() {
    STOP_REQUESTED=1
    log "INFO" "Stopping file-watch-scanner (PID $$)"
    if [ -n "${INOTIFY_PID}" ] && kill -0 "${INOTIFY_PID}" 2>/dev/null; then
        kill "${INOTIFY_PID}" 2>/dev/null || true
    fi
    rm -f "$PID_FILE" "$INOTIFY_PID_FILE" "$PENDING_FILE"
    exit 0
}
trap cleanup INT TERM

echo "$$" > "$PID_FILE"
log "INFO" "Starting file-watch-scanner (PID $$)"
log "INFO" "Watching directories: ${VALID_DIRS[*]}"
log "INFO" "Scanners enabled: ClamAV=${ENABLE_CLAMAV}, rkhunter=${ENABLE_RKHUNTER}, chkrootkit=${ENABLE_CHKROOTKIT}, Trivy=${ENABLE_TRIVY} (rootkit cooldown=${ROOTKIT_COOLDOWN}s)"

# Supervisor loop: automatically detects and recovers if inotifywait terminates prematurely
while [ "$STOP_REQUESTED" -eq 0 ]; do
    exec 3< <(
        inotifywait -m -r -q \
            -e create -e close_write -e moved_to \
            --exclude "$EXCLUDE_REGEX" \
            --format '%e|%w%f' \
            "${VALID_DIRS[@]}" 2>>"$LOG_FILE"
    )
    INOTIFY_PID=$!
    echo "$INOTIFY_PID" > "$INOTIFY_PID_FILE"
    log "INFO" "inotifywait active (PID ${INOTIFY_PID})"

    while IFS='|' read -r event filepath <&3; do
        scan_file "$filepath" "$event"
    done

    exec 3<&-
    wait "$INOTIFY_PID"
    INOTIFY_RC=$?
    rm -f "$INOTIFY_PID_FILE"

    if [ "$STOP_REQUESTED" -eq 1 ]; then
        break
    fi

    log "CRITICAL" "inotifywait (PID ${INOTIFY_PID}) terminated prematurely: $(describe_exit_code "$INOTIFY_RC"). Restarting in ${WATCHER_RESTART_DELAY}s..."
    sleep "${WATCHER_RESTART_DELAY}"
done
