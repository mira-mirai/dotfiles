#!/bin/bash

# setup script for new computers/accounts

# get dir for dotfiles repo
SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

# link a file from the repo into place, backing up any real file already there
#   link REPO_PATH TARGET
link() {
  local src="$SCRIPT_DIR/$1" target="$2"
  if [ -L "$target" ] && [ "$(readlink "$target")" = "$src" ]; then
    echo "ok: $target already linked"
    return
  fi
  if [ -e "$target" ] || [ -L "$target" ]; then
    echo "backing up existing $target to $target.bak"
    mv "$target" "$target.bak"
  fi
  ln -s "$src" "$target"
  echo "linked: $target -> $src"
}

# dotfiles in ~
for f in .bashrc .bash_profile .aliases .path .vimrc .gitignore_global .gitconfig .inputrc; do
  link "$f" "$HOME/$f"
done

# Claude Code status line (same colors as the prompt). only the statusLine setting is touched:
# it's added to ~/.claude/settings.json if missing, and left alone if the machine already has one
if command -v claude >/dev/null || [ -d "$HOME/.claude" ]; then
  mkdir -p "$HOME/.claude"
  link claude/statusline.py "$HOME/.claude/statusline.py"
  python3 -I - "$HOME/.claude/settings.json" <<'EOF'
import json, os, sys
path = sys.argv[1]
want = {"type": "command", "command": "python3 ~/.claude/statusline.py"}
try:
    with open(path) as f:
        settings = json.load(f)
except FileNotFoundError:
    settings = {}
current = settings.get("statusLine")
if current is None:
    settings["statusLine"] = want
    tmp = path + ".tmp"
    with open(tmp, "w") as f:
        json.dump(settings, f, indent=2)
        f.write("\n")
    os.replace(tmp, path)
    print("added the status line to ~/.claude/settings.json")
elif current.get("command", "").endswith("/.claude/statusline.py"):
    print("ok: status line already set in ~/.claude/settings.json")
else:
    print("note: ~/.claude/settings.json already has a different status line; left it alone")
EOF
fi

# macOS: turn off Terminal.app's separate per-tab histories so every tab shares ~/.bash_history
if [[ $OSTYPE == darwin* ]] && [ ! -e "$HOME/.bash_sessions_disable" ]; then
  touch "$HOME/.bash_sessions_disable"
  echo "created ~/.bash_sessions_disable (one shared history for all Terminal tabs)"
fi

# macOS: install the Gruvbox Dark Terminal.app profile and make it the default for new windows.
# (rebuild the profile after editing colors: osascript -l JavaScript terminal/make-gruvbox-dark.js "terminal/Gruvbox Dark.terminal")
if [[ $OSTYPE == darwin* ]]; then
  if ! defaults read com.apple.Terminal "Window Settings" 2>/dev/null | grep -q '"Gruvbox Dark"'; then
    open "$SCRIPT_DIR/terminal/Gruvbox Dark.terminal"   # importing it also opens one window
    sleep 2
    echo "imported the Gruvbox Dark Terminal profile"
  fi
  osascript -e 'tell application "Terminal"
    set default settings to settings set "Gruvbox Dark"
    set startup settings to settings set "Gruvbox Dark"
  end tell' && echo "ok: Gruvbox Dark is the default Terminal profile"
fi

# ~/.path.local is for PATH entries specific to this machine and is not part of the repo
[ -f "$HOME/.path.local" ] || echo "note: create ~/.path.local if this machine needs extra PATH entries"
