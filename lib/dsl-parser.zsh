#!/usr/bin/env zsh

# DSL parser for whizsh-key configuration

# Parse DSL config file
# Usage: _wsk_parse_dsl <file>
# Returns: 0 on success, 1 on error (errors printed to stderr)
_wsk_parse_dsl() {
    local file="$1"

    if [[ ! -f "$file" ]]; then
        print "whizsh-key: config file not found: $file" >&2
        return 1
    fi

    # Clear existing config
    _wsk_clear_config

    # Initialize global stacks
    typeset -ga _WSK_INDENT_STACK
    typeset -ga _WSK_PATH_STACK
    _WSK_INDENT_STACK=(0)
    _WSK_PATH_STACK=("root")

    # Initialize root
    _wsk_root_children=""
    _WSK_LAST_ADDED_KEY=""

    local line_num=0

    while IFS= read -r line || [[ -n "$line" ]]; do
        ((line_num++))

        # Skip blank lines
        if [[ -z "${line// /}" ]]; then
            continue
        fi

        # Skip comments (lines starting with optional whitespace then #)
        if [[ "$line" =~ ^[[:space:]]*# ]]; then
            continue
        fi

        # Count leading spaces
        local leading_spaces=0
        local temp_line="$line"
        while [[ "$temp_line" == \ * ]]; do
            ((leading_spaces++))
            temp_line="${temp_line# }"
        done

        # Validate indentation is multiple of 2
        if (( leading_spaces % 2 != 0 )); then
            print "whizsh-key: error at line $line_num: indentation must be multiple of 2 spaces" >&2
            return 1
        fi

        local indent_level=$(( leading_spaces / 2 ))

        # Parse the line
        if ! _wsk_parse_line "$line" "$line_num" "$indent_level"; then
            return 1
        fi
    done < "$file"

    # Sort all children lists alphabetically by key
    _wsk_sort_config

    return 0
}

# Sort every menu's children list alphabetically by key
_wsk_sort_config() {
    local var
    for var in ${(k)parameters[(I)_wsk_*_children]}; do
        local children="${(P)var}"
        [[ -z "$children" ]] && continue

        local -a arr
        arr=(${(o)=children})
        eval "${var}='${arr[*]}'"
    done
}

# Parse a single line
# Usage: _wsk_parse_line <line> <line_num> <indent_level>
# Uses global arrays: _WSK_INDENT_STACK, _WSK_PATH_STACK
_wsk_parse_line() {
    local line="$1"
    local line_num="$2"
    local indent_level="$3"

    # Strip leading whitespace
    local content="${line#"${line%%[! ]*}"}"

    # Split on first 2 colons
    local key label command
    if ! _wsk_split_colons "$content"; then
        print "whizsh-key: error at line $line_num: invalid format (expected key:label[:command])" >&2
        return 1
    fi
    key="$_WSK_SPLIT_KEY"
    label="$_WSK_SPLIT_LABEL"
    command="$_WSK_SPLIT_COMMAND"

    # Validate key
    if [[ ${#key} -ne 1 ]]; then
        print "whizsh-key: error at line $line_num: hotkey must be single character, got '$key'" >&2
        return 1
    fi

    if [[ ! "$key" =~ [0-9a-zA-Z] ]]; then
        print "whizsh-key: error at line $line_num: invalid hotkey '$key' (must be [0-9a-zA-Z])" >&2
        return 1
    fi

    # Validate label
    if [[ -z "$label" ]]; then
        print "whizsh-key: error at line $line_num: label cannot be empty" >&2
        return 1
    fi

    # Adjust path stack based on indentation
    _wsk_adjust_path_stack "$indent_level"

    # Build current path
    local current_path="${(j:.:)_WSK_PATH_STACK}"

    # Store the item
    local item_path="${current_path}.${key}"
    local var_base="_wsk_${item_path//./_}"

    # Set variables using eval (safe because we validated key is alphanumeric)
    eval "${var_base}_key='$key'"
    eval "${var_base}_label='${label//\'/\'\\\'\'}'"
    eval "${var_base}_line=$line_num"

    if [[ -n "$command" ]]; then
        # Leaf node (has command)
        eval "${var_base}_command='${command//\'/\'\\\'\'}'"
    else
        # Branch node (submenu) - mark that this can have children
        eval "${var_base}_has_submenu=1"
        eval "${var_base}_children=''"
    fi

    # Add this key to parent's children list
    local parent_path="${current_path}"
    local parent_var="_wsk_${parent_path//./_}_children"
    local current_children="${(P)parent_var}"

    if [[ -z "$current_children" ]]; then
        eval "${parent_var}='$key'"
    else
        eval "${parent_var}='${current_children} ${key}'"
    fi

    # Track the last added key for path stack management
    _WSK_LAST_ADDED_KEY="$key"

    return 0
}

# Split line on first 2 colons
# Usage: _wsk_split_colons <line>
# Sets global variables: _WSK_SPLIT_KEY, _WSK_SPLIT_LABEL, _WSK_SPLIT_COMMAND
_wsk_split_colons() {
    local line="$1"

    # Find first colon
    if [[ "$line" != *:* ]]; then
        return 1
    fi

    _WSK_SPLIT_KEY="${line%%:*}"
    local rest="${line#*:}"

    # Find second colon
    if [[ "$rest" == *:* ]]; then
        _WSK_SPLIT_LABEL="${rest%%:*}"
        _WSK_SPLIT_COMMAND="${rest#*:}"
    else
        # Only one colon, no command
        _WSK_SPLIT_LABEL="$rest"
        _WSK_SPLIT_COMMAND=""
    fi

    return 0
}

# Adjust path stack based on indentation level
# Uses global arrays: _WSK_INDENT_STACK, _WSK_PATH_STACK
# Uses global: _WSK_LAST_ADDED_KEY
_wsk_adjust_path_stack() {
    local target_indent="$1"

    local current_indent=${_WSK_INDENT_STACK[-1]}

    if (( target_indent > current_indent )); then
        # Going deeper - push the last added key to path stack
        _WSK_INDENT_STACK+=("$target_indent")
        _WSK_PATH_STACK+=("$_WSK_LAST_ADDED_KEY")
    elif (( target_indent < current_indent )); then
        # Going up - pop from stack
        while (( ${#_WSK_INDENT_STACK} > 1 && ${_WSK_INDENT_STACK[-1]} > target_indent )); do
            _WSK_INDENT_STACK=("${_WSK_INDENT_STACK[@]:0:-1}")
            _WSK_PATH_STACK=("${_WSK_PATH_STACK[@]:0:-1}")
        done
    fi
}

# Clear all config variables
_wsk_clear_config() {
    # Find and unset all _wsk_ variables
    local var
    for var in ${(k)parameters[(I)_wsk_*]}; do
        unset "$var"
    done
}
