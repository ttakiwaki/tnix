#!/usr/bin/env bash
# Count available package updates without failing when a tool is missing.
set -u

total=0

if command -v checkupdates >/dev/null 2>&1; then
    n=$(checkupdates 2>/dev/null | wc -l)
    total=$((total + n))
fi

if command -v yay >/dev/null 2>&1; then
    n=$(yay -Qua 2>/dev/null | wc -l)
    total=$((total + n))
fi

if command -v flatpak >/dev/null 2>&1; then
    n=$(flatpak remote-ls --updates 2>/dev/null | wc -l)
    total=$((total + n))
fi

printf '%s\n' "$total"
