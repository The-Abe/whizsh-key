#!/usr/bin/env zsh

# Keystroke handling and navigation for whizsh-key

# Navigation stack
typeset -ga _WSK_NAV_STACK

# Process a key press
# Usage: _wsk_process_key <key>
# Returns: 0 if submenu shown or invalid key, 1 if command was inserted
_wsk_process_key() {
    local key="$1"
    local current_path="${_WSK_NAV_STACK[-1]}"

    # Try to get item with this key
    if ! _wsk_get_item "$current_path" "$key"; then
        return 0
    fi

    # Check if item has command (leaf node)
    if [[ -n "$_WSK_ITEM_COMMAND" ]]; then
        # Clear menu first, then insert command
        _wsk_clear_menu
        _wsk_insert_command "$_WSK_ITEM_COMMAND"
        return 1
    fi

    # Check if item has children (branch node)
    if [[ -n "$_WSK_ITEM_CHILDREN" ]]; then
        # Clear menu first, then navigate to submenu
        _wsk_clear_menu
        _wsk_navigate_to_submenu "${current_path}.${key}"
        return 0
    fi

    return 0
}

# Navigate to submenu
# Usage: _wsk_navigate_to_submenu <path>
_wsk_navigate_to_submenu() {
    local path="$1"

    # Push to navigation stack
    _WSK_NAV_STACK+=("$path")

    # Render new menu
    _wsk_render_menu "$path"
}

# Navigate to parent menu
# Usage: _wsk_navigate_to_parent
# Returns: 0 if navigated, 1 if already at root
_wsk_navigate_to_parent() {
    # Check if at root
    if (( ${#_WSK_NAV_STACK} <= 1 )); then
        return 1
    fi

    # Clear menu first
    _wsk_clear_menu

    # Pop from navigation stack
    _WSK_NAV_STACK=("${_WSK_NAV_STACK[@]:0:-1}")

    # Render parent menu
    local current_path="${_WSK_NAV_STACK[-1]}"
    _wsk_render_menu "$current_path"

    return 0
}

# Insert command into buffer with cursor positioning
# Usage: _wsk_insert_command <command>
_wsk_insert_command() {
    local cmd="$1"
    local cursor_pos

    # Check for {cursor} placeholder
    if [[ "$cmd" == *"{cursor}"* ]]; then
        # Find position of first {cursor}
        local before="${cmd%%\{cursor\}*}"
        cursor_pos=$(( ${#BUFFER} + ${#before} ))

        # Remove all {cursor} placeholders
        cmd="${cmd//\{cursor\}/}"
    else
        # Default to end of inserted command
        cursor_pos=$(( ${#BUFFER} + ${#cmd} ))
    fi

    # Insert command into buffer
    BUFFER+="$cmd"

    # Set cursor position
    CURSOR=$cursor_pos
}

# Close menu and cleanup
# Usage: _wsk_close_menu
_wsk_close_menu() {
    # Clear the menu from display
    _wsk_clear_menu
}

# Widget for handling alphanumeric keys in menu
_wsk_menu_key_widget() {
    local key="$KEYS"

    # Handle valid hotkey
    if [[ "$key" =~ [0-9a-zA-Z] ]]; then
        _wsk_process_key "$key"
        local result=$?
        if [[ $result -eq 1 ]]; then
            # Command was inserted, exit menu mode
            _WSK_MENU_DONE=1
            zle send-break
        else
            # Submenu was navigated, re-render menu
            _wsk_render_menu "${_WSK_NAV_STACK[-1]}"
        fi
        return 0
    fi

    # Invalid key - silently ignore, re-render menu
    _wsk_render_menu "${_WSK_NAV_STACK[-1]}"
    return 0
}

# Widget for handling backspace in menu
_wsk_menu_backspace_widget() {
    if ! _wsk_navigate_to_parent; then
        # At root, clear menu and exit
        _wsk_clear_menu
        _WSK_MENU_DONE=1
        zle send-break
    else
        # Navigated to parent, menu was already rendered
        :
    fi
    return 0
}

# Widget for handling escape in menu
_wsk_menu_escape_widget() {
    _wsk_clear_menu
    _WSK_MENU_DONE=1
    zle send-break
    return 0
}

# Widget for handling space in menu
_wsk_menu_space_widget() {
    _wsk_clear_menu
    BUFFER+=" "
    CURSOR=$(( CURSOR + 1 ))
    _WSK_MENU_DONE=1
    zle send-break
    return 0
}

# Widget for handling other keys (silently ignore)
_wsk_menu_other_widget() {
    # Silently ignore - re-render menu
    _wsk_render_menu "${_WSK_NAV_STACK[-1]}"
    return 0
}

# Initialize the menu keymap
_wsk_init_menu_keymap() {
    # Create the menu keymap
    bindkey -N whizsh-menu 2>/dev/null

    # Bind alphanumeric keys
    local char
    for char in {a..z} {A..Z} {0..9}; do
        bindkey -M whizsh-menu "$char" _wsk_menu_key_handler
    done

    # Bind special keys
    bindkey -M whizsh-menu '^?' _wsk_menu_backspace_handler   # backspace
    bindkey -M whizsh-menu '^H' _wsk_menu_backspace_handler   # backspace (alternate)
    bindkey -M whizsh-menu '^[' _wsk_menu_escape_handler      # escape

    # Bind other common keys to silently ignore
    bindkey -M whizsh-menu '^M' _wsk_menu_other_handler       # enter
    bindkey -M whizsh-menu '^J' _wsk_menu_other_handler       # enter (alternate)
    bindkey -M whizsh-menu ' ' _wsk_menu_space_handler        # space
    bindkey -M whizsh-menu '^I' _wsk_menu_other_handler       # tab

    _WSK_KEYMAP_INITIALIZED=1
}

# Handle menu mode using zle recursive-edit
# Usage: _wsk_handle_menu_mode
_wsk_handle_menu_mode() {
    # Initialize menu keymap if needed
    if [[ -z "$_WSK_KEYMAP_INITIALIZED" ]]; then
        _wsk_init_menu_keymap
    fi

    # Initialize navigation stack at root
    _WSK_NAV_STACK=("root")
    _WSK_MENU_DONE=0

    # Render initial menu
    _wsk_render_menu "root"

    # Use recursive-edit with our keymap
    # The -K flag temporarily uses the specified keymap
    # When send-break is called, recursive-edit returns
    # The original keymap is automatically restored
    while (( ! _WSK_MENU_DONE )); do
        zle recursive-edit -K whizsh-menu
    done
    
    # Clear menu
    _wsk_clear_menu
}
