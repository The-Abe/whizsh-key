#!/usr/bin/env zsh

# Configuration management for whizsh-key

# Default config location
: ${WSK_CONFIG_DIR:="${XDG_CONFIG_HOME:-$HOME/.config}/whizsh-key"}
: ${WSK_CONFIG_FILE:="$WSK_CONFIG_DIR/config.dsl"}

# Load configuration
# Usage: _wsk_load_config [file]
_wsk_load_config() {
    local file="${1:-$WSK_CONFIG_FILE}"

    if [[ ! -f "$file" ]]; then
        print "whizsh-key: config file not found: $file" >&2
        print "whizsh-key: create it or set WSK_CONFIG_FILE" >&2
        return 1
    fi

    # Parse the DSL
    if ! _wsk_parse_dsl "$file"; then
        return 1
    fi

    # Validate the structure
    if ! _wsk_validate_config; then
        return 1
    fi

    _WSK_CONFIG_LOADED=1
    return 0
}

# Validate configuration
# Usage: _wsk_validate_config
# Returns: 0 if valid, 1 if invalid (errors printed to stderr)
_wsk_validate_config() {
    local errors=0

    # Check root has children
    if [[ -z "$_wsk_root_children" ]]; then
        print "whizsh-key: error: root menu has no items" >&2
        return 1
    fi

    # Validate each menu level
    if ! _wsk_validate_menu_level "root"; then
        ((errors++))
    fi

    if (( errors > 0 )); then
        print "whizsh-key: config validation failed ($errors error(s))" >&2
        return 1
    fi

    return 0
}

# Validate a single menu level and recurse into submenus
# Usage: _wsk_validate_menu_level <path>
_wsk_validate_menu_level() {
    local path="$1"
    local path_var="_wsk_${path//./_}_children"
    local children="${(P)path_var}"

    [[ -z "$children" ]] && return 0

    local -A hotkey_lines
    local key child_path item_var

    for key in ${=children}; do
        child_path="${path}.${key}"
        item_var="_wsk_${child_path//./_}"

        # Build full variable names
        local item_key_var="${item_var}_key"
        local item_command_var="${item_var}_command"
        local item_children_var="${item_var}_children"
        local item_line_var="${item_var}_line"

        # Get values using indirect expansion
        local item_key="${(P)item_key_var}"
        local item_command="${(P)item_command_var}"
        local item_children="${(P)item_children_var}"
        local item_line="${(P)item_line_var}"

        # Check for duplicate hotkeys
        if [[ -n "${hotkey_lines[$item_key]}" ]]; then
            local prev_line="${hotkey_lines[$item_key]}"
            print "whizsh-key: error at line $item_line: duplicate hotkey '$item_key' in menu path: $path" >&2
            print "  Previous definition at line $prev_line" >&2
            return 1
        fi
        hotkey_lines[$item_key]=$item_line

        # Check structure: must have command XOR children
        if [[ -n "$item_command" && -n "$item_children" ]]; then
            print "whizsh-key: error at line $item_line: item cannot have both command and submenu" >&2
            return 1
        fi

        if [[ -z "$item_command" && -z "$item_children" ]]; then
            print "whizsh-key: error at line ${item_line:-unknown}: item has neither command nor submenu (key=$item_key)" >&2
            return 1
        fi

        # Recurse into submenu
        if [[ -n "$item_children" ]]; then
            if ! _wsk_validate_menu_level "$child_path"; then
                return 1
            fi
        fi
    done

    return 0
}

# Public reload function
whizsh-key-reload() {
    print "whizsh-key: reloading config..."

    if _wsk_load_config; then
        print "whizsh-key: config reloaded successfully"
        return 0
    else
        print "whizsh-key: failed to reload config" >&2
        return 1
    fi
}

# Public validate function
# Usage: whizsh-key-validate [file]
whizsh-key-validate() {
    local file="${1:-$WSK_CONFIG_FILE}"

    print "whizsh-key: validating $file"

    # Clear existing config
    _wsk_clear_config

    # Parse and validate
    if _wsk_parse_dsl "$file" && _wsk_validate_config; then
        print "whizsh-key: config is valid"
        return 0
    else
        return 1
    fi
}
