day_start() { git switch main && git pull --ff-only && git switch -c "$(printf 'day-%02d-%s' "$1" "$2")"; }
day_ship()  { git push -u origin HEAD && gh pr create --title "Day $(printf '%02d' "$1"): $3" --body "Closes #$1" --milestone "$2"; }
day_merge() { gh pr merge --squash --delete-branch && git switch main && git pull --ff-only; }
