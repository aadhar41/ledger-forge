#!/usr/bin/env bash
set -euo pipefail
R=aadhar41/ledger-forge; P='ledger-forge 42-day plan'
mkdir -p .issues && rm -f .issues/*
awk '/^#### Day [0-9]+/ {out=sprintf(".issues/day-%02d.md",$3); print > out; next} /^(#|##|###) / {out=""} out {print >> out}' docs/PLAN.md

echo "Split count: $(ls .issues | wc -l) (must be 42)"

for f in .issues/day-*.md; do
  n=$((10#$(basename "$f" .md | cut -d- -f2)))
  title=$(awk -F'`' '/^[*][*]Issue:/ {print $2; exit}' "$f")
  labels=$(awk -F'`' '/^[*][*]Issue:/ {print $4; exit}' "$f")
  if (( n <= 14 )); then ms='Sprint 1'; elif (( n <= 28 )); then ms='Sprint 2'; else ms='Sprint 3'; fi
  case $n in 6|7|13|14|20|21|27|28|34|35|41|42) labels+=',weekend';; esac
  tail -n +2 "$f" > "$f.body"
  gh issue create --repo $R --title "$title" --body-file "$f.body" --milestone "$ms" --label "$labels" --project "$P"
  sleep 1
done
