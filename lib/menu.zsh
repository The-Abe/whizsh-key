#!/usr/bin/env zsh

# Menu rendering for whizsh-key

# Render menu for given path
# Usage: _wsk_render_menu <path>
_wsk_render_menu() {
    local path="$1"
    local path_var="_wsk_${path//./_}_children"
    local children="${(P)path_var}"

    if [[ -z "$children" ]]; then
        return 0
    fi

    # Initialize terminal codes
    _wsk_terminal_init

    # Count lines we'll print
    local num_lines=0
    
    # Count breadcrumb line if not at root
    if [[ "$path" != "root" ]]; then
        local -a parts
        parts=(${(s:.:)path})
        if (( ${#parts} > 1 )); then
            ((num_lines++))
        fi
    fi
    
    # Count menu items
    local key
    for key in ${=children}; do
        ((num_lines++))
    done

    # Save the number of lines for cleanup
    _WSK_MENU_LINES=$num_lines

    # Save cursor position at prompt
    print -n $'\e7'
    
    # Move to the next line (below the prompt)
    print -n $'\n'

    # Print breadcrumb if not at root
    if [[ "$path" != "root" ]]; then
        local -a parts
        parts=(${(s:.:)path})

        if (( ${#parts} > 1 )); then
            local breadcrumb=""
            local i part_path part_var part_label

            for (( i=2; i<=${#parts}; i++ )); do
                part_path="${(j:.:)parts[1,$i]}"
                part_var="_wsk_${part_path//./_}_label"
                part_label="${(P)part_var}"

                if [[ -n "$breadcrumb" ]]; then
                    breadcrumb+=" > "
                fi
                breadcrumb+="$part_label"
            done

            print -n "  ${_WSK_BOLD}${breadcrumb}${_WSK_RESET}"$'\n'
        fi
    fi

    # Print each menu item
    local child_path item_var item_key item_label item_children
    for key in ${=children}; do
        child_path="${path}.${key}"
        item_var="_wsk_${child_path//./_}"

        # Build full variable names
        local item_key_var="${item_var}_key"
        local item_label_var="${item_var}_label"
        local item_children_var="${item_var}_children"

        # Get values using indirect expansion
        item_key="${(P)item_key_var}"
        item_label="${(P)item_label_var}"
        item_children="${(P)item_children_var}"

        # Format menu item with submenu indicator as prefix
        if [[ -n "$item_children" ]]; then
            print -n "  ${_WSK_BOLD}${_WSK_COLOR_HOTKEY}[${item_key}]${_WSK_RESET} +${item_label}"
        else
            print -n "  ${_WSK_BOLD}${_WSK_COLOR_HOTKEY}[${item_key}]${_WSK_RESET} ${item_label}"
        fi

        print -n $'\n'
    done

    # Restore cursor to prompt position
    print -n $'\e8'
    
    # Force zle to redraw
    zle -R
}

# Clear menu from display
# Usage: _wsk_clear_menu
_wsk_clear_menu() {
    if [[ -n "$_WSK_MENU_LINES" && $_WSK_MENU_LINES -gt 0 ]]; then
        # Save cursor position at prompt
        print -n $'\e7'
        
        # Move down one line to where menu starts
        print -n $'\n'
        
        # Clear from cursor to end of display
        print -n $'\e[J'
        
        # Restore cursor to prompt position
        print -n $'\e8'
        
        _WSK_MENU_LINES=0
        
        # Force zle to redraw
        zle -R
    fi
}

# Get item at path by key
# Usage: _wsk_get_item <path> <key>
# Sets: _WSK_ITEM_KEY, _WSK_ITEM_LABEL, _WSK_ITEM_COMMAND, _WSK_ITEM_CHILDREN
_wsk_get_item() {
    local path="$1"
    local key="$2"

    local child_path="${path}.${key}"
    local item_var="_wsk_${child_path//./_}"

    # Build full variable names
    local item_key_var="${item_var}_key"
    local item_label_var="${item_var}_label"
    local item_command_var="${item_var}_command"
    local item_children_var="${item_var}_children"

    # Get values using indirect expansion
    _WSK_ITEM_KEY="${(P)item_key_var}"
    _WSK_ITEM_LABEL="${(P)item_label_var}"
    _WSK_ITEM_COMMAND="${(P)item_command_var}"
    _WSK_ITEM_CHILDREN="${(P)item_children_var}"

    if [[ -z "$_WSK_ITEM_KEY" ]]; then
        return 1
    fi

    return 0
}
