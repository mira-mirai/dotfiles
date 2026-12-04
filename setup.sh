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

# git identity: the repo's .gitconfig has no name or email, so each machine keeps its own in
# ~/.gitconfig.local. before replacing a real ~/.gitconfig, carry its identity over
if [ -f "$HOME/.gitconfig" ] && [ ! -L "$HOME/.gitconfig" ] && command -v git >/dev/null; then
  kept=
  for key in user.name user.email user.signingkey; do
    old=$(git config --file "$HOME/.gitconfig" "$key")
    if [ -n "$old" ] && [ -z "$(git config --file "$HOME/.gitconfig.local" "$key" 2>/dev/null)" ]; then
      git config --file "$HOME/.gitconfig.local" "$key" "$old"
      kept="$kept $key"
    fi
  done
  [ -n "$kept" ] && echo "kept this machine's git$kept in ~/.gitconfig.local"
  unset kept key old
fi
# still no identity: ask (only when run from a terminal). blank answers leave it unset,
# and git then refuses to commit until one is set
if command -v git >/dev/null; then
  for key in user.name user.email; do
    if [ -z "$(git config --file "$HOME/.gitconfig.local" "$key" 2>/dev/null)" ]; then
      answer=
      if [ -t 0 ]; then
        read -r -p "git $key for THIS machine (work email on a work laptop; blank to skip): " answer
      fi
      if [ -n "$answer" ]; then
        git config --file "$HOME/.gitconfig.local" "$key" "$answer"
        echo "saved git $key in ~/.gitconfig.local"
      else
        echo "note: git $key not set; commits fail until: git config --file ~/.gitconfig.local $key '...'"
      fi
    fi
  done
  unset key answer
fi

# dotfiles in ~
for f in .bashrc .bash_profile .aliases .path .vimrc .gitignore_global .gitconfig .inputrc; do
  link "$f" "$HOME/$f"
done

# Claude Code status line (same colors as the prompt). only the statusLine setting is touched.
# missing: it's added. a different one (yours or your company's): you're asked first, and
# the settings file is backed up before replacing. not run from a terminal: left alone
if command -v claude >/dev/null || [ -d "$HOME/.claude" ]; then
  mkdir -p "$HOME/.claude"
  link claude/statusline.py "$HOME/.claude/statusline.py"

  settings="$HOME/.claude/settings.json"
  # `check` exits 0 = already ours, 1 = missing, 2 = a different one; `set` writes ours
  statusline_setting='
import json, os, sys
mode, path = sys.argv[1], sys.argv[2]
try:
    with open(path) as f:
        settings = json.load(f)
except FileNotFoundError:
    settings = {}
current = settings.get("statusLine")
if mode == "check":
    if current is None:
        sys.exit(1)
    command = current.get("command", "") if isinstance(current, dict) else str(current)
    if command.endswith("/.claude/statusline.py"):
        sys.exit(0)
    print("this machine has a different Claude Code status line: " + command)
    sys.exit(2)
settings["statusLine"] = {"type": "command", "command": "python3 ~/.claude/statusline.py"}
tmp = path + ".tmp"
with open(tmp, "w") as f:
    json.dump(settings, f, indent=2)
    f.write("\n")
os.replace(tmp, path)
'
  python3 -I -c "$statusline_setting" check "$settings"
  case $? in
    0) echo "ok: status line already set in ~/.claude/settings.json" ;;
    1) python3 -I -c "$statusline_setting" set "$settings" && echo "added the status line to ~/.claude/settings.json" ;;
    2)
      answer=n
      if [ -t 0 ]; then
        read -r -p "replace it with the dotfiles status line? [y/N] " answer
      fi
      if [[ $answer == [yY]* ]]; then
        cp "$settings" "$settings.bak"
        python3 -I -c "$statusline_setting" set "$settings" &&
          echo "replaced the status line (old settings saved as ~/.claude/settings.json.bak)"
      else
        echo "left the existing status line alone"
      fi
      ;;
  esac
  unset settings statusline_setting answer
fi

# glow (terminal Markdown viewer): link its config if glow is installed (rerun this script after
# installing it). macOS reads ~/Library/Preferences/glow, Linux reads ~/.config/glow
if command -v glow >/dev/null; then
  if [[ $OSTYPE == darwin* ]]; then
    glow_dir="$HOME/Library/Preferences/glow"
  else
    glow_dir="${XDG_CONFIG_HOME:-$HOME/.config}/glow"
  fi
  mkdir -p "$glow_dir"
  link glow/glow.yml "$glow_dir/glow.yml"
  unset glow_dir
fi

# macOS: turn off Terminal.app's separate per-tab histories so every tab shares ~/.bash_history
if [[ $OSTYPE == darwin* ]] && [ ! -e "$HOME/.bash_sessions_disable" ]; then
  touch "$HOME/.bash_sessions_disable"
  echo "created ~/.bash_sessions_disable (one shared history for all Terminal tabs)"
fi

# macOS: install the Gruvbox Dark Tweaked Terminal.app profile (Gruvbox with truer green, cyan
# and blue) and make it the default for new windows. to change its colors, see
# terminal/make-gruvbox-dark-tweaked.js
if [[ $OSTYPE == darwin* ]]; then
  if ! defaults read com.apple.Terminal "Window Settings" 2>/dev/null | grep -q '"Gruvbox Dark Tweaked"'; then
    open "$SCRIPT_DIR/terminal/Gruvbox Dark Tweaked.terminal"   # importing it also opens one window
    sleep 2
    echo "imported the Gruvbox Dark Tweaked Terminal profile"
  fi
  osascript -e 'tell application "Terminal"
    set default settings to settings set "Gruvbox Dark Tweaked"
    set startup settings to settings set "Gruvbox Dark Tweaked"
  end tell' && echo "ok: Gruvbox Dark Tweaked is the default Terminal profile"
fi

# ~/.path.local is for PATH entries specific to this machine and is not part of the repo
[ -f "$HOME/.path.local" ] || echo "note: create ~/.path.local if this machine needs extra PATH entries"
