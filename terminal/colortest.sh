#!/bin/bash
# print the 16 terminal colors plus the things that use them (git diff, ls, prompt),
# to judge how a Terminal profile renders them. compare-colors.sh runs this side by side

e=$'\e'
[ -n "$1" ] && printf '%s\n\n' "profile: $1"

names=(black red green yellow blue magenta cyan white)
printf '%-9s %-8s %-8s %-8s %s\n' "" normal bold bright background
for i in 0 1 2 3 4 5 6 7; do
  printf '%-9s ' "${names[$i]}"
  printf '%s[3%dm%-8s%s[0m ' "$e" "$i" "text" "$e"
  printf '%s[1;3%dm%-8s%s[0m ' "$e" "$i" "text" "$e"
  printf '%s[9%dm%-8s%s[0m ' "$e" "$i" "text" "$e"
  printf '%s[4%dm      %s[10%dm      %s[0m\n' "$e" "$i" "$e" "$i" "$e"
done

echo
echo "git diff:"
printf '%s[1m%s%s[0m\n' "$e" "diff --git a/notes.txt b/notes.txt" "$e"
printf '%s[36m%s%s[0m\n' "$e" "@@ -1,3 +1,3 @@" "$e"
printf ' %s\n' "an unchanged line"
printf '%s[31m%s%s[0m\n' "$e" "-a removed line" "$e"
printf '%s[32m%s%s[0m\n' "$e" "+an added line" "$e"

echo
echo "ls:"
printf '%s[1;34m%s%s[0m  %s[1;36m%s%s[0m  %s[1;32m%s%s[0m  %s\n' \
  "$e" "folder" "$e" "$e" "link" "$e" "$e" "program" "$e" "plain-file.txt"

echo
echo "prompt:"
printf '%s[1;34m%s%s[0;33m%s%s[0m  %s[2m%s%s[0m  %s[1;95m%s%s[0m\n' \
  "$e" "~/Documents/github" "$e" " (main)" "$e" "$e" "user@laptop" "$e" "$e" "user@server" "$e"
