export PATH="$HOME/.local/bin:$PATH"

# Auto-launch Alpine OS Desktop (os-desktop) once on top-level interactive TTY login
_os_desktop_autostart() {
    case "$-" in
        *i*) ;;
        *) return 0 ;;
    esac
    [ -t 0 ] && [ -t 1 ] || return 0
    [ "${TERM:-dumb}" != "dumb" ] || return 0

    # Safety guards: never recurse inside os-desktop, tmux, subshells, or agent sessions
    [ -z "${OS_DESKTOP_ACTIVE:-}" ] || return 0
    [ -z "${OS_DESKTOP_STARTED:-}" ] || return 0
    [ -z "${TMUX:-}" ] || return 0
    [ -z "${STY:-}" ] || return 0
    [ -z "${NO_DESKTOP:-}" ] || return 0
    [ ! -f "$HOME/.no-desktop" ] || return 0
    [ "${SHLVL:-1}" -le 1 ] || return 0

    local AUTOSTART="1"
    local OS_DESKTOP_ARGS=""
    [ -f "$HOME/.config/os-desktop.conf" ] && . "$HOME/.config/os-desktop.conf"
    [ "$AUTOSTART" = "1" ] || return 0

    if command -v os-desktop >/dev/null 2>&1; then
        export OS_DESKTOP_STARTED=1
        # shellcheck disable=SC2086
        OS_DESKTOP_ACTIVE=1 os-desktop $OS_DESKTOP_ARGS
    fi
}
_os_desktop_autostart
unset -f _os_desktop_autostart

# Return to Alpine OS Desktop (os-desktop) from bash
tui() {
    if [ "${OS_DESKTOP_SUSPENDED:-}" = "1" ]; then
        exit 0
    fi
    if [ "${OS_DESKTOP_ACTIVE:-}" = "1" ] && [ -n "${OS_DESKTOP_PID:-}" ]; then
        kill -USR1 "$OS_DESKTOP_PID" 2>/dev/null && return 0
    fi
    if command -v os-desktop >/dev/null 2>&1; then
        OS_DESKTOP_ACTIVE=1 os-desktop --resume "$@"
    else
        echo "os-desktop not found in PATH" >&2
        return 1
    fi
}
alias back-tui='tui'
if [[ $- == *i* ]] && [ -t 0 ]; then
    bind -x '"\et": "tui"' 2>/dev/null || true
fi
