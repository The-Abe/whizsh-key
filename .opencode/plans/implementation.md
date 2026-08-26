# Whizsh-Key Implementation Plan

## Overview
A zsh plugin that provides a hierarchical menu system triggered by pressing space on an empty line. Users navigate menus using single-character hotkeys and insert commands into the prompt.

## Configuration
- **Location:** `~/.config/whizsh-key/config.dsl`
- **Format:** Custom DSL with colon delimiters
- **Syntax:** `<key>:<label>[:<command>]`
- **Indentation:** 2 spaces per nesting level
- **Hotkeys:** Single alphanumeric character `[0-9a-zA-Z]`
- **Cursor placeholder:** `{cursor}` in command strings

## File Structure
```
whizsh-key/
├── whizsh-key.zsh           # Main entry point, ZLE widget registration
├── lib/
│   ├── terminal.zsh         # Terminal escape code helpers
│   ├── dsl-parser.zsh       # DSL parser
│   ├── config.zsh           # Config loading, validation, reload
│   ├── menu.zsh             # Menu rendering
│   └── keyhandler.zsh       # Keystroke handling, navigation
├── config.example.dsl       # Example configuration
└── README.md                # Documentation
```

## Implementation Phases

### Phase 1: Core Infrastructure

#### 1.1 terminal.zsh
**Purpose:** Terminal escape code helpers for cursor positioning and colors

**Functions:**
- `cursor_save()` - Save cursor position (`\e[s`)
- `cursor_restore()` - Restore cursor position (`\e[u`)
- `cursor_move_down(n)` - Move cursor down n lines
- `clear_line()` - Clear current line
- `print_colored(text, color)` - Print text with color/bold
- `menu_highlight(text)` - Apply hotkey highlighting (bold + color)

**Constants:**
- `BOLD`, `RESET`, `COLOR_HOTKEY` - Terminal color codes from `$terminfo`

#### 1.2 dsl-parser.zsh
**Purpose:** Parse DSL config into internal tree structure

**Data Structure:**
Path-based associative array keys:
- `_wsk_<path>_key` - Hotkey character
- `_wsk_<path>_label` - Display label
- `_wsk_<path>_command` - Command string (leaf nodes only)
- `_wsk_<path>_children` - Space-separated list of child paths (branch nodes only)

Path format: `root`, `root.g`, `root.g.s` (dot-separated)

**Functions:**
- `parse_dsl(file)` - Parse DSL file, populate `_wsk_*` variables
- `parse_line(line, line_num, indent_level)` - Parse single line
- `split_colons(line)` - Split on first 2 colons only
- `validate_line_format(parts, line_num)` - Validate parsed components

**Parsing Logic:**
```
1. Read file line-by-line
2. Skip blank lines and comments (lines starting with #)
3. Count leading spaces → indent_level = spaces / 2
4. Split line on first 2 colons → key, label, command
5. Validate:
   - key is single alphanumeric character
   - label is non-empty
   - command is optional
6. Build path based on indent_level and parent stack
7. Store in _wsk_* variables
8. Track line numbers for error reporting
```

**Error Handling:**
- Invalid hotkey: `whizsh-key: error at line N: invalid hotkey 'X'`
- Missing label: `whizsh-key: error at line N: label cannot be empty`
- Invalid indentation: `whizsh-key: error at line N: indentation must be multiple of 2 spaces`

#### 1.3 config.zsh
**Purpose:** Load, validate, and manage configuration

**Functions:**
- `load_config()` - Load config from `~/.config/whizsh-key/config.dsl`
- `validate_config()` - Validate entire config structure
- `validate_hotkey_conflicts()` - Check for duplicate hotkeys at each level
- `validate_structure()` - Check each item has command XOR submenu
- `whizsh-key-reload()` - Reload config (public function)
- `whizsh-key-validate(file)` - Validate config file (public function)

