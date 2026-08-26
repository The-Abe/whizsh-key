# whizsh-key

A zsh plugin that provides a hierarchical menu system triggered by pressing space on an empty line. Navigate menus using single-character hotkeys and insert commands into your prompt.

## Features

- **Hierarchical menus** - Unlimited nesting depth
- **Fast navigation** - Single-key hotkeys for instant access
- **Pure zsh** - No external dependencies
- **Cursor positioning** - Use `{cursor}` placeholder to control cursor placement
- **Config validation** - Clear error messages with line numbers
- **Zinit compatible** - Easy installation

## Installation

### Using zinit

```zsh
zinit load yourusername/whizsh-key
```

### Manual installation

1. Clone the repository:
```bash
git clone https://github.com/yourusername/whizsh-key.git ~/.zsh/whizsh-key
```

2. Source it in your `.zshrc`:
```zsh
source ~/.zsh/whizsh-key/whizsh-key.zsh
```

## Configuration

### Config Location

Default: `~/.config/whizsh-key/config.dsl`

Override with environment variable:
```zsh
export WSK_CONFIG_FILE="/path/to/your/config.dsl"
```

### DSL Syntax

```
# Comments start with #
# Format: <key>:<label>[:<command>]
# Submenus use 2-space indentation

g:Git:
  s:Status:git status
  c:Commit:git commit
  p:Push:git push

d:Docker:docker ps
```

**Rules:**
- Hotkeys must be single alphanumeric characters `[0-9a-zA-Z]`
- Labels cannot be empty
- Each item must have either a command or submenu (not both, not neither)
- Use exactly 2 spaces per indentation level
- Commands can contain colons (only first two colons are delimiters)

### Cursor Positioning

Use `{cursor}` in commands to control where the cursor lands after insertion:

```
f:Find:find . -name "{cursor}"
```

After selection, cursor will be positioned between the quotes.

If no `{cursor}` is present, cursor defaults to end of inserted command.

### Example Config

See `config.example.dsl` for a complete example with Git, Docker, Files, Network, and Kubernetes menus.

## Usage

### Triggering the Menu

Press **space** on an empty line to open the menu.

If the line has content, space works normally.

### Navigation

- **Hotkey** - Select menu item or enter submenu
- **Backspace** - Go up one level (or close menu at root)
- **Escape** - Close menu

### Menu Display

```
  [g] Git  >
  [d] Docker
  [f] Files
```

- Hotkeys are highlighted in cyan
- `>` indicates submenu
- Breadcrumbs show current path in submenus

## Commands

### Validate Config

```bash
whizsh-key-validate              # Validate default config
whizsh-key-validate /path/file   # Validate specific file
```

### Reload Config

```bash
whizsh-key-reload                # Reload config from disk
```

Or add to your config:
```
r:Reload config:whizsh-key-reload
```

## Error Messages

All errors include line numbers for easy debugging:

```
whizsh-key: error at line 12: duplicate hotkey 'g' in menu path: root
  Previous definition at line 5

whizsh-key: error at line 18: item has neither command nor submenu
  Context: x:Invalid:

whizsh-key: config validation failed (2 errors)
```

## Troubleshooting

### Plugin doesn't load

Check config errors:
```bash
whizsh-key-validate
```

### Space doesn't open menu

- Ensure buffer is completely empty (no whitespace)
- Check if another plugin binds space: `bindkey ' '`

### Menu doesn't display correctly

- Ensure terminal supports ANSI escape codes
- Try a different terminal emulator

### Hotkey conflicts

The validator will report duplicate hotkeys with line numbers. Each menu level must have unique hotkeys.

## Advanced

### Custom Config Location

```zsh
export WSK_CONFIG_FILE="$HOME/.my-whizsh-config.dsl"
source ~/.zsh/whizsh-key/whizsh-key.zsh
```

### Multiple Configs

Create a menu item to switch configs:
```
1:Work config:export WSK_CONFIG_FILE=~/.config/whizsh-key/work.dsl && whizsh-key-reload
2:Personal config:export WSK_CONFIG_FILE=~/.config/whizsh-key/personal.dsl && whizsh-key-reload
```

## Future Enhancements

- Multi-column layout based on terminal width
- Search/filter functionality
- Dynamic menu generation
- Color themes

## License

MIT

## Contributing

Contributions welcome! Please open an issue or PR.
