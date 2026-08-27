#!/usr/bin/env zsh

# Menu rendering for whizsh-key using POSTDISPLAY and region_highlight

_wsk_build_menu() {
    local path="$1"
    local path_var="_wsk_${path//./_}_children"
    local children="${(P)path_var}"

    if [[ -z "$children" ]]; then
        return 0
    fi

    local menu_content=$'\n'
    local -a highlights
    local -a parts
    parts=(${(s:.:)path})

    local breadcrumb_start=${#menu_content}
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

        menu_content+="${breadcrumb}"
    else
        menu_content+="Main"
    fi
    local breadcrumb_end=${#menu_content}
    highlights+=("$breadcrumb_start $breadcrumb_end fg=cyan,bold")

    local child_path item_var item_key item_label item_children
    for key in ${=children}; do
        child_path="${path}.${key}"
        item_var="_wsk_${child_path//./_}"

        local item_key_var="${item_var}_key"
        local item_label_var="${item_var}_label"
        local item_children_var="${item_var}_children"

        item_key="${(P)item_key_var}"
        item_label="${(P)item_label_var}"
        item_children="${(P)item_children_var}"

        menu_content+=$'\n'
        local key_start=${#menu_content}
        menu_content+="[$item_key]"
        local key_end=${#menu_content}
        highlights+=("$key_start $key_end fg=yellow,bold")
        menu_content+=" "
        if [[ -n "$item_children" ]]; then
            local label_start=${#menu_content}
            menu_content+="$item_label"
            local label_end=${#menu_content}
            highlights+=("$label_start $label_end fg=blue,bold")
        else
            menu_content+="$item_label"
        fi
    done

    POSTDISPLAY="$menu_content"

    local buffer_len=${#BUFFER}
    local -a postdisplay_highlights

    for highlight in "${highlights[@]}"; do
        local start="" end="" style=""
        IFS=' ' read -r start end style <<< "$highlight" >/dev/null 2>&1
        postdisplay_highlights+=("$((buffer_len + start)) $((buffer_len + end)) $style")
    done

    region_highlight=("${postdisplay_highlights[@]}")
}

_wsk_render_menu() {
    _wsk_build_menu "$1"
    zle -R
}

_wsk_pre_redraw() {
    if (( _WSK_MENU_ACTIVE )); then
        _wsk_build_menu "${_WSK_NAV_STACK[-1]}"
    fi
}

# Clear menu from display
# Usage: _wsk_clear_menu
_wsk_clear_menu() {
    # Clear the POSTDISPLAY
    POSTDISPLAY=""
    
    # Clear region_highlight
    region_highlight=()

    # Force ZLE to redraw
    zle -R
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