**Validation Logic:**
```
1. For each menu level (identified by parent path):
   - Collect all hotkeys at that level
   - Check for duplicates
   - Report: "duplicate hotkey 'X' in menu path: root → Git"
2. For each item:
   - Must have either 'command' or 'children', not both, not neither
   - Report: "item has neither command nor submenu at line N"
3. For each submenu:
   - Must have at least one child
   - Report: "submenu has no children at line N"
```

**Error Output:**
- All errors to stderr
- Format: `whizsh-key: error at line N: <message>`
- Exit with non-zero status on validation failure

**Reload Function:**
```zsh
whizsh-key-reload() {
  # Clear existing _wsk_* variables
  # Load and validate config
  # Print success message or errors
}
```

### Phase 2: Menu System

#### 2.1 menu.zsh
**Purpose:** Render vertical menu below prompt

**Functions:**
- `render_menu(path)` - Render menu for given path
- `get_menu_items(path)` - Get list of items at path
- `format_menu_item(key, label, has_submenu)` - Format single item

**Rendering Logic:**
```
1. Save cursor position
2. Move to line below prompt
3. Clear lines for menu display
4. For each item at current path:
   - Format: "  [key] label" or "  [key] label  >"
   - Highlight hotkey with color/bold
   - Print item
5. Restore cursor position
6. Call zle -R to refresh display
```

**Menu Item Format:**
```
  [g] Git  >
  [d] Docker
  [f] Files
```

**Submenu Indicator:** Items with children get `  >` suffix

#### 2.2 keyhandler.zsh
**Purpose:** Handle keystrokes, manage navigation stack, insert commands

**Data Structure:**
Navigation stack: array of paths `("root" "root.g" "root.g.s")`

**Functions:**
- `handle_menu_mode()` - Main keystroke loop
- `process_key(key)` - Process single keystroke
- `navigate_to_submenu(path)` - Push new level onto stack
- `navigate_to_parent()` - Pop one level from stack
- `insert_command(cmd)` - Insert command with cursor positioning
- `find_cursor_position(cmd)` - Find {cursor} placeholder position
- `close_menu()` - Exit menu mode, restore normal editing

**Keystroke Handling:**
```
Valid hotkey [0-9a-zA-Z]:
  - If item has command: insert command, close menu
  - If item has children: push to stack, render submenu

Backspace (^? or ^H):
  - If stack depth > 1: pop stack, render parent menu
  - If stack depth == 1: close menu

Any other key:
  - Show error via zle -M "Unknown key: X"
```

**Command Insertion:**
```
1. Check if command contains {cursor}
2. If yes:
   - Find position of {cursor}
   - Remove {cursor} from command
   - Insert command into BUFFER
   - Set CURSOR to placeholder position
3. If no:
   - Insert command into BUFFER
   - Set CURSOR to end of inserted text
```

### Phase 3: Integration

#### 3.1 whizsh-key.zsh
**Purpose:** Main entry point, ZLE widget registration

**Functions:**
- `whizsh-key-space()` - Custom space widget
- `whizsh-key-init()` - Plugin initialization

**Initialization:**
```
1. Source all lib/*.zsh files
2. Load and validate config
3. If validation fails, print errors and exit (don't bind keys)
4. Register ZLE widget: zle -N whizsh-key-space
5. Bind space key: bindkey ' ' whizsh-key-space
```

**Space Widget Logic:**
```
1. Check if BUFFER is empty (or only whitespace)
2. If not empty: insert space normally (zle self-insert)
3. If empty:
   - Initialize navigation stack with "root"
   - Enter menu mode
   - Call handle_menu_mode()
```

### Phase 4: Documentation

#### 4.1 config.example.dsl
**Purpose:** Example configuration with reload hotkey

**Content:**
```
# Whizsh-key example configuration
# Format: <key>:<label>[:<command>]
# Submenus use 2-space indentation

g:Git:
  s:Status:git status
  c:Commit:git commit
  p:Push:git push
  l:Log:git log --oneline -20

d:Docker:
  c:Containers:docker ps
  i:Images:docker images
  l:Logs:docker logs -f

f:Files:
  l:List:ls -la
  t:Tree:tree
  f:Find:find . -name "{cursor}"

r:Reload config:whizsh-key-reload
```

