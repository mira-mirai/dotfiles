#!/bin/bash
# open Terminal windows side by side, each with a different profile, all showing colortest.sh
#   terminal/compare-colors.sh                                # Gruvbox Dark Tweaked vs Basic (macOS default)
#   terminal/compare-colors.sh "Gruvbox Dark Tweaked" Pro     # any profile names from Terminal > Settings

dir=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
[ $# -eq 0 ] && set -- "Gruvbox Dark Tweaked" "Basic"

width=760 height=560 left=0
for profile in "$@"; do
  osascript - "$dir/colortest.sh" "$profile" "$left" "$width" "$height" <<'EOF'
on run {testPath, profileName, x, w, h}
  tell application "Terminal"
    activate
    set t to do script "clear; bash " & quoted form of testPath & " " & quoted form of profileName
    set current settings of t to settings set profileName
    set bounds of front window to {x as integer, 60, (x + w) as integer, (60 + h) as integer}
  end tell
end run
EOF
  left=$((left + width + 10))
done
