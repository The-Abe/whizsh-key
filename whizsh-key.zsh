#!/usr/bin/env zsh

# whizsh-key - Hierarchical menu system for zsh
# Main entry point

# Get plugin directory
_WSK_PLUGIN_DIR="${0:A:h}"

# Source all library files
source "${_WSK_PLUGIN_DIR}/lib/dsl-parser.zsh"
source "${_WSK_PLUGIN_DIR}/lib/config.zsh"
source "${_WSK_PLUGIN_DIR}/lib/menu.zsh"
source "${_WSK_PLUGIN_DIR}/lib/keyhandler.zsh"

# Initialize plugin
_wsk_init() {
    # Load and validate config
    if ! _wsk_load_config; then
        print "whizsh-key: plugin not loaded due to config errors" >&2
        return 1
    fi

    # Register ZLE widget
    zle -N whizsh-key-space _wsk_space_widget

    # Register menu handler widgets
    zle -N _wsk_menu_key_handler _wsk_menu_key_widget
    zle -N _wsk_menu_backspace_handler _wsk_menu_backspace_widget
    zle -N _wsk_menu_escape_handler _wsk_menu_escape_widget
    zle -N _wsk_menu_space_handler _wsk_menu_space_widget
    zle -N _wsk_menu_other_handler _wsk_menu_other_widget

    # Initialize menu keymap
    _wsk_init_menu_keymap

    # Bind space key
    bindkey ' ' whizsh-key-space

    # Mark as initialized
    _WSK_INITIALIZED=1

    return 0
}

# Space key widget
_wsk_space_widget() {
    # Check if buffer is empty or only whitespace
    if [[ -n "${BUFFER// /}" ]]; then
        # Buffer has content, insert space normally
        zle self-insert
        return 0
    fi

    _wsk_handle_menu_mode
}

# Initialize the plugin
_wsk_init