#### 4.2 README.md
**Purpose:** Installation, usage, DSL syntax documentation

**Sections:**
- Installation (zinit, manual)
- Configuration (file location, DSL syntax)
- Usage (triggering menu, navigation, hotkeys)
- DSL Syntax (format, rules, examples)
- Cursor Positioning ({cursor} placeholder)
- Validation (whizsh-key-validate command)
- Troubleshooting (common errors)

## Technical Details

### Path-Based Tree Structure
```
Config:
  g:Git:
    s:Status:git status

Internal representation:
  _wsk_root_children="g"
  _wsk_root_g_key="g"
  _wsk_root_g_label="Git"
  _wsk_root_g_children="s"
  _wsk_root_g_s_key="s"
  _wsk_root_g_s_label="Status"
  _wsk_root_g_s_command="git status"
```

### Navigation Stack
```
Initial state: stack=("root")
Press 'g' (has submenu): stack=("root" "root.g")
Press 's' (has command): insert command, stack reset to ()
Press backspace: stack=("root")
```

### Terminal Escape Codes
```
Save cursor: \e[s
Restore cursor: \e[u
Move down N lines: \e[NB
Clear line: \e[2K
Bold: \e[1m
Reset: \e[0m
Color: \e[38;5;Nm (256-color) or \e[3Nm (8-color)
```

### Error Reporting Format
```
whizsh-key: error at line 12: duplicate hotkey 'g' in menu path: root
  Previous definition at line 5

whizsh-key: error at line 18: item has neither command nor submenu
  Context: x:Invalid:

whizsh-key: config validation failed (2 errors)
```

## Implementation Order

1. `lib/terminal.zsh` - Escape code helpers (foundation for menu rendering)
2. `lib/dsl-parser.zsh` - Parse DSL into internal tree
3. `lib/config.zsh` - Load, validate, reload config
4. `lib/menu.zsh` - Render vertical menu
5. `lib/keyhandler.zsh` - Keystroke handling, navigation, command insertion
6. `whizsh-key.zsh` - ZLE integration, space binding
7. `config.example.dsl` - Example config with reload hotkey
8. `README.md` - Documentation

## Testing Strategy

### Manual Testing
1. **Config parsing:**
   - Valid config loads without errors
   - Invalid syntax shows clear error with line number
   - Duplicate hotkeys detected and reported
   - Missing command/submenu detected

2. **Menu display:**
   - Menu appears below prompt on empty line + space
   - Hotkeys are highlighted
   - Submenu indicator (>) shown correctly
   - Menu disappears after selection or backspace

3. **Navigation:**
   - Hotkey selection works for leaves (command insertion)
   - Hotkey selection works for branches (submenu display)
   - Backspace navigates up one level
   - Backspace at root closes menu

4. **Command insertion:**
   - Commands without {cursor} insert at cursor position
   - Commands with {cursor} position cursor correctly
   - Multiple {cursor} placeholders (use first occurrence)

5. **Edge cases:**
   - Space on non-empty line works normally
   - Invalid hotkey shows error message
   - Config reload works
   - Empty config shows error

## Performance Considerations

- Config parsed once at init, cached in memory
- Menu rendering uses terminal escape codes (fast)
- No external dependencies (pure zsh)
- Navigation stack is simple array (O(1) push/pop)

## Security Considerations

- Config file should be user-writable only (chmod 600)
- No eval of config values (direct assignment)
- No execution of commands without user selection
- Hotkey validation prevents injection

## Future Enhancements (Out of Scope)

- Multi-column menu layout based on terminal width
- Cursor position placeholder in label (not just command)
- Dynamic menu generation (shell command output)
- Menu item descriptions/tooltips
- Search/filter functionality
- Persistent menu history
- Color themes
