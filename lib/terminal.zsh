#!/usr/bin/env zsh

# Terminal escape code helpers for whizsh-key

# Initialize terminal capabilities
_wsk_terminal_init() {
    if [[ -n "$_WSK_TERMINAL_INITIALIZED" ]]; then
        return 0
    fi

    # Load terminfo if available
    if (( $+terminfo )); then
        _WSK_BOLD=$terminfo[bold]
        _WSK_RESET=$terminfo[sgr0]
    fi

    # Fallback to ANSI codes if terminfo not available
    [[ -z "$_WSK_BOLD" ]] && _WSK_BOLD=$'\e[1m'
    [[ -z "$_WSK_RESET" ]] && _WSK_RESET=$'\e[0m'

    # Hotkey color (cyan/bright blue)
    _WSK_COLOR_HOTKEY=$'\e[36m'

    _WSK_TERMINAL_INITIALIZED=1
}

# Save cursor position
_wsk_cursor_save() {
    print -n '\e[s'
}

# Restore cursor position
_wsk_cursor_restore() {
    print -n '\e[u'
}

# Move cursor down n lines
_wsk_cursor_move_down() {
    local n=${1:-1}
    print -n "\e[${n}B"
}

# Move cursor up n lines
_wsk_cursor_move_up() {
    local n=${1:-1}
    print -n "\e[${n}A"
}

# Clear current line
_wsk_clear_line() {
    print -n '\e[2K'
}

# Clear from cursor to end of line
_wsk_clear_to_eol() {
    print -n '\e[K'
}

# Print error message
_wsk_print_error() {
    local message="$1"
    print -n "\e[31m${message}\e[0m" >&2
}

# Print success message
_wsk_print_success() {
    local message="$1"
    print -n "\e[32m${message}\e[0m"
}
